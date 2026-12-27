`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_axi_rd
// Description : AXI4 接口「读通道」—— 独立模块，只负责从 DDR 读回并逐拍比对
//
//  
//     - 负责 AR / R 两个通道的握手
//     - 自动按 256 拍拆 burst
//     - 按「已收拍数」直接算出期望值并逐拍比对
//     - 完成时给 rd_done 单拍脉冲
//
//   期望值算法（不用第二个 dat_gen，因其 valid 无法与 rvalid 对齐）：
//     递增模式：期望 = rd_cnt
//     PRBS  模式：影子 LFSR，进读阶段时重置种子，每收一拍推进一次
//
//   注意：读满判断必须用「total_rd + 1 >= len」，因为 rlast 那拍 total_rd 尚未累加。
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_axi_rd #(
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

    // ---- AXI4 读地址通道 ----
    output logic [ADDR_W-1:0]   m_axi_araddr ,
    output logic [7:0]          m_axi_arlen  ,
    output logic [2:0]          m_axi_arsize ,
    output logic [1:0]          m_axi_arburst,
    output logic                m_axi_arvalid,
    input  logic                m_axi_arready,

    // ---- AXI4 读数据通道 ----
    input  logic [DATA_W-1:0]   m_axi_rdata  ,
    input  logic [1:0]          m_axi_rresp  ,
    input  logic                m_axi_rlast  ,
    input  logic                m_axi_rvalid ,
    output logic                m_axi_rready ,

    // ---- 状态 ----
    output logic                rd_done      ,
    output logic [LEN_W-1:0]    rd_cnt       ,
    output logic [15:0]         err_cnt      ,
    output logic [DATA_W-1:0]   rd_data_dbg  ,  // 读回数据（ILA_rd）
    output logic [DATA_W-1:0]   exp_data_dbg    // 期望数据（ILA_rd）
);

    localparam int BYTES_PER_BEAT = DATA_W / 8;
    localparam logic [DATA_W-1:0] PRBS_SEED =
        128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210;

    //============================================================
    // 状态
    //============================================================
    typedef enum logic [2:0] {
        S_IDLE = 3'd0,
        S_AR   = 3'd1,
        S_R    = 3'd2
    } rstate_e;

    rstate_e rst_state;

    logic running;

    //============================================================
    // burst 拆分
    //============================================================
    logic [LEN_W-1:0] burst_done_rd;
    logic [LEN_W-1:0] total_rd;
    logic [LEN_W-1:0] beat_in_burst;

    logic [8:0] cur_burst_len;
    always_comb begin
        logic [LEN_W-1:0] remain;
        remain = len - burst_done_rd * MAX_BURST;
        cur_burst_len = (remain > MAX_BURST) ? 9'(MAX_BURST) : 9'(remain);
    end

    //============================================================
    // 输出
    //============================================================
    assign m_axi_araddr  = ADDR_W'(total_rd * BYTES_PER_BEAT);
    assign m_axi_arlen   = 8'(cur_burst_len - 1);
    assign m_axi_arsize  = 3'b100;
    assign m_axi_arburst = 2'b01;
    assign m_axi_arvalid = (rst_state == S_AR);
    assign m_axi_rready  = (rst_state == S_R);

    logic r_fire;
    assign r_fire = m_axi_rvalid && m_axi_rready;

    //============================================================
    // 期望值：递增
    //============================================================
    logic [DATA_W-1:0] exp_inc;
    assign exp_inc = DATA_W'(total_rd);

    //============================================================
    // 期望值：PRBS 影子 LFSR
    //============================================================
    logic [DATA_W-1:0] exp_prbs;
    logic              exp_prbs_fb;
    assign exp_prbs_fb = exp_prbs[DATA_W-1] ^ exp_prbs[DATA_W-3] ^ exp_prbs[DATA_W-2];

    logic start_d;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) start_d <= 1'b0;
        else        start_d <= start;
    end
    logic enter;
    assign enter = start & ~start_d;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            exp_prbs <= PRBS_SEED;
        else if (enter)
            exp_prbs <= PRBS_SEED;
        else if (r_fire)
            exp_prbs <= {exp_prbs[DATA_W-2:0], exp_prbs_fb};
    end

    assign exp_data_dbg = src_sel ? exp_prbs : exp_inc;
    assign rd_data_dbg  = m_axi_rdata;

    //============================================================
    // 状态机
    //============================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rst_state <= S_IDLE;
        end else begin
            case (rst_state)
                S_IDLE : if (start)          rst_state <= S_AR;
                S_AR   : if (m_axi_arready)  rst_state <= S_R;
                S_R    : if (r_fire && m_axi_rlast) begin
                    // 注意 total_rd+1：rlast 那拍 total_rd 尚未累加
                    if ((total_rd + 1'b1) >= len) rst_state <= S_IDLE;
                    else                          rst_state <= S_AR;
                end
                default: rst_state <= S_IDLE;
            endcase
        end
    end

    //============================================================
    // 计数 + 比对
    //============================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            beat_in_burst <= '0;
            total_rd      <= '0;
            burst_done_rd <= '0;
            err_cnt       <= '0;
        end else if (start) begin
            beat_in_burst <= '0;
            total_rd      <= '0;
            burst_done_rd <= '0;
            err_cnt       <= '0;
        end else if (r_fire) begin
            total_rd <= total_rd + 1'b1;
            // 逐拍比对：exp_data_dbg 由 total_rd 直接算出，与当前拍严格对齐
            if (m_axi_rdata != exp_data_dbg)
                err_cnt <= err_cnt + 1'b1;
            if (m_axi_rlast) begin
                beat_in_burst <= '0;
                burst_done_rd <= burst_done_rd + 1'b1;
            end else begin
                beat_in_burst <= beat_in_burst + 1'b1;
            end
        end
    end

    assign rd_cnt = total_rd;

    //============================================================
    // 完成脉冲
    //============================================================
    logic rd_done_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)     rd_done_r <= 1'b0;
        else if (start) rd_done_r <= 1'b0;
        else if (r_fire && m_axi_rlast && ((total_rd + 1'b1) >= len))
                        rd_done_r <= 1'b1;
        else            rd_done_r <= 1'b0;
    end
    assign rd_done = rd_done_r;

endmodule
