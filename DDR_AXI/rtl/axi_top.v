`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
//
//   与 DDR（Native）工程的区别：
//     - MIG 用户接口从 Native 改为 AXI4（128bit 数据、32bit 字节地址）
//     - 主设备直接使用 MIG 生成的 AXI4 例程（rtl/example_design/example_top.v，
//       内部例化 mig_7series_v4_2_axi4_tg 流量发生器，自动写/读/比对）
//     - 本文件只负责：50MHz -> 200MHz 时钟、复位同步、LED 指示、ILA 探针
//
//   LED 含义（与 Native 工程一致的三颗灯）：
//     led_busy (LED3/E22) = 1 : MIG 正在初始化/校准
//     led_pass (LED1/E21) = 1 : 校准完成且例程未报错
//     led_fail (LED2/D21) = 1 : 例程自检报错（cmd/data/write/read 错误锁存）
//////////////////////////////////////////////////////////////////////////////////
module axi_top (
    //========== 系统 ==========
    input  wire                   sys_clk,          // 50MHz 系统时钟 (H4)
    input  wire                   sys_rst_n,        // 复位按键 (低有效，诊断版暂未接入复位链)

    //========== 状态指示 ==========
    output wire                   led_pass,
    output wire                   led_fail,
    output wire                   led_busy,

    //========== DDR3 物理接口（管脚由 MIG 自动生成的 XDC 约束）==========
    inout  wire [15:0]            ddr3_dq,
    inout  wire [1:0]             ddr3_dqs_p,
    inout  wire [1:0]             ddr3_dqs_n,
    output wire [13:0]            ddr3_addr,
    output wire [2:0]             ddr3_ba,
    output wire                   ddr3_ras_n,
    output wire                   ddr3_cas_n,
    output wire                   ddr3_we_n,
    output wire                   ddr3_reset_n,
    output wire [0:0]             ddr3_ck_p,
    output wire [0:0]             ddr3_ck_n,
    output wire [0:0]             ddr3_cke,
    output wire [0:0]             ddr3_cs_n,
    output wire [1:0]             ddr3_dm,
    output wire [0:0]             ddr3_odt
);

    //============================================================
    // 时钟与复位：50MHz -> clk_wiz -> 200MHz -> MIG sys_clk_i
    //   与 DDR(Native) 工程保持同一条时钟链
    //============================================================
    wire        mmcm_locked;
    wire        clk_200m;

    clk_wiz_0 u_clk_wiz (
        .clk_in1   (sys_clk),
        .clk_out1  (clk_200m),
        .resetn    (1'b1),         
        .locked    (mmcm_locked)
    );

    reg  [3:0]  rst_sync;
    always @(posedge clk_200m or negedge mmcm_locked) begin
        if (!mmcm_locked)
            rst_sync <= 4'b0000;
        else
            rst_sync <= {rst_sync[2:0], 1'b1};
    end
    // MIG sys_rst 为 ACTIVE LOW（.prj 中 SysResetPolarity = ACTIVE LOW）
    //   -> 释放复位时 sys_rst = 1
    wire sys_rst_n_sync = rst_sync[3] & mmcm_locked;

    //============================================================
    // AXI4 例程顶层（MIG + AXI4 流量发生器 + 自动比对）
    //   例程默认地址范围：0x0000_0000 ~ 0x00FF_FFFF（16MB 字节地址）
    //============================================================
    wire        init_calib_complete;
    wire        tg_compare_error;
    wire        dbg_clk;
    wire [95:0] dbg_bus;

    example_top u_example (
        // DDR3 物理接口
        .ddr3_dq             (ddr3_dq),
        .ddr3_dqs_n          (ddr3_dqs_n),
        .ddr3_dqs_p          (ddr3_dqs_p),
        .ddr3_addr           (ddr3_addr),
        .ddr3_ba             (ddr3_ba),
        .ddr3_ras_n          (ddr3_ras_n),
        .ddr3_cas_n          (ddr3_cas_n),
        .ddr3_we_n           (ddr3_we_n),
        .ddr3_reset_n        (ddr3_reset_n),
        .ddr3_ck_p           (ddr3_ck_p),
        .ddr3_ck_n           (ddr3_ck_n),
        .ddr3_cke            (ddr3_cke),
        .ddr3_cs_n           (ddr3_cs_n),
        .ddr3_dm             (ddr3_dm),
        .ddr3_odt            (ddr3_odt),

        // 系统时钟与复位
        .sys_clk_i           (clk_200m),
        .sys_rst             (sys_rst_n_sync),

        // 状态
        .tg_compare_error    (tg_compare_error),
        .init_calib_complete (init_calib_complete),

        // 调试观测总线
        .dbg_clk             (dbg_clk),
        .dbg_bus             (dbg_bus)
    );

    //============================================================
    // LED 指示
    //============================================================
    assign led_busy = ~init_calib_complete;
    assign led_fail = tg_compare_error;
    assign led_pass = init_calib_complete & ~tg_compare_error;

    //============================================================
    // ILA：96bit 探针，采样时钟 ui_clk
    //   位定义见 rtl/example_design/example_top.v 文件末尾与 README.md
    //============================================================
    ila_0 u_ila (
        .clk     (dbg_clk),
        .probe0  (dbg_bus)
    );

endmodule
