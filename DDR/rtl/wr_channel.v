`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: wr_channel
// Description: DDR3 写通道（纯 RTL 状态机）
//              命令、地址、写数据、递增使能全部组合输出，并在同一拍与
//              app_rdy & app_wdf_rdy 握手，保证 inc_gen 的递增数与
//              cur_addr 的地址步进严格同步（避免数据/地址错一拍）。
//////////////////////////////////////////////////////////////////////////////////
module wr_channel #(
    parameter ADDR_W   = 28,
    parameter DATA_W   = 128,
    parameter BURST    = 16,
    parameter START_A  = 0,
    parameter INC_A    = 8           // BL8: app_addr 低 3 位恒为 0，增量必须为 8
)(
    input  wire                    clk,
    input  wire                    rst_n,

    input  wire                    start,
    output reg                     wr_done,
    output reg                     wr_busy,

    output wire                    inc_en,
    output wire                    inc_load,
    input  wire [DATA_W-1:0]       inc_data,

    output wire                    app_en,
    output wire [2:0]              app_cmd,
    output wire [ADDR_W-1:0]       app_addr,
    input  wire                    app_rdy,

    output wire [DATA_W-1:0]       app_wdf_data,
    output wire                    app_wdf_wren,
    output wire                    app_wdf_end,
    input  wire                    app_wdf_rdy
);

    localparam [1:0]
        S_IDLE  = 2'd0,
        S_WRITE = 2'd1,
        S_DONE  = 2'd2;

    reg [1:0]  state;
    reg [7:0]  cnt;
    reg [ADDR_W-1:0] cur_addr;

    //---- 组合输出：MIG 命令/写数据通道 ----
    // 关键：app_rdy 与 app_wdf_rdy 必须同时有效才发命令和数据。
    // 若只 app_rdy 有效，MIG 会采走命令但写数据 FIFO 没进数据，
    // 造成命令/数据错位（DDR 内实际内容错乱）。
    wire handshake = (state == S_WRITE) && app_rdy && app_wdf_rdy;

    assign app_en       = handshake;
    assign app_cmd      = 3'b000;              // WRITE
    assign app_addr     = cur_addr;
    assign app_wdf_data = inc_data;
    assign app_wdf_wren = handshake;
    assign app_wdf_end  = 1'b1;               // 每笔命令对应一个 128bit 数据字

    // 与地址递增同拍：inc_gen 在握手沿采样 en，data 与 cur_addr 同步 +1/+8
    assign inc_en   = handshake;
    assign inc_load = (state == S_IDLE) && start;

    //---- 时序：只维护状态、计数、地址游标 ----
    always @(posedge clk) begin
        if (!rst_n) begin
            state   <= S_IDLE;
            wr_done <= 1'b0;
            wr_busy <= 1'b0;
            cnt     <= 8'd0;
            cur_addr <= START_A;
        end else begin
            wr_done <= 1'b0;
            case (state)
                S_IDLE: begin
                    wr_busy <= 1'b0;
                    if (start) begin
                        cnt     <= 8'd0;
                        cur_addr <= START_A;
                        wr_busy <= 1'b1;
                        state   <= S_WRITE;
                    end
                end

                S_WRITE: begin
                    if (handshake) begin
                        cnt <= cnt + 1'b1;
                        if (cnt == BURST - 1)
                            state <= S_DONE;
                        else
                            cur_addr <= cur_addr + INC_A;
                    end
                end

                S_DONE: begin
                    wr_busy <= 1'b0;
                    wr_done <= 1'b1;
                    state   <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
