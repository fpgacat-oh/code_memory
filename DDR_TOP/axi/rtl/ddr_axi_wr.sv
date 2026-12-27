`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_axi_wr
// Description : AXI4 接口「写通道」—— 独立模块，只负责把 dat_gen 数据写入 DDR
//
//   职责：
//     - 内含写侧 dat_gen 实例
//     - 负责 AW / W / B 三个通道的握手
//     - 自动按 256 拍拆 burst（AXI4 单次上限）
//     - 完成时给 wr_done 单拍脉冲
//
//   AXI4 要点：
//     - awlen = 拍数 - 1（256 拍时 = 255）
//     - wlast 标志每个 burst 的最后一拍
//     - 多 burst 时 dat_gen 只在第一个 burst 启动，数据序列连续
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_axi_wr #(
    parameter int DATA_W    = 128,
    parameter int ADDR_W    = 32,
    parameter int LEN_W     = 16,
    parameter int MAX_BURST = 256
)(
    input  logic                clk          ,
    input  logic                rst_n        ,

    // ---- 控制 ----
    input  logic                start        ,
    input  logic                src_sel      ,
    input  logic [LEN_W-1:0]    len          ,

    // ---- AXI4 写地址通道 ----
    output logic [ADDR_W-1:0]   m_axi_awaddr ,
    output logic [7:0]          m_axi_awlen  ,
    output logic [2:0]          m_axi_awsize ,
    output logic [1:0]          m_axi_awburst,
    output logic                m_axi_awvalid,
    input  logic                m_axi_awready,

    // ---- AXI4 写数据通道 ----
    output logic [DATA_W-1:0]   m_axi_wdata  ,
    output logic [DATA_W/8-1:0] m_axi_wstrb  ,
    output logic                m_axi_wlast  ,
    output logic                m_axi_wvalid ,
    input  logic                m_axi_wready ,

    // ---- AXI4 写响应通道 ----
    input  logic [1:0]          m_axi_bresp  ,
    input  logic                m_axi_bvalid ,
    output logic                m_axi_bready ,

    // ---- 状态 ----
    output logic                wr_done      ,
    output logic [LEN_W-1:0]    wr_cnt       ,
    output logic [LEN_W-1:0]    burst_done   ,  // 已完成 burst 数
    output logic [DATA_W-1:0]   wr_data_dbg     // 写数据（ILA_wr）
);

    localparam int BYTES_PER_BEAT = DATA_W / 8;

    //============================================================
    // 状态
    //============================================================
    typedef enum logic [2:0] {
        S_IDLE = 3'd0,
        S_AW   = 3'd1,
        S_W     = 3'd2,
        S_B    = 3'd3
    } wstate_e;

    wstate_e wst;

    logic running, running_d;
    assign running_d = running;

    //============================================================
    // 数据源
    //============================================================
    logic [DATA_W-1:0] gen_data;
    logic              gen_vld;
    logic [LEN_W-1:0]  gen_len;
    logic              gen_last;
    logic              gen_start;
    logic              w_fire;

    assign w_fire = m_axi_wvalid && m_axi_wready;

    dat_gen #(
        .DATA_W    (DATA_W),
        .MAX_BEATS (1024),
        .MIN_BEATS (8),
        .ALIGN     (8),
        .LEN_W     (LEN_W)
    ) u_dat_gen_wr (
        .clk         (clk),
        .rst_n       (rst_n),
        .src_sel     (src_sel),
        .len_cfg     (len),
        .gen_en      (gen_start),
        .dout_rdy    (w_fire),
        .data_out    (gen_data),
        .dout_vld    (gen_vld),
        .data_length (gen_len),
        .data_last   (gen_last)
    );

    // 只在第一个 burst 启动 dat_gen（否则序列会从 0 重来）
    logic state_w_d;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) state_w_d <= 1'b0;
        else        state_w_d <= (wst == S_W);
    end
    assign gen_start = (wst == S_W) & ~state_w_d & (wr_cnt == '0);

    //============================================================
    // burst 拆分
    //============================================================
    logic [LEN_W-1:0] burst_done_wr;
    logic [LEN_W-1:0] wr_cnt_r;
    logic [LEN_W-1:0] beat_in_burst;

    logic [8:0] cur_burst_len;
    always_comb begin
        logic [LEN_W-1:0] remain;
        remain = len - burst_done_wr * MAX_BURST;
        cur_burst_len = (remain > MAX_BURST) ? 9'(MAX_BURST) : 9'(remain);
    end

    //============================================================
    // 输出
    //============================================================
    assign m_axi_awaddr  = ADDR_W'(wr_cnt_r * BYTES_PER_BEAT);
    assign m_axi_awlen   = 8'(cur_burst_len - 1);
    assign m_axi_awsize  = 3'b100;      // 16 字节/beat
    assign m_axi_awburst = 2'b01;       // INCR
    assign m_axi_awvalid = (wst == S_AW);

    assign m_axi_wdata   = gen_data;
    assign m_axi_wstrb   = '1;
    assign m_axi_wvalid  = (wst == S_W) && gen_vld;
    assign m_axi_wlast   = m_axi_wvalid && (beat_in_burst == LEN_W'(cur_burst_len - 1));
    assign m_axi_bready  = (wst == S_B);

    assign wr_data_dbg = gen_data;

    //============================================================
    // 状态机
    //============================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wst <= S_IDLE;
        end else begin
            case (wst)
                S_IDLE : if (start)           wst <= S_AW;
                S_AW   : if (m_axi_awready)   wst <= S_W;
                S_W    : if (w_fire && m_axi_wlast) wst <= S_B;
                S_B    : if (m_axi_bvalid) begin
                    if (wr_cnt_r >= len) wst <= S_IDLE;  // 全部写完
                    else                 wst <= S_AW;    // 还有 burst
                end
                default: wst <= S_IDLE;
            endcase
        end
    end

    //============================================================
    // 计数
    //============================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            beat_in_burst <= '0;
            wr_cnt_r      <= '0;
            burst_done_wr <= '0;
        end else if (start) begin
            beat_in_burst <= '0;
            wr_cnt_r      <= '0;
            burst_done_wr <= '0;
        end else if (w_fire) begin
            wr_cnt_r <= wr_cnt_r + 1'b1;
            if (m_axi_wlast) begin
                beat_in_burst <= '0;
                burst_done_wr <= burst_done_wr + 1'b1;
            end else begin
                beat_in_burst <= beat_in_burst + 1'b1;
            end
        end
    end

    assign wr_cnt     = wr_cnt_r;
    assign burst_done = burst_done_wr;

    //============================================================
    // 完成脉冲
    //============================================================
    logic wr_done_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)     wr_done_r <= 1'b0;
        else if (start) wr_done_r <= 1'b0;
        else if (wst == S_B && m_axi_bvalid && (wr_cnt_r >= len))
                        wr_done_r <= 1'b1;
        else            wr_done_r <= 1'b0;
    end
    assign wr_done = wr_done_r;

endmodule
