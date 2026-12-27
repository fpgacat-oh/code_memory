`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company:
// Engineer:
//
// Create Date: 2026/10/22 01:24:35
// Design Name:
// Module Name: tb_udp
// Project Name:
// Target Devices:
// Tool Versions:
// Description:
//
// Dependencies:
//
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
//
//////////////////////////////////////////////////////////////////////////////////

module tb_udp(
    );

    logic clk_125M;
    logic rst_n   ;
    initial begin
        clk_125M = 1'b0;
        rst_n    = 1'b0;
        #100;
        rst_n = 1'b1;
    end
    always #8 clk_125M = ~clk_125M;

    //生成测试数据
    logic        app_clk        ;
    logic  [7:0] app_data_in    ;
    logic [15:0] app_data_length;
    logic        app_data_last  ;
    logic        app_data_valid ;
    logic        app_data_ready ;
    always #10 app_clk = ~app_clk;

    logic [7:0] udp_data_out  ;
    logic       udp_data_valid;
    endmodule
