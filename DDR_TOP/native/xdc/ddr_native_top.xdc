#=============================================================================
# ddr_native_top.xdc  —— DDR_TOP / Native 分支
# 板卡：米联客 MLK-F9P-CA05-35T   XC7A35T-2FGG484I
#
# 本文件只管「系统时钟 / 复位 / LED」。
# 所有 ddr3_* 物理管脚由 MIG 自动生成的 XDC 管理，不要在此重复约束。
#=============================================================================

#--------------------- 系统时钟 50MHz ---------------------
# H4 位于 Bank 35（MRCC），该 Bank VCCO = 1.35V（由 DDR3L SSTL135 决定）
# 因此输入时钟也采用 SSTL135，与同 Bank 电平一致
set_property PACKAGE_PIN H4 [get_ports sys_clk]
set_property IOSTANDARD SSTL135 [get_ports sys_clk]
create_clock -period 20.000 -name sys_clk [get_ports sys_clk]

# H4 位于 Bank35 的 MRCC，连接到 clk_wiz 的 MMCM 需经 backbone 路由
set_property CLOCK_DEDICATED_ROUTE BACKBONE \
    [get_nets -hierarchical -filter {NAME =~ "*clk_in1*clk_wiz*"}]

#--------------------- 复位按键 KEY1 (R14) ---------------------
set_property PACKAGE_PIN R14 [get_ports sys_rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports sys_rst_n]

#--------------------- LED 状态指示 ---------------------
# LED1=E21(pass)  LED2=D21(fail)  LED3=E22(busy)  LED4 无则复用
set_property PACKAGE_PIN E21 [get_ports led_pass]
set_property IOSTANDARD LVCMOS33 [get_ports led_pass]

set_property PACKAGE_PIN D21 [get_ports led_fail]
set_property IOSTANDARD LVCMOS33 [get_ports led_fail]

set_property PACKAGE_PIN E22 [get_ports led_busy]
set_property IOSTANDARD LVCMOS33 [get_ports led_busy]

set_property PACKAGE_PIN F21 [get_ports led_calib]
set_property IOSTANDARD LVCMOS33 [get_ports led_calib]

#--------------------- 配置 Bank 电压声明 ---------------------
# 消除 DRC 关于 CFGBVS / CONFIG_VOLTAGE 未设置的 warning
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
