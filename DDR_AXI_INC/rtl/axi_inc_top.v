`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: axi_inc_top
// Description: DDR3L AXI4 递增数读写测试（自写 AXI4 主设备）
//
//   - 50 MHz -> clk_wiz -> 200 MHz -> MIG -> ui_clk 100 MHz
//   - 自写 axi_inc_master：写 8 KB 递增数，读回逐拍比对
//   - LED: busy = 校准中；pass = 完成一轮且无错误；fail = 有错误（锁存）
//   - ILA: 96 bit 探针，采样 ui_clk
//////////////////////////////////////////////////////////////////////////////////
module axi_inc_top (
    input  wire        sys_clk,        // 50 MHz (H4)
    input  wire        sys_rst_n,      // 按键复位（当前未接入复位链）

    output wire        led_pass,
    output wire        led_fail,
    output wire        led_busy,

    // DDR3L 物理接口（管脚由 MIG 自动 XDC 约束）
    inout  wire [15:0] ddr3_dq,
    inout  wire [1:0]  ddr3_dqs_p,
    inout  wire [1:0]  ddr3_dqs_n,
    output wire [13:0] ddr3_addr,
    output wire [2:0]  ddr3_ba,
    output wire        ddr3_ras_n,
    output wire        ddr3_cas_n,
    output wire        ddr3_we_n,
    output wire        ddr3_reset_n,
    output wire [0:0]  ddr3_ck_p,
    output wire [0:0]  ddr3_ck_n,
    output wire [0:0]  ddr3_cke,
    output wire [0:0]  ddr3_cs_n,
    output wire [1:0]  ddr3_dm,
    output wire [0:0]  ddr3_odt
);

    //------------------------------------------------------------
    // 时钟与复位
    //------------------------------------------------------------
    wire mmcm_locked;
    wire clk_200m;

    clk_wiz_0 u_clk_wiz (
        .clk_in1  (sys_clk),
        .clk_out1 (clk_200m),
        .resetn   (1'b1),
        .locked   (mmcm_locked)
    );

    reg [3:0] rst_sync;
    always @(posedge clk_200m or negedge mmcm_locked) begin
        if (!mmcm_locked)
            rst_sync <= 4'b0000;
        else
            rst_sync <= {rst_sync[2:0], 1'b1};
    end
    wire sys_rst_n_sync = rst_sync[3] & mmcm_locked;

    //------------------------------------------------------------
    // MIG 与用户时钟
    //------------------------------------------------------------
    wire        ui_clk;
    wire        ui_clk_sync_rst;
    wire        init_calib_complete;
    wire        mig_mmcm_locked;
    wire        aresetn = ~ui_clk_sync_rst;

    // AXI4 互连
    wire [3:0]   s_axi_awid;
    wire [31:0]  s_axi_awaddr;
    wire [7:0]   s_axi_awlen;
    wire [2:0]   s_axi_awsize;
    wire [1:0]   s_axi_awburst;
    wire [0:0]   s_axi_awlock;
    wire [3:0]   s_axi_awcache;
    wire [2:0]   s_axi_awprot;
    wire [3:0]   s_axi_awqos;
    wire         s_axi_awvalid;
    wire         s_axi_awready;

    wire [127:0] s_axi_wdata;
    wire [15:0]  s_axi_wstrb;
    wire         s_axi_wlast;
    wire         s_axi_wvalid;
    wire         s_axi_wready;

    wire [3:0]   s_axi_bid;
    wire [1:0]   s_axi_bresp;
    wire         s_axi_bvalid;
    wire         s_axi_bready;

    wire [3:0]   s_axi_arid;
    wire [31:0]  s_axi_araddr;
    wire [7:0]   s_axi_arlen;
    wire [2:0]   s_axi_arsize;
    wire [1:0]   s_axi_arburst;
    wire [0:0]   s_axi_arlock;
    wire [3:0]   s_axi_arcache;
    wire [2:0]   s_axi_arprot;
    wire [3:0]   s_axi_arqos;
    wire         s_axi_arvalid;
    wire         s_axi_arready;

    wire [3:0]   s_axi_rid;
    wire [127:0] s_axi_rdata;
    wire [1:0]   s_axi_rresp;
    wire         s_axi_rlast;
    wire         s_axi_rvalid;
    wire         s_axi_rready;

    mig_7series_0 u_mig (
        .ddr3_addr           (ddr3_addr),
        .ddr3_ba             (ddr3_ba),
        .ddr3_cas_n          (ddr3_cas_n),
        .ddr3_ck_n           (ddr3_ck_n),
        .ddr3_ck_p           (ddr3_ck_p),
        .ddr3_cke            (ddr3_cke),
        .ddr3_ras_n          (ddr3_ras_n),
        .ddr3_we_n           (ddr3_we_n),
        .ddr3_dq             (ddr3_dq),
        .ddr3_dqs_n          (ddr3_dqs_n),
        .ddr3_dqs_p          (ddr3_dqs_p),
        .ddr3_reset_n        (ddr3_reset_n),
        .ddr3_cs_n           (ddr3_cs_n),
        .ddr3_dm             (ddr3_dm),
        .ddr3_odt            (ddr3_odt),

        .sys_clk_i           (clk_200m),
        .sys_rst             (sys_rst_n_sync),

        .ui_clk              (ui_clk),
        .ui_clk_sync_rst     (ui_clk_sync_rst),
        .mmcm_locked         (mig_mmcm_locked),
        .aresetn             (aresetn),

        .app_sr_req          (1'b0),
        .app_ref_req         (1'b0),
        .app_zq_req          (1'b0),
        .app_sr_active       (),
        .app_ref_ack         (),
        .app_zq_ack          (),

        .s_axi_awid          (s_axi_awid),
        .s_axi_awaddr        (s_axi_awaddr),
        .s_axi_awlen         (s_axi_awlen),
        .s_axi_awsize        (s_axi_awsize),
        .s_axi_awburst       (s_axi_awburst),
        .s_axi_awlock        (s_axi_awlock),
        .s_axi_awcache       (s_axi_awcache),
        .s_axi_awprot        (s_axi_awprot),
        .s_axi_awqos         (s_axi_awqos),
        .s_axi_awvalid       (s_axi_awvalid),
        .s_axi_awready       (s_axi_awready),

        .s_axi_wdata         (s_axi_wdata),
        .s_axi_wstrb         (s_axi_wstrb),
        .s_axi_wlast         (s_axi_wlast),
        .s_axi_wvalid        (s_axi_wvalid),
        .s_axi_wready        (s_axi_wready),

        .s_axi_bid           (s_axi_bid),
        .s_axi_bresp         (s_axi_bresp),
        .s_axi_bvalid        (s_axi_bvalid),
        .s_axi_bready        (s_axi_bready),

        .s_axi_arid          (s_axi_arid),
        .s_axi_araddr        (s_axi_araddr),
        .s_axi_arlen         (s_axi_arlen),
        .s_axi_arsize        (s_axi_arsize),
        .s_axi_arburst       (s_axi_arburst),
        .s_axi_arlock        (s_axi_arlock),
        .s_axi_arcache       (s_axi_arcache),
        .s_axi_arprot        (s_axi_arprot),
        .s_axi_arqos         (s_axi_arqos),
        .s_axi_arvalid       (s_axi_arvalid),
        .s_axi_arready       (s_axi_arready),

        .s_axi_rid           (s_axi_rid),
        .s_axi_rdata         (s_axi_rdata),
        .s_axi_rresp         (s_axi_rresp),
        .s_axi_rlast         (s_axi_rlast),
        .s_axi_rvalid        (s_axi_rvalid),
        .s_axi_rready        (s_axi_rready),

        .init_calib_complete (init_calib_complete),
        .device_temp         ()
    );

    //------------------------------------------------------------
    // 递增数 AXI4 主设备
    //------------------------------------------------------------
    wire        done_seen;
    wire        err_flag;
    wire [31:0] err_cnt;
    wire [4:0]  burst_idx_dbg;
    wire [3:0]  beat_idx_dbg;
    wire [3:0]  state_dbg;

    axi_inc_master #(
        .BURST_LEN  (16),
        .N_BURST    (32),
        .GAP_CYCLES (64)
    ) u_master (
        .clk                 (ui_clk),
        .rst_n               (aresetn),
        .init_calib_complete (init_calib_complete),

        .m_axi_awid          (s_axi_awid),
        .m_axi_awaddr        (s_axi_awaddr),
        .m_axi_awlen         (s_axi_awlen),
        .m_axi_awsize        (s_axi_awsize),
        .m_axi_awburst       (s_axi_awburst),
        .m_axi_awlock        (s_axi_awlock),
        .m_axi_awcache       (s_axi_awcache),
        .m_axi_awprot        (s_axi_awprot),
        .m_axi_awqos         (s_axi_awqos),
        .m_axi_awvalid       (s_axi_awvalid),
        .m_axi_awready       (s_axi_awready),

        .m_axi_wdata         (s_axi_wdata),
        .m_axi_wstrb         (s_axi_wstrb),
        .m_axi_wlast         (s_axi_wlast),
        .m_axi_wvalid        (s_axi_wvalid),
        .m_axi_wready        (s_axi_wready),

        .m_axi_bid           (s_axi_bid),
        .m_axi_bresp         (s_axi_bresp),
        .m_axi_bvalid        (s_axi_bvalid),
        .m_axi_bready        (s_axi_bready),

        .m_axi_arid          (s_axi_arid),
        .m_axi_araddr        (s_axi_araddr),
        .m_axi_arlen         (s_axi_arlen),
        .m_axi_arsize        (s_axi_arsize),
        .m_axi_arburst       (s_axi_arburst),
        .m_axi_arlock        (s_axi_arlock),
        .m_axi_arcache       (s_axi_arcache),
        .m_axi_arprot        (s_axi_arprot),
        .m_axi_arqos         (s_axi_arqos),
        .m_axi_arvalid       (s_axi_arvalid),
        .m_axi_arready       (s_axi_arready),

        .m_axi_rid           (s_axi_rid),
        .m_axi_rdata         (s_axi_rdata),
        .m_axi_rresp         (s_axi_rresp),
        .m_axi_rlast         (s_axi_rlast),
        .m_axi_rvalid        (s_axi_rvalid),
        .m_axi_rready        (s_axi_rready),

        .done_seen           (done_seen),
        .err_flag            (err_flag),
        .err_cnt             (err_cnt),
        .burst_idx_dbg       (burst_idx_dbg),
        .beat_idx_dbg        (beat_idx_dbg),
        .state_dbg           (state_dbg)
    );

    //------------------------------------------------------------
    // LED
    //------------------------------------------------------------
    assign led_busy = ~init_calib_complete;
    assign led_fail = err_flag;
    assign led_pass = done_seen & ~err_flag;

    //------------------------------------------------------------
    // ILA：96 bit 探针
    //   位定义见 README.md
    //------------------------------------------------------------
    wire aw_hs = s_axi_awvalid & s_axi_awready;
    wire w_hs  = s_axi_wvalid  & s_axi_wready;
    wire b_hs  = s_axi_bvalid  & s_axi_bready;
    wire ar_hs = s_axi_arvalid & s_axi_arready;
    wire r_hs  = s_axi_rvalid  & s_axi_rready;

    wire [95:0] dbg_bus = {
        s_axi_araddr[15:0],   // [95:80]
        s_axi_rdata[15:0],    // [79:64]
        s_axi_wdata[15:0],    // [63:48]
        s_axi_awaddr[15:0],   // [47:32]
        burst_idx_dbg,        // [31:27]
        err_flag,             // [26]
        done_seen,            // [25]
        init_calib_complete,  // [24]
        aresetn,              // [23]
        s_axi_rlast,          // [22]
        s_axi_wlast,          // [21]
        b_hs,                 // [20]
        r_hs,                 // [19]
        ar_hs,                // [18]
        aw_hs,                // [17]
        w_hs,                 // [16]
        s_axi_rvalid,         // [15]
        s_axi_bvalid,         // [14]
        s_axi_wvalid,         // [13]
        s_axi_awvalid,        // [12]
        s_axi_arvalid,        // [11]
        state_dbg,            // [10:7]
        beat_idx_dbg,         // [6:3]
        3'b000                // [2:0]
    };

    ila_0 u_ila (
        .clk    (ui_clk),
        .probe0 (dbg_bus)
    );

endmodule
