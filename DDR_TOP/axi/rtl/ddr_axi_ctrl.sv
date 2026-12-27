`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_axi_ctrl
// Description : AXI4 适配层「协调器」—— 只做流程控制，读写实体在独立模块里
//
//   结构（读写通道完全分离，各自可被独立 ILA 抓取）：
//
//     ddr_axi_ctrl（本文件：流程协调）
//        ├── ddr_axi_wr.sv   写通道（AW/W/B + 写侧 dat_gen）
//        └── ddr_axi_rd.sv   读通道（AR/R + 期望值比对）
//
//   流程：
//     IDLE --en↑--> WRITE(写 len 拍) --> READ(读回 len 拍) --> DONE --> IDLE
//
//   与 native 版唯一区别是两个通道实体的协议不同，协调逻辑完全对称。
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_axi_ctrl #(
    parameter int DATA_W    = 128,
    parameter int ADDR_W    = 32,
    parameter int LEN_W     = 16,
    parameter int MAX_BURST = 256
)(
    input  logic                clk           ,
    input  logic                rst_n         ,

    // ---- VIO 控制 ----
    input  logic                en            ,
    input  logic                src_sel       ,
    input  logic [LEN_W-1:0]    len_cfg       ,

    // ---- AXI4 写地址 ----
    output logic [ADDR_W-1:0]   m_axi_awaddr  ,
    output logic [7:0]          m_axi_awlen   ,
    output logic [2:0]          m_axi_awsize  ,
    output logic [1:0]          m_axi_awburst ,
    output logic                m_axi_awvalid ,
    input  logic                m_axi_awready ,

    // ---- AXI4 写数据 ----
    output logic [DATA_W-1:0]   m_axi_wdata   ,
    output logic [DATA_W/8-1:0] m_axi_wstrb   ,
    output logic                m_axi_wlast   ,
    output logic                m_axi_wvalid  ,
    input  logic                m_axi_wready  ,

    // ---- AXI4 写响应 ----
    input  logic [1:0]          m_axi_bresp   ,
    input  logic                m_axi_bvalid  ,
    output logic                m_axi_bready  ,

    // ---- AXI4 读地址 ----
    output logic [ADDR_W-1:0]   m_axi_araddr  ,
    output logic [7:0]          m_axi_arlen   ,
    output logic [2:0]          m_axi_arsize  ,
    output logic [1:0]          m_axi_arburst ,
    output logic                m_axi_arvalid ,
    input  logic                m_axi_arready ,

    // ---- AXI4 读数据 ----
    input  logic [DATA_W-1:0]   m_axi_rdata   ,
    input  logic [1:0]          m_axi_rresp   ,
    input  logic                m_axi_rlast   ,
    input  logic                m_axi_rvalid  ,
    output logic                m_axi_rready  ,

    // ---- 状态 ----
    output logic                busy          ,
    output logic                pass          ,
    output logic                fail          ,
    output logic [15:0]         err_cnt       ,
    output logic [15:0]         wr_cnt_dbg    ,
    output logic [15:0]         rd_cnt_dbg    ,

    // ---- 调试观测（供两个 ILA 分抓）----
    output logic [DATA_W-1:0]   wr_data_dbg   ,
    output logic [DATA_W-1:0]   rd_data_dbg   ,
    output logic [DATA_W-1:0]   exp_data_dbg  ,
    output logic                wr_done_dbg   ,
    output logic                rd_done_dbg   ,
    output logic [LEN_W-1:0]    len_latched_dbg,
    output logic                wr_active_dbg ,
    output logic                rd_active_dbg
);

    //============================================================
    // 0. 状态
    //============================================================
    typedef enum logic [2:0] {
        S_IDLE  = 3'd0,
        S_WRITE = 3'd1,
        S_READ  = 3'd2,
        S_DONE  = 3'd3
    } state_e;

    state_e state;

    //============================================================
    // 1. en 上升沿
    //============================================================
    logic en_d0, en_d1, en_d2;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            en_d0 <= 1'b0; en_d1 <= 1'b0; en_d2 <= 1'b0;
        end else begin
            en_d0 <= en;
            en_d1 <= en_d0;
            en_d2 <= en_d1;
        end
    end
    logic en_rise;
    assign en_rise = en_d1 & ~en_d2;

    //============================================================
    // 2. 长度锁存
    //============================================================
    logic [LEN_W-1:0] len_cfg_clamped;
    always_comb begin
        logic [LEN_W-1:0] t;
        t = (len_cfg / 8) * 8;
        if (t < LEN_W'(8))         len_cfg_clamped = LEN_W'(8);
        else if (t > LEN_W'(1024)) len_cfg_clamped = LEN_W'(1024);
        else                       len_cfg_clamped = t;
    end

    logic [LEN_W-1:0] len_latched;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            len_latched <= LEN_W'(8);
        else if (state == S_IDLE && en_rise)
            len_latched <= len_cfg_clamped;
    end
    assign len_latched_dbg = len_latched;

    //============================================================
    // 3. 启动脉冲
    //============================================================
    assign wr_active_dbg = (state == S_WRITE);
    assign rd_active_dbg = (state == S_READ);

    logic state_wr_d, state_rd_d;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state_wr_d <= 1'b0;
            state_rd_d <= 1'b0;
        end else begin
            state_wr_d <= (state == S_WRITE);
            state_rd_d <= (state == S_READ);
        end
    end
    logic wr_start, rd_start;
    assign wr_start = (state == S_WRITE) & ~state_wr_d;
    assign rd_start = (state == S_READ)  & ~state_rd_d;

    //============================================================
    // 4. 写通道
    //============================================================
    logic wr_done;
    logic [LEN_W-1:0] wr_cnt, wr_burst_done;

    ddr_axi_wr #(
        .DATA_W    (DATA_W),
        .ADDR_W    (ADDR_W),
        .LEN_W     (LEN_W),
        .MAX_BURST (MAX_BURST)
    ) u_wr (
        .clk            (clk),
        .rst_n          (rst_n),
        .start          (wr_start),
        .src_sel        (src_sel),
        .len            (len_latched),
        .m_axi_awaddr   (m_axi_awaddr),
        .m_axi_awlen    (m_axi_awlen),
        .m_axi_awsize   (m_axi_awsize),
        .m_axi_awburst  (m_axi_awburst),
        .m_axi_awvalid  (m_axi_awvalid),
        .m_axi_awready  (m_axi_awready),
        .m_axi_wdata    (m_axi_wdata),
        .m_axi_wstrb    (m_axi_wstrb),
        .m_axi_wlast    (m_axi_wlast),
        .m_axi_wvalid   (m_axi_wvalid),
        .m_axi_wready   (m_axi_wready),
        .m_axi_bresp    (m_axi_bresp),
        .m_axi_bvalid   (m_axi_bvalid),
        .m_axi_bready   (m_axi_bready),
        .wr_done        (wr_done),
        .wr_cnt         (wr_cnt),
        .burst_done     (wr_burst_done),
        .wr_data_dbg    (wr_data_dbg)
    );

    assign wr_done_dbg = wr_done;

    //============================================================
    // 5. 读通道
    //============================================================
    logic rd_done;
    logic [LEN_W-1:0] rd_cnt;
    logic [15:0] rd_err_cnt;

    ddr_axi_rd #(
        .DATA_W    (DATA_W),
        .ADDR_W    (ADDR_W),
        .LEN_W     (LEN_W),
        .MAX_BURST (MAX_BURST)
    ) u_rd (
        .clk            (clk),
        .rst_n          (rst_n),
        .start          (rd_start),
        .src_sel        (src_sel),
        .len            (len_latched),
        .m_axi_araddr   (m_axi_araddr),
        .m_axi_arlen    (m_axi_arlen),
        .m_axi_arsize   (m_axi_arsize),
        .m_axi_arburst  (m_axi_arburst),
        .m_axi_arvalid  (m_axi_arvalid),
        .m_axi_arready  (m_axi_arready),
        .m_axi_rdata    (m_axi_rdata),
        .m_axi_rresp    (m_axi_rresp),
        .m_axi_rlast    (m_axi_rlast),
        .m_axi_rvalid   (m_axi_rvalid),
        .m_axi_rready   (m_axi_rready),
        .rd_done        (rd_done),
        .rd_cnt         (rd_cnt),
        .err_cnt        (rd_err_cnt),
        .rd_data_dbg    (rd_data_dbg),
        .exp_data_dbg   (exp_data_dbg)
    );

    assign rd_done_dbg = rd_done;

    //============================================================
    // 6. 状态转移
    //============================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
        end else begin
            case (state)
                S_IDLE  : if (en_rise)  state <= S_WRITE;
                S_WRITE : if (wr_done)  state <= S_READ;
                S_READ  : if (rd_done)  state <= S_DONE;
                S_DONE  :               state <= S_IDLE;
                default :               state <= S_IDLE;
            endcase
        end
    end

    //============================================================
    // 7. 结果锁存
    //============================================================
    logic pass_r, fail_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pass_r <= 1'b0;
            fail_r <= 1'b0;
        end else if (state == S_IDLE && en_rise) begin
            pass_r <= 1'b0;
            fail_r <= 1'b0;
        end else if (state == S_DONE) begin
            pass_r <= (rd_err_cnt == 16'd0);
            fail_r <= (rd_err_cnt != 16'd0);
        end
    end

    assign busy       = (state != S_IDLE);
    assign pass       = pass_r;
    assign fail       = fail_r;
    assign err_cnt    = rd_err_cnt;
    assign wr_cnt_dbg = wr_cnt;
    assign rd_cnt_dbg = rd_cnt;

endmodule
