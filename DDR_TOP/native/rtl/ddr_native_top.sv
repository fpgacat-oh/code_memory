`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_native_top
// Description : DDR_TOP / Native 分支板级顶层
//
//   架构（与 axi 分支严格对称）：
//
//     VIO ──┬─ en（使能）
//           ├─ src_sel（数据源）
//           └─ len_cfg（长度）
//                 ↓
//            ddr_native_ctrl  ← 内含 2 个 dat_gen（写侧产生 / 读侧重算期望）
//                 ↓
//            MIG (app_* Native 接口)
//
//   验证：ILA 抓 en / 状态 / 地址 / 数据 / 错误计数，导出 CSV 离线判读
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_native_top #(
    parameter int DATA_W = 128,
    parameter int ADDR_W = 28,
    parameter int LEN_W  = 16
)(
    //========== 系统 ==========
    input  logic                    sys_clk     , // 50MHz (H4)
    input  logic                    sys_rst_n   , // 按键复位，低有效 (R14)

    //========== 状态指示 ==========
    output logic                    led_pass    , // 校验通过
    output logic                    led_fail    , // 校验失败
    output logic                    led_busy    , // 测试进行中
    output logic                    led_calib   , // MIG 校准完成

    //========== DDR3 物理接口 ==========
    inout  logic [ 15:0]            ddr3_dq     ,
    inout  logic [  1:0]            ddr3_dqs_p  ,
    inout  logic [  1:0]            ddr3_dqs_n  ,
    output logic [ 13:0]            ddr3_addr   ,
    output logic [  2:0]            ddr3_ba     ,
    output logic                    ddr3_ras_n  ,
    output logic                    ddr3_cas_n  ,
    output logic                    ddr3_we_n   ,
    output logic                    ddr3_reset_n,
    output logic [  0:0]            ddr3_ck_p   ,
    output logic [  0:0]            ddr3_ck_n   ,
    output logic [  0:0]            ddr3_cke    ,
    output logic [  0:0]            ddr3_cs_n   ,
    output logic [  1:0]            ddr3_dm     ,
    output logic [  0:0]            ddr3_odt
);

    //============================================================
    // 时钟与复位
    //   50MHz -> clk_wiz -> 200MHz -> MIG -> ui_clk 100MHz
    //============================================================
    logic clk_200m;
    logic mmcm_locked;
    logic ui_clk;
    logic ui_rst;            // ui_clk_sync_rst，高有效
    logic ui_rst_n;
    logic init_calib_complete;

    clk_wiz_0 u_clk_wiz (
        .clk_out1 (clk_200m),
        .locked   (mmcm_locked),
        .clk_in1  (sys_clk),
        .resetn   (1'b1)          // 诊断配置：不依赖按键，避免悬空干扰
    );

    // MIG 系统复位：与现有工程一致，仅依赖 MMCM 锁定
    logic [3:0] rst_sync;
    logic       sys_rst_sync_n;
    always_ff @(posedge clk_200m or negedge mmcm_locked) begin
        if (!mmcm_locked)
            rst_sync <= 4'h0;
        else
            rst_sync <= {rst_sync[2:0], 1'b1};
    end
    assign sys_rst_sync_n = rst_sync[3];

    assign ui_rst_n = ~ui_rst;

    //============================================================
    // VIO 控制信号
    //============================================================
    logic        vio_en;
    logic        vio_src_sel;
    logic [15:0] vio_len_cfg;

    vio_0 u_vio (
        .clk       (ui_clk),
        .probe_in0 (err_cnt),        // 观测：错误计数
        .probe_in1 (wr_cnt_dbg),     // 观测：已写笔数
        .probe_in2 (rd_cnt_dbg),     // 观测：已读笔数
        .probe_out0(vio_en),         // 控制：使能
        .probe_out1(vio_src_sel),    // 控制：数据源
        .probe_out2(vio_len_cfg)     // 控制：长度
    );

    //============================================================
    // Native 适配层
    //============================================================
    logic [ADDR_W-1:0]   app_addr;
    logic [2:0]          app_cmd;
    logic                app_en;
    logic [DATA_W-1:0]   app_wdf_data;
    logic                app_wdf_end;
    logic [DATA_W/8-1:0] app_wdf_mask;
    logic                app_wdf_wren;
    logic [DATA_W-1:0]   app_rd_data;
    logic                app_rd_data_end;
    logic                app_rd_data_valid;
    logic                app_rdy;
    logic                app_wdf_rdy;

    logic                busy;
    logic                pass;
    logic                fail;
    logic [15:0]         err_cnt;
    logic [15:0]         wr_cnt_dbg;
    logic [15:0]         rd_cnt_dbg;

    ddr_native_ctrl #(
        .DATA_W (DATA_W),
        .ADDR_W (ADDR_W),
        .LEN_W  (LEN_W)
    ) u_ctrl (
        .clk              (ui_clk),
        .rst_n            (ui_rst_n),
        .en               (vio_en),
        .src_sel          (vio_src_sel),
        .len_cfg          (vio_len_cfg),
        .app_addr         (app_addr),
        .app_cmd          (app_cmd),
        .app_en           (app_en),
        .app_wdf_data     (app_wdf_data),
        .app_wdf_end      (app_wdf_end),
        .app_wdf_mask     (app_wdf_mask),
        .app_wdf_wren     (app_wdf_wren),
        .app_rd_data      (app_rd_data),
        .app_rd_data_end  (app_rd_data_end),
        .app_rd_data_valid(app_rd_data_valid),
        .app_rdy          (app_rdy),
        .app_wdf_rdy      (app_wdf_rdy),
        .busy             (busy),
        .pass             (pass),
        .fail             (fail),
        .err_cnt          (err_cnt),
        .wr_cnt_dbg       (wr_cnt_dbg),
        .rd_cnt_dbg       (rd_cnt_dbg),
        // 调试观测
        .wr_data_dbg      (wr_data_dbg),
        .rd_data_dbg      (rd_data_dbg),
        .exp_data_dbg     (exp_data_dbg),
        .wr_done_dbg      (wr_done_dbg),
        .rd_done_dbg      (rd_done_dbg),
        .len_latched_dbg  (len_latched_dbg),
        .wr_active_dbg    (wr_active_dbg),
        .rd_active_dbg    (rd_active_dbg)
    );

    //============================================================
    // MIG
    //============================================================
    mig_7series_0 u_mig (
        .ddr3_dq            (ddr3_dq),
        .ddr3_dqs_p         (ddr3_dqs_p),
        .ddr3_dqs_n         (ddr3_dqs_n),
        .ddr3_addr          (ddr3_addr),
        .ddr3_ba            (ddr3_ba),
        .ddr3_ras_n         (ddr3_ras_n),
        .ddr3_cas_n         (ddr3_cas_n),
        .ddr3_we_n          (ddr3_we_n),
        .ddr3_reset_n       (ddr3_reset_n),
        .ddr3_ck_p          (ddr3_ck_p),
        .ddr3_ck_n          (ddr3_ck_n),
        .ddr3_cke           (ddr3_cke),
        .ddr3_cs_n          (ddr3_cs_n),
        .ddr3_dm            (ddr3_dm),
        .ddr3_odt           (ddr3_odt),

        .app_addr           (app_addr),
        .app_cmd            (app_cmd),
        .app_en             (app_en),
        .app_wdf_data       (app_wdf_data),
        .app_wdf_end        (app_wdf_end),
        .app_wdf_mask       (app_wdf_mask),
        .app_wdf_wren       (app_wdf_wren),
        .app_rd_data        (app_rd_data),
        .app_rd_data_end    (app_rd_data_end),
        .app_rd_data_valid  (app_rd_data_valid),
        .app_rdy            (app_rdy),
        .app_wdf_rdy        (app_wdf_rdy),
        .app_sr_req         (1'b0),
        .app_ref_req        (1'b0),
        .app_zq_req         (1'b0),
        .app_sr_active      (),
        .app_ref_ack        (),
        .app_zq_ack         (),

        .sys_clk_i          (clk_200m),
        .ui_clk             (ui_clk),
        .ui_clk_sync_rst    (ui_rst),
        .init_calib_complete(init_calib_complete),
        .device_temp        (),
        .sys_rst            (sys_rst_sync_n)
    );

    //============================================================
    // LED
    //============================================================
    assign led_pass  = pass;
    assign led_fail  = fail;
    assign led_busy  = busy;
    assign led_calib = init_calib_complete;

    //============================================================
    // 调试观测信号（供两个独立 ILA 分别抓取）
    //============================================================
    logic [DATA_W-1:0]   wr_data_dbg;
    logic [DATA_W-1:0]   rd_data_dbg;
    logic [DATA_W-1:0]   exp_data_dbg;
    logic                wr_done_dbg;
    logic                rd_done_dbg;
    logic [LEN_W-1:0]    len_latched_dbg;
    logic                wr_active_dbg;
    logic                rd_active_dbg;

    //============================================================
    // ILA_wr：只抓「写通道」
    //   触发：进入写阶段（wr_active 上升沿）
    //============================================================
    logic wr_active_d;
    always_ff @(posedge ui_clk or negedge ui_rst_n) begin
        if (!ui_rst_n) wr_active_d <= 1'b0;
        else           wr_active_d <= wr_active_dbg;
    end
    logic wr_trig;
    assign wr_trig = wr_active_dbg & ~wr_active_d;

    ila_wr u_ila_wr (
        .clk    (ui_clk),
        .probe0 (wr_trig),          // 0     触发
        .probe1 (vio_src_sel),      // 1
        .probe2 (len_latched_dbg),  // 2..17 长度
        .probe3 (app_en),           // 18    写命令有效
        .probe4 (app_addr),         // 19..46 写地址
        .probe5 (wr_data_dbg),      // 47..174 写数据
        .probe6 (app_wdf_wren),     // 175
        .probe7 (app_rdy),          // 176
        .probe8 (app_wdf_rdy),      // 177
        .probe9 (wr_cnt_dbg),       // 178..193 写计数
        .probe10(wr_done_dbg)       // 194   写完成
    );

    //============================================================
    // ILA_rd：只抓「读通道」
    //   触发：进入读阶段（rd_active 上升沿）
    //============================================================
    logic rd_active_d;
    always_ff @(posedge ui_clk or negedge ui_rst_n) begin
        if (!ui_rst_n) rd_active_d <= 1'b0;
        else           rd_active_d <= rd_active_dbg;
    end
    logic rd_trig;
    assign rd_trig = rd_active_dbg & ~rd_active_d;

    ila_rd u_ila_rd (
        .clk    (ui_clk),
        .probe0 (rd_trig),           // 0     触发
        .probe1 (vio_src_sel),       // 1
        .probe2 (len_latched_dbg),   // 2..17 长度
        .probe3 (app_en),            // 18    读命令有效
        .probe4 (app_addr),          // 19..46 读地址
        .probe5 (rd_data_dbg),       // 47..174 读回数据
        .probe6 (app_rd_data_valid), // 175
        .probe7 (app_rdy),           // 176
        .probe8 (rd_cnt_dbg),        // 177..192 读计数
        .probe9 (err_cnt),           // 193..208 错误计数
        .probe10(rd_done_dbg)        // 209   读完成
    );
    // 说明：去掉 exp_data(128bit) 探针以腾出 BRAM 提高深度到 2048，
    //       使 1024 拍能完整覆盖。期望值由 analyze_ila2.py 本地重算比对。

endmodule
