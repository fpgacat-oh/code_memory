`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: axi_inc_master
// Description: 最小 AXI4 主设备
//
//   功能：
//     1. 向 DDR3L 连续写入递增数：每个 128 bit 数据 = {96'b0, beat_index[31:0]}
//     2. 等待全部写响应（B）后，从同一地址读回
//     3. 逐拍与期望的递增数比较，统计错误
//     4. 每轮 N_BURST 个突发，每个突发 BURST_LEN 拍；一轮结束后循环
//
//   地址：base = 0，每个突发 16 拍 x 16 B = 256 B，突发首地址 256 B 对齐，
//         不会跨越 AXI4 的 4 KB 边界。
//
//   注意：写通道采用“先 AW 握手，再发 W 拍，最后等 B”的简单非流水结构，
//         
//////////////////////////////////////////////////////////////////////////////////
module axi_inc_master #(
    parameter integer BURST_LEN  = 16,   // 每个突发的拍数（= AWLEN + 1）
    parameter integer N_BURST    = 32,   // 每轮突发数
    parameter integer GAP_CYCLES = 64    // 写/读之间的空拍
)(
    input  wire         clk,                 // ui_clk = 100 MHz
    input  wire         rst_n,               // aresetn，低有效
    input  wire         init_calib_complete, // MIG 校准完成

    // AXI4 Write Address
    output wire [3:0]   m_axi_awid,
    output wire [31:0]  m_axi_awaddr,
    output wire [7:0]   m_axi_awlen,
    output wire [2:0]   m_axi_awsize,
    output wire [1:0]   m_axi_awburst,
    output wire         m_axi_awlock,
    output wire [3:0]   m_axi_awcache,
    output wire [2:0]   m_axi_awprot,
    output wire [3:0]   m_axi_awqos,
    output wire         m_axi_awvalid,
    input  wire         m_axi_awready,

    // AXI4 Write Data
    output wire [127:0] m_axi_wdata,
    output wire [15:0]  m_axi_wstrb,
    output wire         m_axi_wlast,
    output wire         m_axi_wvalid,
    input  wire         m_axi_wready,

    // AXI4 Write Response
    input  wire [3:0]   m_axi_bid,
    input  wire [1:0]   m_axi_bresp,
    input  wire         m_axi_bvalid,
    output wire         m_axi_bready,

    // AXI4 Read Address
    output wire [3:0]   m_axi_arid,
    output wire [31:0]  m_axi_araddr,
    output wire [7:0]   m_axi_arlen,
    output wire [2:0]   m_axi_arsize,
    output wire [1:0]   m_axi_arburst,
    output wire         m_axi_arlock,
    output wire [3:0]   m_axi_arcache,
    output wire [2:0]   m_axi_arprot,
    output wire [3:0]   m_axi_arqos,
    output wire         m_axi_arvalid,
    input  wire         m_axi_arready,

    // AXI4 Read Data
    input  wire [3:0]   m_axi_rid,
    input  wire [127:0] m_axi_rdata,
    input  wire [1:0]   m_axi_rresp,
    input  wire         m_axi_rlast,
    input  wire         m_axi_rvalid,
    output wire         m_axi_rready,

    // 状态输出
    output reg          done_seen,      // 至少完成过一轮
    output reg          err_flag,       // 错误锁存
    output reg  [31:0]  err_cnt,        // 错误计数
    output wire [4:0]   burst_idx_dbg,  // 当前突发序号
    output wire [3:0]   beat_idx_dbg,   // 突发内拍序号
    output wire [3:0]   state_dbg       // 状态机
);

    //------------------------------------------------------------
    // 常量与固定 AXI 属性
    //------------------------------------------------------------
    localparam [3:0] S_IDLE   = 4'd0,
                     S_WR_AW  = 4'd1,
                     S_WR_W   = 4'd2,
                     S_WR_B   = 4'd3,
                     S_GAP_W  = 4'd4,
                     S_RD_AR  = 4'd5,
                     S_RD_R   = 4'd6,
                     S_GAP_R  = 4'd7,
                     S_DONE   = 4'd8;

    localparam integer TOTAL_BEAT = BURST_LEN * N_BURST;

    reg  [3:0]  state;
    reg  [4:0]  burst_idx;
    reg  [3:0]  beat_in_burst;
    reg  [8:0]  wr_beat;
    reg  [8:0]  rd_beat;
    reg  [6:0]  gap_cnt;

    // 固定属性
    assign m_axi_awid    = 4'd0;
    assign m_axi_awsize  = 3'b100;      // 2^4 = 16 B/拍
    assign m_axi_awburst = 2'b01;       // INCR
    assign m_axi_awlock  = 1'b0;
    assign m_axi_awcache = 4'd0;
    assign m_axi_awprot  = 3'd0;
    assign m_axi_awqos   = 4'd0;

    assign m_axi_arid    = 4'd0;
    assign m_axi_arsize  = 3'b100;
    assign m_axi_arburst = 2'b01;
    assign m_axi_arlock  = 1'b0;
    assign m_axi_arcache = 4'd0;
    assign m_axi_arprot  = 3'd0;
    assign m_axi_arqos   = 4'd0;

    // 地址：burst_idx * 256 B（每个突发 16 拍 x 16 B）
    assign m_axi_awaddr = {19'b0, burst_idx, 8'b0};
    assign m_axi_araddr = {19'b0, burst_idx, 8'b0};
    assign m_axi_awlen  = BURST_LEN - 1;
    assign m_axi_arlen  = BURST_LEN - 1;

    // 动态通道输出（组合，保证 VALID 期间数据稳定）
    assign m_axi_awvalid = (state == S_WR_AW);
    assign m_axi_wvalid  = (state == S_WR_W);
    assign m_axi_wdata   = {96'b0, 23'b0, wr_beat};
    assign m_axi_wstrb   = 16'hFFFF;
    assign m_axi_wlast   = (state == S_WR_W) && (beat_in_burst == BURST_LEN - 1);
    assign m_axi_bready  = (state == S_WR_B);

    assign m_axi_arvalid = (state == S_RD_AR);
    assign m_axi_rready  = (state == S_RD_R);

    assign burst_idx_dbg = burst_idx;
    assign beat_idx_dbg  = beat_in_burst;
    assign state_dbg     = state;

    //------------------------------------------------------------
    // 主状态机
    //------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= S_IDLE;
            burst_idx     <= 5'd0;
            beat_in_burst <= 4'd0;
            wr_beat       <= 9'd0;
            rd_beat       <= 9'd0;
            gap_cnt       <= 7'd0;
            done_seen     <= 1'b0;
            err_flag      <= 1'b0;
            err_cnt       <= 32'd0;
        end else begin
            case (state)
                //------------------------------------------------
                S_IDLE: begin
                    if (init_calib_complete) begin
                        burst_idx     <= 5'd0;
                        beat_in_burst <= 4'd0;
                        wr_beat       <= 9'd0;
                        rd_beat       <= 9'd0;
                        state         <= S_WR_AW;
                    end
                end

                //------------------------------------------------
                // 写：AW -> W 多拍 -> B
                //------------------------------------------------
                S_WR_AW: begin
                    if (m_axi_awready) begin
                        beat_in_burst <= 4'd0;
                        state         <= S_WR_W;
                    end
                end

                S_WR_W: begin
                    if (m_axi_wready) begin
                        wr_beat <= wr_beat + 9'd1;
                        if (beat_in_burst == BURST_LEN - 1)
                            state <= S_WR_B;
                        else
                            beat_in_burst <= beat_in_burst + 4'd1;
                    end
                end

                S_WR_B: begin
                    if (m_axi_bvalid) begin
                        if (m_axi_bresp != 2'b00) begin
                            err_cnt  <= err_cnt + 32'd1;
                            err_flag <= 1'b1;
                        end
                        if (burst_idx == N_BURST - 1) begin
                            state   <= S_GAP_W;
                            gap_cnt <= 7'd0;
                        end else begin
                            burst_idx     <= burst_idx + 5'd1;
                            beat_in_burst <= 4'd0;
                            state         <= S_WR_AW;
                        end
                    end
                end

                //------------------------------------------------
                // 写后空拍，再读
                //------------------------------------------------
                S_GAP_W: begin
                    if (gap_cnt == GAP_CYCLES - 1) begin
                        burst_idx     <= 5'd0;
                        beat_in_burst <= 4'd0;
                        rd_beat       <= 9'd0;
                        gap_cnt       <= 7'd0;
                        state         <= S_RD_AR;
                    end else begin
                        gap_cnt <= gap_cnt + 7'd1;
                    end
                end

                //------------------------------------------------
                // 读：AR -> R 多拍 -> 比对
                //------------------------------------------------
                S_RD_AR: begin
                    if (m_axi_arready) begin
                        beat_in_burst <= 4'd0;
                        state         <= S_RD_R;
                    end
                end

                S_RD_R: begin
                    if (m_axi_rvalid) begin
                        // 数据比对：期望 = {96'b0, rd_beat}
                        if (m_axi_rdata != {96'b0, 23'b0, rd_beat}) begin
                            err_cnt  <= err_cnt + 32'd1;
                            err_flag <= 1'b1;
                        end
                        // 响应检查
                        if (m_axi_rresp != 2'b00) begin
                            err_cnt  <= err_cnt + 32'd1;
                            err_flag <= 1'b1;
                        end
                        // RLAST 必须恰好在最后一拍
                        if (m_axi_rlast != (beat_in_burst == BURST_LEN - 1)) begin
                            err_cnt  <= err_cnt + 32'd1;
                            err_flag <= 1'b1;
                        end

                        rd_beat <= rd_beat + 9'd1;

                        if (m_axi_rlast) begin
                            if (burst_idx == N_BURST - 1) begin
                                state <= S_DONE;
                            end else begin
                                burst_idx     <= burst_idx + 5'd1;
                                beat_in_burst <= 4'd0;
                                state         <= S_RD_AR;
                            end
                        end else begin
                            beat_in_burst <= beat_in_burst + 4'd1;
                        end
                    end
                end

                //------------------------------------------------
                // 一轮结束，记录结果并准备下一轮
                //------------------------------------------------
                S_DONE: begin
                    done_seen <= 1'b1;
                    if (err_cnt != 32'd0)
                        err_flag <= 1'b1;
                    burst_idx     <= 5'd0;
                    beat_in_burst <= 4'd0;
                    wr_beat       <= 9'd0;
                    rd_beat       <= 9'd0;
                    gap_cnt       <= 7'd0;
                    state         <= S_GAP_R;
                end

                S_GAP_R: begin
                    if (gap_cnt == GAP_CYCLES - 1) begin
                        gap_cnt <= 7'd0;
                        state   <= S_WR_AW;
                    end else begin
                        gap_cnt <= gap_cnt + 7'd1;
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
