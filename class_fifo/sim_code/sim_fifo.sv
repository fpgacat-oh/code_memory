`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/11/25 21:44:11
// Design Name: 
// Module Name: sim_fifo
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


module sim_fifo();

logic clk=0;
logic reset=0;
logic clk_200M=0;

initial begin
    #2000
    reset=1;
end

always #5 clk=~clk;
always #2.5 clk_200M=~clk_200M;

logic [7:0] dout_ping;
logic       dout_vld;


fifo_test   U1(
    .clk                       (clk      ),
    .clk_200M(clk_200M),
    .reset                     (reset    ),
    .dout_ping                 (dout_ping),
    .dout_vld                  (dout_vld ) 
);


endmodule
