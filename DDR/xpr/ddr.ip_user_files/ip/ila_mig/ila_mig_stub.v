// Copyright 1986-2020 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2020.2 (win64) Build 3064766 Wed Nov 18 09:12:45 MST 2020
// Date        : Sat Dec 26 13:01:41 2026
// Host        : MS-LLZTZTPMVRTB running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               d:/class/code_memory/DDR/xpr/ddr.gen/sources_1/ip/ila_mig/ila_mig_stub.v
// Design      : ila_mig
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7a35tfgg484-2
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* X_CORE_INFO = "ila,Vivado 2020.2" *)
module ila_mig(clk, probe0, probe1, probe2, probe3, probe4, probe5, 
  probe6, probe7, probe8, probe9, probe10)
/* synthesis syn_black_box black_box_pad_pin="clk,probe0[27:0],probe1[2:0],probe2[0:0],probe3[127:0],probe4[0:0],probe5[127:0],probe6[0:0],probe7[0:0],probe8[0:0],probe9[0:0],probe10[0:0]" */;
  input clk;
  input [27:0]probe0;
  input [2:0]probe1;
  input [0:0]probe2;
  input [127:0]probe3;
  input [0:0]probe4;
  input [127:0]probe5;
  input [0:0]probe6;
  input [0:0]probe7;
  input [0:0]probe8;
  input [0:0]probe9;
  input [0:0]probe10;
endmodule
