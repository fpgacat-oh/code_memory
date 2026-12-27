################################################################################
# build_project.tcl - DDR3L AXI4 递增数读写测试（DDR_AXI_INC）
# 工具: Vivado 2020.2
# 芯片: XC7A35T-2FGG484I (part: xc7a35tfgg484-2)
# 说明: MIG 使用 AXI4 接口；主设备为自写 axi_inc_master（递增数）
################################################################################
set ROOT      [file normalize [file dirname [info script]]/..]
set PRJ_DIR   [file normalize $ROOT/xpr]
set PROJECT   ddr_axi_inc
set TOP       axi_inc_top
set PART      xc7a35tfgg484-2

puts "============================================"
puts " ROOT     : $ROOT"
puts " PART     : $PART"
puts " TOP      : $TOP"
puts "============================================"

create_project -force $PROJECT $PRJ_DIR -part $PART
set_property target_language Verilog [current_project]
set_property simulator_language Verilog [current_project]

# ---- 时钟 IP：50 MHz -> 200 MHz ----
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

# ---- MIG DDR3 IP（AXI4 接口，由 .prj 配置）----
puts "---- Creating mig_7series_0 (AXI4) ----"
set mig_prj [file normalize $ROOT/ip/mig_7series_0.prj]
create_ip -name mig_7series -vendor xilinx.com -library ip -module_name mig_7series_0 -dir $ROOT/ip
set mig_ip [get_ips mig_7series_0]
set_property CONFIG.XML_INPUT_FILE $mig_prj $mig_ip

# ---- ILA：96 bit 观测总线，深度 4096（40.96 us，可覆盖完整一轮读写）----
puts "---- Creating ila_0 ----"
create_ip -name ila -vendor xilinx.com -library ip -module_name ila_0 -dir $ROOT/ip
set ila_ip [get_ips ila_0]
set_property -dict [list \
    CONFIG.C_NUM_OF_PROBES {1} \
    CONFIG.C_PROBE0_WIDTH {96} \
    CONFIG.C_DATA_DEPTH {4096} \
] $ila_ip

# ---- 源文件 ----
puts "---- Adding sources ----"
set src_files [list \
    $ROOT/rtl/axi_inc_top.v \
    $ROOT/rtl/axi_inc_master.v \
]
add_files -fileset sources_1 $src_files
set_property top $TOP [current_fileset]
update_compile_order -fileset sources_1

# ---- 约束：仅非 DDR 信号 ----
puts "---- Adding constraints ----"
add_files -fileset constrs_1 $ROOT/xdc/axi_inc_top.xdc

# ---- 生成 IP ----
puts "---- Generating IP targets ----"
generate_target all [get_ips]

# ---- 工程已由 create_project 建立 ----
puts "---- Project: $PRJ_DIR/$PROJECT.xpr ----"

close_project
puts "============================================"
puts " BUILD DONE"
puts "============================================"
