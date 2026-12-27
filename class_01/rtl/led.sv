`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/11/05 21:46:10
// Design Name: 
// Module Name: led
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


module led(

    input    logic                           clk_50M                   ,
    // input    logic                           reset                      ,//
    output   logic                           led                         //E21
    );

logic clk_100M;
logic locked;
logic reset;//IOB
    clk_wiz_0 u_clk_wiz_0
(
// Clock out ports
.clk_out1(clk_100M),   
.locked(locked),     
.clk_in1(clk_50M)
);     

assign reset=locked;
logic [31:0]    cnt;
localparam  CNT_MAX = 32'd100000000; //1s
localparam  CNT_HLF = 32'd50000000; //0.5s
    always @(posedge clk_100M) begin
        if (!reset) begin
            cnt <= 0;
        end 
        else  begin
            cnt <= cnt + 1;
        end
    end
    always @(posedge clk_100M) begin
        if (!reset) begin
            led <= 0;
        end 
        else if (cnt == CNT_HLF-1)begin
            led <= ~led;
        end 
    end

endmodule
