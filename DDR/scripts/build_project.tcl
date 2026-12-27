################################################################################
# build_project.tcl - 一键构建 DDR3L 递增数读写测试工程
# 工具: Vivado 2020.2
# 芯片: XC7A35T-2FGG484I (part: xc7a35tfgg484-2)
# 运行: vivado -mode batch -source scripts/build_project.tcl
################################################################################

# ---- 路径配置 ----
set ROOT      [file normalize [file dirname [info script]]/..]
set PRJ_DIR   [file normalize $ROOT/xpr]
set PROJECT   ddr
set TOP       ddr3_top
set PART      xc7a35tfgg484-2

puts "============================================"
puts " ROOT     : $ROOT"
puts " PART     : $PART"
puts "============================================"

# ---- 1. 创建工程 ----
create_project -force $PROJECT $PRJ_DIR -part $PART
set_property target_language Verilog [current_project]
set_property simulator_language Verilog [current_project]

# ---- 2. 生成时钟 IP (50MHz -> 200MHz) ----
puts "---- Creating clk_wiz_0 ----"
create_ip -name clk_wiz -vendor xilinx.com -library ip -module_name clk_wiz_0 -dir $ROOT/ip
set clk_ip [get_ips clk_wiz_0]
set_property -dict [list \
    CONFIG.PRIM_SOURCE {Single_ended_clock_capable_pin} \
    CONFIG.PRIM_IN_FREQ {50.000} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {200.000} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
    CONFIG.NUM_OUT_CLKS {1} \
    CONFIG.USE_LOCKED {true} \
    CONFIG.USE_RESET {true} \
    CONFIG.MMCM_CLKFBOUT_MULT_F {16.000} \
    CONFIG.MMCM_CLKOUT0_DIVIDE_F {4.000} \
    CONFIG.CLKIN1_JITTER_PS {100.0} \
] $clk_ip

# ---- 3. 生成 MIG DDR3 IP (由 .prj 配置) ----
puts "---- Creating mig_7series_0 ----"
set mig_prj [file normalize $ROOT/ip/mig_7series_0/mig_7series_0.prj]
create_ip -name mig_7series -vendor xilinx.com -library ip -module_name mig_7series_0 -dir $ROOT/ip
set mig_ip [get_ips mig_7series_0]
set_property CONFIG.XML_INPUT_FILE $mig_prj $mig_ip

# ---- 3b. 生成 ILA 调试核（上板验证抓取信号）----
puts "---- Creating ila_0 ----"
create_ip -name ila -vendor xilinx.com -library ip -module_name ila_0 -dir $ROOT/ip
set ila_ip [get_ips ila_0]
set_property -dict [list \
    CONFIG.C_NUM_OF_PROBES {1} \
    CONFIG.C_PROBE0_WIDTH {128} \
    CONFIG.C_DATA_DEPTH {2048} \
] $ila_ip

# ---- 4. 添加 RTL 源文件 ----
puts "---- Adding sources ----"
set src_files [list \
    $ROOT/rtl/ddr3_top.v \
    $ROOT/rtl/inc_gen.v \
    $ROOT/rtl/wr_channel.v \
    $ROOT/rtl/rd_channel.v \
    $ROOT/rtl/data_check.v \
]
add_files -fileset sources_1 $src_files
set_property top $TOP [current_fileset]
update_compile_order -fileset sources_1

# ---- 5. 添加约束文件 ----
puts "---- Adding constraints ----"
add_files -fileset constrs_1 $ROOT/xdc/ddr3.xdc

# ---- 6. 生成 IP 输出产物 ----
puts "---- Generating IP targets ----"
generate_target all [get_ips]

# ---- 7. 保存工程 ----
# Vivado 2020.2 没有 save_project 命令，只有 save_project_as <name> [<dir>]
# create_project 已在 $PRJ_DIR 创建 $PROJECT.xpr，这里原地覆盖保存一次
catch {save_project_as -force $PROJECT $PRJ_DIR} save_msg
puts "---- Project saved: $PRJ_DIR/$PROJECT.xpr ($save_msg) ----"

# ---- 8. 报告 IP 配置 ----
puts "============================================"
puts " IP CONFIG SUMMARY"
puts "============================================"
foreach prop {CONFIG.XML_INPUT_FILE CONFIG.REFCLK_TYPE} {
    catch {puts "mig $prop = [get_property $prop $mig_ip]"}
}
foreach prop {CONFIG.PRIM_IN_FREQ CONFIG.CLKOUT1_REQUESTED_OUT_FREQ} {
    catch {puts "clk $prop = [get_property $prop $clk_ip]"}
}

close_project
puts "============================================"
puts " BUILD DONE"
puts "============================================"
