`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_native_wr
// Description : Native 接口「写通道」—— 独立模块，只负责把 dat_gen 数据写入 DDR
//
//   职责边界（刻意与读通道完全分离，便于各自独立的 ILA 抓取）：
//     - 内含写侧 dat_gen 实例
//     - 负责 app_en / app_cmd=WRITE / app_wdf_wren / app_wdf_data
//     - 输出写地址 app_addr
//     - 完成时给 wr_done 单拍脉冲
//
//   关键：MIG 写握手必须 app_rdy 与 app_wdf_rdy「同时」有效才发命令，
//         否则命令被采走而写数据未进 FIFO，命令/数据错位。
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_native_wr #(
    parameter int DATA_W = 128,
    parameter int ADDR_W = 28,
    parameter int LEN_W  = 16
)(
    input  logic                clk          ,
    input  logic                rst_n        ,

    // ---- 控制（由 ctrl 给出）----
    input  logic                start        , // 单拍：启动写
    input  logic                src_sel      ,
    input  logic [LEN_W-1:0]    len          , // 已锁存的长度

    // ---- MIG 写侧 ----
    output logic [ADDR_W-1:0]   app_addr     ,
    output logic                app_en       ,
    output logic [DATA_W-1:0]   app_wdf_data ,
    output logic                app_wdf_end  ,
    output logic [DATA_W/8-1:0] app_wdf_mask ,
    output logic                app_wdf_wren ,
    input  logic                app_rdy      ,
    input  logic                app_wdf_rdy  ,

    // ---- 状态 ----
    output logic                wr_done      , // 单拍：写完 len 拍
    output logic [LEN_W-1:0]    wr_cnt       , // 已写入拍数
    output logic [LEN_W-1:0]    wr_beat_dbg    // 当前拍号（供 ILA 观察）
);

    localparam int BL8_STEP = 8;    // BL8 地址步长

    // 握手信号需先声明（dat_gen 的 dout_rdy 依赖它）
    logic wr_fire;
    logic running;
    logic [LEN_W-1:0] wr_cnt_r;

    //============================================================
    // 写侧数据源
    //============================================================
    logic [DATA_W-1:0] gen_data;
    logic              gen_vld;
    logic [LEN_W-1:0]  gen_len;
    logic              gen_last;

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
        .gen_en      (start),
        .dout_rdy    (wr_fire),
        .data_out    (gen_data),
        .dout_vld    (gen_vld),
        .data_length (gen_len),
        .data_last   (gen_last)
    );

    //============================================================
    // 写握手：必须 gen_vld（避免第一拍用到寄存器残值）
    //============================================================
    // running：从 start 到 wr_done
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)          running <= 1'b0;
        else if (start)      running <= 1'b1;
        else if (wr_done)    running <= 1'b0;
    end

    assign wr_fire = running && gen_vld && app_rdy && app_wdf_rdy &&
                     (wr_cnt_r < len);

    //============================================================
    // 拍计数
    //============================================================
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)          wr_cnt_r <= '0;
        else if (start)      wr_cnt_r <= '0;
        else if (wr_fire)    wr_cnt_r <= wr_cnt_r + 1'b1;
    end

    assign wr_cnt      = wr_cnt_r;
    assign wr_beat_dbg = wr_cnt_r;

    // 写完脉冲：达到 len 的那一拍
    logic wr_done_r;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)             wr_done_r <= 1'b0;
        else if (start)         wr_done_r <= 1'b0;
        else if (wr_fire && (wr_cnt_r == (len - 1'b1)))
                                wr_done_r <= 1'b1;
        else                    wr_done_r <= 1'b0;
    end
    assign wr_done = wr_done_r;

    //============================================================
    // 输出到 MIG
    //============================================================
    assign app_addr     = ADDR_W'(wr_cnt_r * BL8_STEP);
    assign app_en       = wr_fire;
    assign app_wdf_data = gen_data;
    assign app_wdf_wren = wr_fire;
    assign app_wdf_end  = wr_fire;
    assign app_wdf_mask = '0;

endmodule
