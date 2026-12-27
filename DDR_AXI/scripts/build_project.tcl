################################################################################
# build_project.tcl - 一键构建 DDR3L AXI4 分支工程
# 工具: Vivado 2020.2
# 芯片: XC7A35T-2FGG484I (part: xc7a35tfgg484-2)
# 说明: MIG 配置 ip/mig_7series_0.prj 中 PortInterface = AXI，
#       主设备使用 MIG 生成的 AXI4 例程（rtl/example_design/）
# 运行: vivado -mode batch -source scripts/build_project.tcl
################################################################################

# ---- 路径配置 ----
set ROOT      [file normalize [file dirname [info script]]/..]
set PRJ_DIR   [file normalize $ROOT/xpr]
set PROJECT   ddr_axi
set TOP       axi_top
set PART      xc7a35tfgg484-2

puts "============================================"
puts " ROOT     : $ROOT"
puts " PART     : $PART"
puts " TOP      : $TOP"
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

# ---- 3. 生成 MIG DDR3 IP（AXI4 接口，由 .prj 配置）----
puts "---- Creating mig_7series_0 (AXI4) ----"
set mig_prj [file normalize $ROOT/ip/mig_7series_0.prj]
create_ip -name mig_7series -vendor xilinx.com -library ip -module_name mig_7series_0 -dir $ROOT/ip
set mig_ip [get_ips mig_7series_0]
set_property CONFIG.XML_INPUT_FILE $mig_prj $mig_ip

# ---- 4. 生成 ILA 调试核（96bit 观测总线）----
puts "---- Creating ila_0 ----"
create_ip -name ila -vendor xilinx.com -library ip -module_name ila_0 -dir $ROOT/ip
set ila_ip [get_ips ila_0]
set_property -dict [list \
    CONFIG.C_NUM_OF_PROBES {1} \
    CONFIG.C_PROBE0_WIDTH {96} \
    CONFIG.C_DATA_DEPTH {2048} \
] $ila_ip

# ---- 5. 添加 RTL 源文件 ----
puts "---- Adding sources ----"
set src_files [list \
    $ROOT/rtl/axi_top.v \
    $ROOT/rtl/example_design/example_top.v \
    $ROOT/rtl/example_design/traffic_gen/mig_7series_v4_2_axi4_tg.v \
    $ROOT/rtl/example_design/traffic_gen/mig_7series_v4_2_axi4_wrapper.v \
    $ROOT/rtl/example_design/traffic_gen/mig_7series_v4_2_cmd_prbs_gen_axi.v \
    $ROOT/rtl/example_design/traffic_gen/mig_7series_v4_2_data_gen_chk.v \
    $ROOT/rtl/example_design/traffic_gen/mig_7series_v4_2_tg.v \
]
add_files -fileset sources_1 $src_files
set_property top $TOP [current_fileset]
update_compile_order -fileset sources_1

# ---- 6. 添加约束文件（仅非 DDR 信号；DDR 管脚由 MIG 自动 XDC 管理）----
puts "---- Adding constraints ----"
add_files -fileset constrs_1 $ROOT/xdc/axi_top.xdc

# ---- 7. 生成 IP 输出产物 ----
puts "---- Generating IP targets ----"
generate_target all [get_ips]

# ---- 8. 保存工程 ----
catch {save_project_as -force $PROJECT $PRJ_DIR} save_msg
puts "---- Project saved: $PRJ_DIR/$PROJECT.xpr ($save_msg) ----"

close_project
puts "============================================"
puts " BUILD DONE"
puts "============================================"
