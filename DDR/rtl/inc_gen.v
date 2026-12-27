`timescale 1ns / 1ps

module inc_gen #(
    parameter DATA_W   = 128,         // 用户数据位宽 (= 8 × 16bit 突发)
    parameter START_V  = 0            // 起始值
)(
    input  wire                   clk,        // 用户时钟 (ui_clk)
    input  wire                   rst_n,      // 低有效复位
    input  wire                   en,         // 递增使能
    input  wire                   load,       // 装载起始值
    output reg  [DATA_W-1:0]      data        // 当前递增值
);

    always @(posedge clk) begin
        if (!rst_n) begin
            data <= START_V;
        end else if (load) begin
            data <= START_V;
        end else if (en) begin
            data <= data + 1'b1;
        end
    end

endmodule
