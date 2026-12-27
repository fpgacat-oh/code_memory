`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: data_check
// Description: 数据校验模块
//              内部维护与写端同源的递增期望值，逐一比对读回数据。
//              读完 BURST 个数据且无错误 → check_pass 拉高；
//              发现错误 → error_flag 置位并锁存，err_cnt 累加。
//////////////////////////////////////////////////////////////////////////////////
module data_check #(
    parameter                           DATA_W                      = 128                  ,
    parameter                           BURST                       = 16                   ,
    parameter                           START_V                     = 0                    
)(
    input  wire                         clk                        ,
    input  wire                         rst_n                      ,
    input  wire                         start                      , // 复位期望值与计数
    input  wire          [DATA_W-1:0]   rd_data                    ,
    input  wire                         rd_data_valid              ,
    output reg                          check_pass                 , // 全部校验通过(单周期脉冲)
    output reg                          error_flag                 , // 错误标志(锁存)
    output reg           [  15:0]       err_cnt                    , // 错误计数
    output reg           [  15:0]       rd_cnt                      // 已校验数据数(调试用)
);

    reg                  [DATA_W-1:0]   expect                   ;

    always @(posedge clk) begin
        if (!rst_n) begin
            expect      <= START_V;
            check_pass  <= 1'b0;
            error_flag  <= 1'b0;
            err_cnt     <= 16'd0;
            rd_cnt      <= 16'd0;
        end else begin
            check_pass <= 1'b0;
            if (start) begin
                expect     <= START_V;
                error_flag <= 1'b0;
                err_cnt    <= 16'd0;
                rd_cnt     <= 16'd0;
            end else if (rd_data_valid) begin
                rd_cnt <= rd_cnt + 1'b1;
                if (rd_data === expect) begin
                    expect <= expect + 1'b1;
                end else begin
                    error_flag <= 1'b1;
                    err_cnt    <= err_cnt + 1'b1;
                    expect     <= expect + 1'b1;
                end
                if (rd_cnt == BURST - 1) begin
                    if ((rd_data === expect) && !error_flag)
                        check_pass <= 1'b1;
                end
            end
        end
    end

endmodule
