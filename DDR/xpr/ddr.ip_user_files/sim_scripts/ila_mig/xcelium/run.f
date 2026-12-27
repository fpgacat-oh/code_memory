-makelib xcelium_lib/xpm -sv \
  "E:/xilinx/vivado2020/Vivado/2020.2/data/ip/xpm/xpm_cdc/hdl/xpm_cdc.sv" \
  "E:/xilinx/vivado2020/Vivado/2020.2/data/ip/xpm/xpm_memory/hdl/xpm_memory.sv" \
-endlib
-makelib xcelium_lib/xpm \
  "E:/xilinx/vivado2020/Vivado/2020.2/data/ip/xpm/xpm_VCOMP.vhd" \
-endlib
-makelib xcelium_lib/xil_defaultlib \
  "../../../../ddr.gen/sources_1/ip/ila_mig/sim/ila_mig.v" \
-endlib
-makelib xcelium_lib/xil_defaultlib \
  glbl.v
-endlib

