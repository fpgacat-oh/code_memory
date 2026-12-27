`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_native_rd
// Description : Native 接口「读通道」—— 独立模块，只负责从 DDR 读回并逐拍比对
//
//   职责边界（与写通道完全分离，便于独立 ILA 抓取）：
//     - 负责发 READ 命令（app_cmd=READ）
//     - 接收 app_rd_data / app_rd_data_valid
//     - 按「已收拍数」直接算出期望值并逐拍比对（校验数据 + 顺序）
//     - 完成时给 rd_done 单拍脉冲
//
//   期望值算法（不用第二个 dat_gen，因其 valid 无法与 rd_valid 对齐）：
//     递增模式：期望 = rd_cnt
//     PRBS  模式：影子 LFSR，进读阶段时重置种子，每收一拍推进一次
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_native_rd #(
    parameter int DATA_W = 128,
    parameter int ADDR_W = 28,
    parameter int LEN_W  = 16
)(
    input  logic                clk           ,
    input  logic                rst_n         ,

    // ---- 控制（由 ctrl 给出）----
    input  logic                start         , // 单拍：启动读
    input  logic                src_sel       ,
    input  logic [LEN_W-1:0]    len           ,

    // ---- MIG 读侧 ----
    output logic [ADDR_W-1:0]   app_addr      ,
    output logic                app_en        ,
    input  logic [DATA_W-1:0]   app_rd_data   ,
    input  logic                app_rd_data_valid,
    input  logic                app_rdy       ,

    // ---- 状态 ----
    output logic                rd_done       , // 单拍：收满 len 拍
    output logic [LEN_W-1:0]    rd_cnt        , // 已收拍数
    output logic [15:0]         err_cnt       , // 比对错误数
    output logic [DATA_W-1:0]   exp_data_dbg  , // 当前期望值（供 ILA 观察）
    output logic [DATA_W-1:0]   rd_data_dbg     // 当前读回值（供 ILA 观察）
);

    localparam int BL8_STEP = 8;
    localparam logic [DATA_W-1:0] PRBS_SEED =
        128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210;

    //============================================================
    // 运行状态
    //============================================================
    logic running;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)          running <= 1'b0;
        else if (start)      running <= 1'b1;
        else if (rd_done)    running <= 1'b0;
    end

    //============================================================
    // 读命令发出
    //============================================================
    logic [LEN_W-1:0] rd_cmd_cnt;
    logic rd_cmd_fire;

    assign rd_cmd_fire = running && app_rdy && (rd_cmd_cnt < len);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)             rd_cmd_cnt <= '0;
        else if (start)         rd_cmd_cnt <= '0;
        else if (rd_cmd_fire)   rd_cmd_cnt <= rd_cmd_cnt + 1'b1;
    end

    // 读地址用「已发命令数」，保证与写地址序列一致
    assign app_addr = ADDR_W'(rd_cmd_cnt * BL8_STEP);
    assign app_en   = rd_cmd_fire;

    //============================================================
    // 期望值：递增
    //============================================================
    logic [DATA_W-1:0] exp_inc;
    assign exp_inc = DATA_W'(rd_cnt);

    //============================================================
    // 期望值：PRBS 影子 LFSR
    //============================================================
    logic [DATA_W-1:0] exp_prbs;
    logic              exp_prbs_fb;
    assign exp_prbs_fb = exp_prbs[DATA_W-1] ^ exp_prbs[DATA_W-3] ^ exp_prbs[DATA_W-2];

    logic start_d;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)      start_d <= 1'b0;
        else             start_d <= start;
    end
    logic enter;                 // 进入读阶段的第一拍
    assign enter = start & ~start_d;

    logic rd_data_fire;
    assign rd_data_fire = app_rd_data_valid && running;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            exp_prbs <= PRBS_SEED;
        else if (enter)
            exp_prbs <= PRBS_SEED;
        else if (rd_data_fire)
            exp_prbs <= {exp_prbs[DATA_W-2:0], exp_prbs_fb};
    end

    assign exp_data_dbg = src_sel ? exp_prbs : exp_inc;

    //============================================================
    // 比对 + 计数
    //============================================================
    logic [LEN_W-1:0] rd_cnt_r;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_cnt_r <= '0;
            err_cnt  <= '0;
        end else if (start) begin
            rd_cnt_r <= '0;
            err_cnt  <= '0;
        end else if (rd_data_fire) begin
            rd_cnt_r <= rd_cnt_r + 1'b1;
            // 逐拍比对：数据错 或 顺序错位 都计入 err_cnt
            if (app_rd_data != exp_data_dbg)
                err_cnt <= err_cnt + 1'b1;
        end
    end

    assign rd_cnt      = rd_cnt_r;
    assign rd_data_dbg = app_rd_data;

    //============================================================
    // 完成脉冲：收满 len 拍
    //============================================================
    logic rd_done_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)             rd_done_r <= 1'b0;
        else if (start)         rd_done_r <= 1'b0;
        else if (rd_data_fire && (rd_cnt == (len - 1'b1)))
                                rd_done_r <= 1'b1;
        else                    rd_done_r <= 1'b0;
    end
    assign rd_done = rd_done_r;

endmodule
