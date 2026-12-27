`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: rd_channel
// Description: DDR3 读通道（纯 RTL 状态机）
//              app_en/app_addr 组合输出，S_CMD 期间每拍 app_rdy 采走一个
//              地址，恰好发出 BURST 个读命令；S_CMD/S_WAIT 均接收读数据。
//////////////////////////////////////////////////////////////////////////////////
module rd_channel #(
    parameter ADDR_W  = 28,
    parameter DATA_W  = 128,
    parameter BURST   = 16,
    parameter START_A = 0,
    parameter INC_A   = 8            // BL8: 与写通道一致，地址增量 8
)(
    input  wire                   clk,          // ui_clk
    input  wire                   rst_n,

    input  wire                   start,
    output reg                    rd_done,
    output reg                    rd_busy,

    output reg  [DATA_W-1:0]      rd_data,
    output reg                    rd_data_valid,

    output wire                   app_en,
    output wire [2:0]             app_cmd,
    output wire [ADDR_W-1:0]      app_addr,
    input  wire                   app_rdy,

    input  wire [DATA_W-1:0]     app_rd_data,
    input  wire                   app_rd_data_valid
);

    localparam [2:0]
        S_IDLE = 3'd0,
        S_CMD  = 3'd1,
        S_WAIT = 3'd2,
        S_DONE = 3'd3;

    reg [2:0]  state;
    reg [7:0]  cmd_cnt;
    reg [7:0]  data_cnt;
    reg [ADDR_W-1:0] cur_addr;

    //---- 组合命令通道：state==S_CMD 时才有效，退出即拉低，避免多发命令 ----
    assign app_en   = (state == S_CMD);
    assign app_cmd  = 3'b001;         // READ
    assign app_addr = cur_addr;

    //---- 状态机：命令计数与地址游标 ----
    always @(posedge clk) begin
        if (!rst_n) begin
            state   <= S_IDLE;
            rd_done <= 1'b0;
            rd_busy <= 1'b0;
            cmd_cnt <= 8'd0;
            cur_addr <= START_A;
        end else begin
            rd_done <= 1'b0;
            case (state)
                S_IDLE: begin
                    rd_busy <= 1'b0;
                    if (start) begin
                        cmd_cnt <= 8'd0;
                        cur_addr <= START_A;
                        rd_busy  <= 1'b1;
                        state    <= S_CMD;
                    end
                end

                S_CMD: begin
                    if (app_rdy) begin
                        cmd_cnt <= cmd_cnt + 1'b1;
                        if (cmd_cnt == BURST - 1)
                            state <= S_WAIT;
                        else
                            cur_addr <= cur_addr + INC_A;
                    end
                    // 极端情况：读延迟极短，命令与数据同拍收齐
                    if (app_rd_data_valid && (data_cnt == BURST - 1) &&
                        (cmd_cnt == BURST - 1))
                        state <= S_DONE;
                end

                S_WAIT: begin
                    if (app_rd_data_valid && (data_cnt == BURST - 1))
                        state <= S_DONE;
                end

                S_DONE: begin
                    rd_busy <= 1'b0;
                    rd_done <= 1'b1;
                    state   <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

    //---- 读数据接收（S_CMD 与 S_WAIT 均可接收，防止早期返回数据丢失）----
    always @(posedge clk) begin
        if (!rst_n) begin
            rd_data       <= {DATA_W{1'b0}};
            rd_data_valid <= 1'b0;
            data_cnt      <= 8'd0;
        end else begin
            rd_data_valid <= 1'b0;
            if (start && (state == S_IDLE)) begin
                data_cnt <= 8'd0;
            end else if ((state == S_CMD || state == S_WAIT) && app_rd_data_valid) begin
                rd_data       <= app_rd_data;
                rd_data_valid <= 1'b1;
                data_cnt      <= data_cnt + 1'b1;
            end
        end
    end

endmodule
