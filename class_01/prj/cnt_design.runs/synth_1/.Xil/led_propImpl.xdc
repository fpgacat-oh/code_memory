set_property SRC_FILE_INFO {cfile:D:/class/class_01/prj/cnt_design.srcs/constrs_1/new/gpio.xdc rfile:../../../cnt_design.srcs/constrs_1/new/gpio.xdc id:1} [current_design]
set_property src_info {type:XDC file:1 line:1 export:INPUT save:INPUT read:READ} [current_design]
set_property PACKAGE_PIN E21 [get_ports led]
set_property src_info {type:XDC file:1 line:3 export:INPUT save:INPUT read:READ} [current_design]
set_property PACKAGE_PIN H4 [get_ports clk_50M]
set_property src_info {type:XDC file:1 line:6 export:INPUT save:INPUT read:READ} [current_design]
create_pblock pblock_1
add_cells_to_pblock [get_pblocks pblock_1] [get_cells -quiet [list GND VCC {cnt_reg[0]} {cnt_reg[10]} {cnt_reg[11]} {cnt_reg[12]} {cnt_reg[13]} {cnt_reg[14]} {cnt_reg[15]} {cnt_reg[16]} {cnt_reg[17]} {cnt_reg[18]} {cnt_reg[19]} {cnt_reg[1]} {cnt_reg[20]} {cnt_reg[21]} {cnt_reg[22]} {cnt_reg[23]} {cnt_reg[24]} {cnt_reg[25]} {cnt_reg[26]} {cnt_reg[27]} {cnt_reg[28]} {cnt_reg[29]} {cnt_reg[2]} {cnt_reg[30]} {cnt_reg[31]} {cnt_reg[3]} {cnt_reg[4]} {cnt_reg[5]} {cnt_reg[6]} {cnt_reg[7]} {cnt_reg[8]} {cnt_reg[9]} led_reg]]
resize_pblock [get_pblocks pblock_1] -add {SLICE_X0Y113:SLICE_X5Y118}
