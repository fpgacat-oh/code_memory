`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: tb_ddr3
// Description: DDR3L 递增数读写测试仿真顶层
//              例化 ddr3_top，并使用 MIG 自带的 Micron DDR3 仿真模型。
//
// 仿真方法（Vivado 2020.2 XSim）：
//   1. 在 Vivado 中打开 ddr.xpr
//   2. Flow Navigator -> Run Simulation
//   3. 或将本文件与 MIG 模型加入仿真源文件集
//////////////////////////////////////////////////////////////////////////////////
`default_nettype none

module tb_ddr3;

    //---------------- 信号 ----------------
    reg         sys_clk = 0;       // 50MHz
    reg         sys_rst_n = 0;

    wire        led_pass;
    wire        led_fail;
    wire        led_busy;

    // DDR3 物理接口
    wire [15:0] ddr3_dq;
    wire [1:0]  ddr3_dqs_p;
    wire [1:0]  ddr3_dqs_n;
    wire [13:0] ddr3_addr;
    wire [2:0]  ddr3_ba;
    wire        ddr3_ras_n;
    wire        ddr3_cas_n;
    wire        ddr3_we_n;
    wire        ddr3_reset_n;
    wire [0:0]  ddr3_ck_p;
    wire [0:0]  ddr3_ck_n;
    wire [0:0]  ddr3_cke;
    wire [0:0]  ddr3_cs_n;
    wire [1:0]  ddr3_dm;
    wire [0:0]  ddr3_odt;

    //---------------- 时钟产生：50MHz (20ns) ----------------
    always #10 sys_clk = ~sys_clk;

    initial begin
        sys_rst_n = 0;
        #200;
        sys_rst_n = 1;
    end

    //---------------- 例化被测顶层 ----------------
    ddr3_top u_top (
        .sys_clk      (sys_clk),
        .sys_rst_n    (sys_rst_n),
        .led_pass     (led_pass),
        .led_fail     (led_fail),
        .led_busy     (led_busy),
        .ddr3_dq      (ddr3_dq),
        .ddr3_dqs_p   (ddr3_dqs_p),
        .ddr3_dqs_n   (ddr3_dqs_n),
        .ddr3_addr    (ddr3_addr),
        .ddr3_ba      (ddr3_ba),
        .ddr3_ras_n   (ddr3_ras_n),
        .ddr3_cas_n   (ddr3_cas_n),
        .ddr3_we_n    (ddr3_we_n),
        .ddr3_reset_n (ddr3_reset_n),
        .ddr3_ck_p    (ddr3_ck_p),
        .ddr3_ck_n    (ddr3_ck_n),
        .ddr3_cke     (ddr3_cke),
        .ddr3_cs_n    (ddr3_cs_n),
        .ddr3_dm      (ddr3_dm),
        .ddr3_odt     (ddr3_odt)
    );

    //---------------- DDR3 仿真模型 (2Gb x16) ----------------
    ddr3_model u_ddr3 (
        .rst_n   (ddr3_reset_n),
        .ck      (ddr3_ck_p[0]),
        .ck_n    (ddr3_ck_n[0]),
        .cke     (ddr3_cke[0]),
        .cs_n    (ddr3_cs_n[0]),
        .ras_n   (ddr3_ras_n),
        .cas_n   (ddr3_cas_n),
        .we_n    (ddr3_we_n),
        .dm_tdqs (ddr3_dm),
        .ba      (ddr3_ba),
        .addr    (ddr3_addr),
        .dq      (ddr3_dq),
        .dqs     (ddr3_dqs_p),
        .dqs_n   (ddr3_dqs_n),
        .tdqs_n  (),
        .odt     (ddr3_odt[0])
    );

    // 模型几何参数覆盖：2Gb x16
    defparam u_ddr3.DM_BITS   = 2;
    defparam u_ddr3.ADDR_BITS = 16;
    defparam u_ddr3.ROW_BITS  = 14;
    defparam u_ddr3.COL_BITS  = 10;
    defparam u_ddr3.DQ_BITS   = 16;
    defparam u_ddr3.DQS_BITS  = 2;
    defparam u_ddr3.BA_BITS   = 3;
    defparam u_ddr3.MEM_BITS  = 15;

    //---------------- 仿真监控 ----------------
    initial begin
        #1000;
        $display("============================================================");
        $display(" DDR3L increment write/read simulation");
        $display("============================================================");
    end

    // 结果监测：pass/fail
    always @(posedge led_pass) begin
        $display("[%t] PASS: DDR3 readback data matches incrementing pattern", $time);
    end
    always @(posedge led_fail) begin
        $display("[%t] FAIL: DDR3 readback data mismatch!", $time);
    end

    // 仿真时长：MIG 校准 + 读写测试，留足时间
    initial begin
        #2_000_000;
        $display("[%t] Simulation finished.", $time);
        $finish;
    end

endmodule

`default_nettype wire
