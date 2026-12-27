################################################################################
# build_axi.tcl - 建立 DDR_TOP/axi 工程（Vivado 2020.2）
# 用法: vivado -mode batch -source build_axi.tcl
################################################################################
set ROOT    [file normalize [file dirname [info script]]/..]
set PRJDIR  [file normalize $ROOT/xpr]
set PROJECT ddr_top_axi_v2
set TOP     ddr_axi_top
set PART    xc7a35tfgg484-2
set PRJ     [file normalize $ROOT/mig_7series_0.prj]

puts "=========== AXI BUILD ==========="
puts " ROOT    : $ROOT"
puts " MIG PRJ : $PRJ"
puts "===================================="

create_project -force $PROJECT $PRJDIR -part $PART
set_property target_language Verilog [current_project]
set_property simulator_language Verilog [current_project]

# create_ip 的 -dir 要求目录已存在
file mkdir $ROOT/ip

# ---- 时钟 IP：50MHz -> 200MHz ----
puts "---- clk_wiz_0 ----"
create_ip -name clk_wiz -vendor xilinx.com -library ip -module_name clk_wiz_0 -dir $ROOT/ip
set clk_ip [get_ips clk_wiz_0]
set_property -dict [list \
    CONFIG.PRIM_SOURCE {Single_ended_clock_capable_pin} \
    CONFIG.PRIM_IN_FREQ {50.000} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {200.000} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
    CONFIG.USE_LOCKED {true} \
    CONFIG.USE_RESET {true} \
    CONFIG.MMCM_CLKFBOUT_MULT_F {16.000} \
    CONFIG.MMCM_CLKOUT0_DIVIDE_F {4.000} \
    CONFIG.CLKIN1_JITTER_PS {100.0} \
] $clk_ip

# ---- MIG IP：Native 接口 ----
puts "---- mig_7series_0 (AXI) ----"
create_ip -name mig_7series -vendor xilinx.com -library ip -module_name mig_7series_0 -dir $ROOT/ip
set mig_ip [get_ips mig_7series_0]
set_property CONFIG.XML_INPUT_FILE $PRJ $mig_ip

# ---- VIO：3 路输出控制 + 3 路输入观测 ----
puts "---- vio_0 ----"
create_ip -name vio -vendor xilinx.com -library ip -module_name vio_0 -dir $ROOT/ip
set vio_ip [get_ips vio_0]
set_property -dict [list \
    CONFIG.C_NUM_PROBE_IN  {3} \
    CONFIG.C_NUM_PROBE_OUT {3} \
    CONFIG.C_PROBE_IN0_WIDTH  {16} \
    CONFIG.C_PROBE_IN1_WIDTH  {16} \
    CONFIG.C_PROBE_IN2_WIDTH  {16} \
    CONFIG.C_PROBE_OUT0_WIDTH {1} \
    CONFIG.C_PROBE_OUT1_WIDTH {1} \
    CONFIG.C_PROBE_OUT2_WIDTH {16} \
    CONFIG.C_PROBE_OUT0_INIT_VAL {0x0} \
    CONFIG.C_PROBE_OUT1_INIT_VAL {0x0} \
    CONFIG.C_PROBE_OUT2_INIT_VAL {0x400} \
] $vio_ip

# ---- ILA_wr：只抓写通道（AW/W/B）----
#   trig(1) src(1) len(16) awv(1) awr(1) awaddr(32) wv(1) wr(1) wlast(1) wdata(128) cnt(16) done(1)
puts "---- ila_wr ----"
create_ip -name ila -vendor xilinx.com -library ip -module_name ila_wr -dir $ROOT/ip
set ila_wr_ip [get_ips ila_wr]
set_property -dict [list \
    CONFIG.C_NUM_OF_PROBES {12} \
    CONFIG.C_DATA_DEPTH {2048} \
    CONFIG.C_PROBE0_WIDTH  {1} \
    CONFIG.C_PROBE1_WIDTH  {1} \
    CONFIG.C_PROBE2_WIDTH  {16} \
    CONFIG.C_PROBE3_WIDTH  {1} \
    CONFIG.C_PROBE4_WIDTH  {1} \
    CONFIG.C_PROBE5_WIDTH  {32} \
    CONFIG.C_PROBE6_WIDTH  {1} \
    CONFIG.C_PROBE7_WIDTH  {1} \
    CONFIG.C_PROBE8_WIDTH  {1} \
    CONFIG.C_PROBE9_WIDTH  {128} \
    CONFIG.C_PROBE10_WIDTH {16} \
    CONFIG.C_PROBE11_WIDTH {1} \
] $ila_wr_ip

# ---- ILA_rd：只抓读通道（AR/R）----
#   trig(1) src(1) len(16) arv(1) arr(1) araddr(32) rv(1) rlast(1) rdata(128) exp(128) cnt(16) err(16) done(1)
puts "---- ila_rd ----"
create_ip -name ila -vendor xilinx.com -library ip -module_name ila_rd -dir $ROOT/ip
set ila_rd_ip [get_ips ila_rd]
set_property -dict [list \
    CONFIG.C_NUM_OF_PROBES {12} \
    CONFIG.C_DATA_DEPTH {2048} \
    CONFIG.C_PROBE0_WIDTH  {1} \
    CONFIG.C_PROBE1_WIDTH  {1} \
    CONFIG.C_PROBE2_WIDTH  {16} \
    CONFIG.C_PROBE3_WIDTH  {1} \
    CONFIG.C_PROBE4_WIDTH  {1} \
    CONFIG.C_PROBE5_WIDTH  {32} \
    CONFIG.C_PROBE6_WIDTH  {1} \
    CONFIG.C_PROBE7_WIDTH  {1} \
    CONFIG.C_PROBE8_WIDTH  {128} \
    CONFIG.C_PROBE9_WIDTH  {16} \
    CONFIG.C_PROBE10_WIDTH {16} \
    CONFIG.C_PROBE11_WIDTH {1} \
] $ila_rd_ip

# ---- 源文件 ----
puts "---- sources ----"
add_files -fileset sources_1 [list \
    $ROOT/rtl/dat_gen.sv \
    $ROOT/rtl/ddr_axi_wr.sv \
    $ROOT/rtl/ddr_axi_rd.sv \
    $ROOT/rtl/ddr_axi_ctrl.sv \
    $ROOT/rtl/ddr_axi_top.sv \
]
set_property top $TOP [current_fileset]
update_compile_order -fileset sources_1

# ---- 约束 ----
add_files -fileset constrs_1 $ROOT/xdc/ddr_axi_top.xdc

# ---- 生成 IP 产物 ----
puts "---- generate_target ----"
generate_target all [get_ips]

puts "---- project: $PRJDIR/$PROJECT.xpr ----"

close_project
puts "=========== AXI BUILD DONE ==========="
