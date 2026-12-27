`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : dat_gen
// Description : 统一数据源发生器（DDR 接口无关）
//
//   设计目标：本模块只产生「标准流式数据」，不含任何 DDR 接口细节。
//   下游由 native_adapter / axi_adapter 负责翻译，因此换 DDR 接口时
//   本模块一行不用改 —— 这就是「数据端无脑接任何 DDR」的实现方式。
//
//   握手方式：标准 valid/ready（AXI-Stream 风格）
//     - dout_vld : 本模块声明 data_out 有效
//     - dout_rdy : 下游声明已接收
//     - 两者同时为 1 的那一拍才算「传输完成」，内部计数才前进
//   这样即使 MIG 的 app_rdy/app_wdf_rdy（或 AXI 的 wready）随机停顿，
//   也不会丢数据或错位。
//
//   数据源（VIO 运行时切换）：
//     src_sel = 0 : 递增数  —— 每拍 +1，128bit 全宽计数，每组从 0 开始
//     src_sel = 1 : PRBS    —— 128bit 全宽 LFSR（x^128 + x^126 + x^127 + 1）
//                             每组从固定种子开始，保证写读两侧可重算出同样序列
//
//   一组长度：
//     len_cfg 为 VIO 给的目标长度，内部 clamp：
//       - 向下取整到 ALIGN(8) 的倍数
//       - 限幅到 [MIN_BEATS(8), MAX_BEATS(1024)]
//     写阶段开始时锁存，整个写+读阶段使用同一值。
//
//   端口语义（严格按需求命名）：
//     data_out    : 当前拍数据
//     dout_vld    : 当前拍数据有效
//     data_length : 本组长度（锁存后的值）
//     data_last   : 本组最后一拍（与 dout_vld 同拍）
//
//////////////////////////////////////////////////////////////////////////////////
module dat_gen #(
    parameter int DATA_W    = 128,
    parameter int MAX_BEATS = 1024,
    parameter int MIN_BEATS = 8,
    parameter int ALIGN     = 8,
    parameter int LEN_W     = 16
)(
    input  logic                clk         ,
    input  logic                rst_n       ,

    // ---- 控制（来自 VIO）----
    input  logic                src_sel     , // 0=递增 1=PRBS
    input  logic [LEN_W-1:0]    len_cfg     , // 目标长度

    // ---- 启动与流控 ----
    input  logic                gen_en      , // 单拍脉冲：启动一组，锁存长度
    input  logic                dout_rdy    , // 下游已接收当前拍

    // ---- 流式输出（给下游适配层）----
    output logic [DATA_W-1:0]   data_out    ,
    output logic                dout_vld    ,
    output logic [LEN_W-1:0]    data_length ,
    output logic                data_last
);

    //============================================================
    // 1. 长度合法性处理：向下对齐 + 限幅
    //============================================================
    logic [LEN_W-1:0] len_clamped;

    always_comb begin
        logic [LEN_W-1:0] t;
        t = (len_cfg / ALIGN) * ALIGN;     // ALIGN=8 时等价于清零低 3 位
        if (t < LEN_W'(MIN_BEATS))
            len_clamped = LEN_W'(MIN_BEATS);
        else if (t > LEN_W'(MAX_BEATS))
            len_clamped = LEN_W'(MAX_BEATS);
        else
            len_clamped = t;
    end

    //============================================================
    // 2. 长度锁存 + 运行状态 + 拍计数
    //============================================================
    logic [LEN_W-1:0] len_latched;
    logic             running;
    logic [LEN_W-1:0] beat_cnt;      // 已完成的传输拍数

    logic fire;                      // 本拍完成一次传输
    assign fire     = dout_vld & dout_rdy;

    assign dout_vld = running;
    assign data_last = running && (beat_cnt == (len_latched - 1'b1));

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            len_latched <= LEN_W'(MIN_BEATS);
            running     <= 1'b0;
            beat_cnt    <= '0;
        end else if (gen_en) begin
            len_latched <= len_clamped;   // 启动新一组
            running     <= 1'b1;
            beat_cnt    <= '0;
        end else if (fire) begin
            if (beat_cnt == (len_latched - 1'b1)) begin
                running  <= 1'b0;         // 本组传输完毕
                beat_cnt <= '0;
            end else begin
                beat_cnt <= beat_cnt + 1'b1;
            end
        end
    end

    assign data_length = len_latched;

    //============================================================
    // 3. 数据源 A：递增数（每拍 +1）
    //============================================================
    logic [DATA_W-1:0] inc_val;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            inc_val <= '0;
        else if (gen_en)
            inc_val <= '0;                // 每组从 0 重新开始
        else if (fire)
            inc_val <= inc_val + 1'b1;
    end

    //============================================================
    // 4. 数据源 B：128bit LFSR（x^128 + x^126 + x^127 + 1）
    //    抽头 bit127 / bit125 / bit126 异或回灌 bit0
    //============================================================
    localparam logic [DATA_W-1:0] PRBS_SEED =
        128'h0123_4567_89AB_CDEF_FEDC_BA98_7654_3210;

    logic [DATA_W-1:0] prbs_val;
    logic              prbs_fb;

    assign prbs_fb = prbs_val[DATA_W-1] ^ prbs_val[DATA_W-3] ^ prbs_val[DATA_W-2];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            prbs_val <= PRBS_SEED;
        else if (gen_en)
            prbs_val <= PRBS_SEED;        // 每组重置种子
        else if (fire)
            prbs_val <= {prbs_val[DATA_W-2:0], prbs_fb};
    end

    //============================================================
    // 5. 数据源选择
    //============================================================
    assign data_out = src_sel ? prbs_val : inc_val;

endmodule
