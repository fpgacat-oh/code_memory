

#--------------------- 系统时钟 50MHz ---------------------
# H4 位于 Bank 35，该 Bank VCCO = 1.35V（由 DDR3L SSTL135 决定）
# 因此输入时钟也采用 SSTL135，与同 Bank 电平一致
set_property PACKAGE_PIN H4  [get_ports sys_clk]
set_property IOSTANDARD SSTL135 [get_ports sys_clk]
create_clock -period 20.000 -name sys_clk [get_ports sys_clk]

# H4 位于 Bank35 的 MRCC，连接到 clk_wiz 的 MMCM 需经 backbone 路由
set_property CLOCK_DEDICATED_ROUTE BACKBONE [get_nets -hierarchical -filter {NAME =~ "*clk_in1*clk_wiz*"}]

#--------------------- 复位按键 KEY1 (R14) ---------------------
set_property PACKAGE_PIN R14 [get_ports sys_rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports sys_rst_n]

#--------------------- LED 状态指示 ---------------------
# LED1=E21(pass), LED2=D21(fail), LED3=E22(busy)
set_property PACKAGE_PIN E21 [get_ports led_pass]
set_property IOSTANDARD LVCMOS33 [get_ports led_pass]

set_property PACKAGE_PIN D21 [get_ports led_fail]
set_property IOSTANDARD LVCMOS33 [get_ports led_fail]

set_property PACKAGE_PIN E22 [get_ports led_busy]
set_property IOSTANDARD LVCMOS33 [get_ports led_busy]
