`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name : ddr_axi_top
//
//     VIO ──┬─ en（使能）
//           ├─ src_sel（数据源）
//           └─ len_cfg（长度）
//                 ↓
//            ddr_axi_ctrl   ← 内含 2 个 dat_gen（写侧产生 / 读侧重算期望）
//                 ↓
//            MIG (s_axi_* AXI4 Slave 接口)
//
//   与 native 分支的唯一差异：控制器把流式数据翻译成 AXI4 五通道事务，
//   并自动按 256 拍拆分 burst。
//
//////////////////////////////////////////////////////////////////////////////////
module ddr_axi_top #(
    parameter int DATA_W = 128,
    parameter int ADDR_W = 32,
    parameter int LEN_W  = 16
)(
    //========== 系统 ==========
    input  logic                        sys_clk                    ,
    input  logic                        sys_rst_n                  ,

    //========== 状态指示 ==========
    output logic                        led_pass                   ,
    output logic                        led_fail                   ,
    output logic                        led_busy                   ,
    output logic                        led_calib                  ,

    //========== DDR3 物理接口 ==========
    inout  logic         [  15:0]       ddr3_dq                    ,
    inout  logic         [   1:0]       ddr3_dqs_p                 ,
    inout  logic         [   1:0]       ddr3_dqs_n                 ,
    output logic         [  13:0]       ddr3_addr                  ,
    output logic         [   2:0]       ddr3_ba                    ,
    output logic                        ddr3_ras_n                 ,
    output logic                        ddr3_cas_n                 ,
    output logic                        ddr3_we_n                  ,
    output logic                        ddr3_reset_n               ,
    output logic         [   0:0]       ddr3_ck_p                  ,
    output logic         [   0:0]       ddr3_ck_n                  ,
    output logic         [   0:0]       ddr3_cke                   ,
    output logic         [   0:0]       ddr3_cs_n                  ,
    output logic         [   1:0]       ddr3_dm                    ,
    output logic         [   0:0]       ddr3_odt                    
);

    //============================================================
    // 时钟与复位
    //============================================================
    logic                               clk_200m                 ;
    logic                               mmcm_locked              ;
    logic                               ui_clk                   ;
    logic                               ui_rst                   ;
    logic                               ui_rst_n                 ;
    logic                               init_calib_complete      ;

    clk_wiz_0 u_clk_wiz (
    .clk_out1                           (clk_200m                  ),
    .locked                             (mmcm_locked               ),
    .clk_in1                            (sys_clk                   ),
    .resetn                             (1'b1                      ) 
    );

    logic                [   3:0]       rst_sync                 ;
    logic                               sys_rst_sync_n           ;
    always_ff @(posedge clk_200m or negedge mmcm_locked) begin
        if (!mmcm_locked)
            rst_sync <= 4'h0;
        else
            rst_sync <= {rst_sync[2:0], 1'b1};
    end
    assign                              sys_rst_sync_n              = rst_sync[3]          ;

    assign                              ui_rst_n                    = ~ui_rst              ;

    //============================================================
    // VIO 控制
    //============================================================
    logic                               vio_en                   ;
    logic                               vio_src_sel              ;
    logic                [  15:0]       vio_len_cfg              ;

    logic                [  15:0]       err_cnt                  ;
    logic                [  15:0]       wr_cnt_dbg               ;
    logic                [  15:0]       rd_cnt_dbg               ;

    vio_0 u_vio (
    .clk                                (ui_clk                    ),
    .probe_in0                          (err_cnt                   ),
    .probe_in1                          (wr_cnt_dbg                ),
    .probe_in2                          (rd_cnt_dbg                ),
    .probe_out0                         (vio_en                    ),
    .probe_out1                         (vio_src_sel               ),
    .probe_out2                         (vio_len_cfg               ) 
    );

    //============================================================
    // AXI4 控制器
    //============================================================
    logic                [ADDR_W-1:0]   m_axi_awaddr             ;
    logic                [   7:0]       m_axi_awlen              ;
    logic                [   2:0]       m_axi_awsize             ;
    logic                [   1:0]       m_axi_awburst            ;
    logic                               m_axi_awvalid            ;
    logic                               m_axi_awready            ;

    logic                [DATA_W-1:0]   m_axi_wdata              ;
    logic                [DATA_W/8-1:0] m_axi_wstrb              ;
    logic                               m_axi_wlast              ;
    logic                               m_axi_wvalid             ;
    logic                               m_axi_wready             ;

    logic                [   1:0]       m_axi_bresp              ;
    logic                               m_axi_bvalid             ;
    logic                               m_axi_bready             ;

    logic                [ADDR_W-1:0]   m_axi_araddr             ;
    logic                [   7:0]       m_axi_arlen              ;
    logic                [   2:0]       m_axi_arsize             ;
    logic                [   1:0]       m_axi_arburst            ;
    logic                               m_axi_arvalid            ;
    logic                               m_axi_arready            ;

    logic                [DATA_W-1:0]   m_axi_rdata              ;
    logic                [   1:0]       m_axi_rresp              ;
    logic                               m_axi_rlast              ;
    logic                               m_axi_rvalid             ;
    logic                               m_axi_rready             ;

    logic                               busy                     ;
    logic                               pass                     ;
    logic                               fail                     ;

    ddr_axi_ctrl #(
    .DATA_W                             (DATA_W                    ),
    .ADDR_W                             (ADDR_W                    ),
    .LEN_W                              (LEN_W                     ) 
    ) u_ctrl (
    .clk                                (ui_clk                    ),
    .rst_n                              (ui_rst_n                  ),
    .en                                 (vio_en                    ),
    .src_sel                            (vio_src_sel               ),
    .len_cfg                            (vio_len_cfg               ),

    .m_axi_awaddr                       (m_axi_awaddr              ),
    .m_axi_awlen                        (m_axi_awlen               ),
    .m_axi_awsize                       (m_axi_awsize              ),
    .m_axi_awburst                      (m_axi_awburst             ),
    .m_axi_awvalid                      (m_axi_awvalid             ),
    .m_axi_awready                      (m_axi_awready             ),

    .m_axi_wdata                        (m_axi_wdata               ),
    .m_axi_wstrb                        (m_axi_wstrb               ),
    .m_axi_wlast                        (m_axi_wlast               ),
    .m_axi_wvalid                       (m_axi_wvalid              ),
    .m_axi_wready                       (m_axi_wready              ),

    .m_axi_bresp                        (m_axi_bresp               ),
    .m_axi_bvalid                       (m_axi_bvalid              ),
    .m_axi_bready                       (m_axi_bready              ),

    .m_axi_araddr                       (m_axi_araddr              ),
    .m_axi_arlen                        (m_axi_arlen               ),
    .m_axi_arsize                       (m_axi_arsize              ),
    .m_axi_arburst                      (m_axi_arburst             ),
    .m_axi_arvalid                      (m_axi_arvalid             ),
    .m_axi_arready                      (m_axi_arready             ),

    .m_axi_rdata                        (m_axi_rdata               ),
    .m_axi_rresp                        (m_axi_rresp               ),
    .m_axi_rlast                        (m_axi_rlast               ),
    .m_axi_rvalid                       (m_axi_rvalid              ),
    .m_axi_rready                       (m_axi_rready              ),

    .busy                               (busy                      ),
    .pass                               (pass                      ),
    .fail                               (fail                      ),
    .err_cnt                            (err_cnt                   ),
    .wr_cnt_dbg                         (wr_cnt_dbg                ),
    .rd_cnt_dbg                         (rd_cnt_dbg                ),
        // 调试观测
    .wr_data_dbg                        (wr_data_dbg               ),
    .rd_data_dbg                        (rd_data_dbg               ),
    .exp_data_dbg                       (exp_data_dbg              ),
    .wr_done_dbg                        (wr_done_dbg               ),
    .rd_done_dbg                        (rd_done_dbg               ),
    .len_latched_dbg                    (len_latched_dbg           ),
    .wr_active_dbg                      (wr_active_dbg             ),
    .rd_active_dbg                      (rd_active_dbg             ) 
    );

    //============================================================
    // MIG（AXI 版）
    //============================================================
    logic                [   3:0]       s_axi_awid               ;
    logic                [   3:0]       s_axi_bid                ;
    logic                [   3:0]       s_axi_arid               ;
    logic                [   3:0]       s_axi_rid                ;

    mig_7series_0 u_mig (
    .ddr3_dq                            (ddr3_dq                   ),
    .ddr3_dqs_p                         (ddr3_dqs_p                ),
    .ddr3_dqs_n                         (ddr3_dqs_n                ),
    .ddr3_addr                          (ddr3_addr                 ),
    .ddr3_ba                            (ddr3_ba                   ),
    .ddr3_ras_n                         (ddr3_ras_n                ),
    .ddr3_cas_n                         (ddr3_cas_n                ),
    .ddr3_we_n                          (ddr3_we_n                 ),
    .ddr3_reset_n                       (ddr3_reset_n              ),
    .ddr3_ck_p                          (ddr3_ck_p                 ),
    .ddr3_ck_n                          (ddr3_ck_n                 ),
    .ddr3_cke                           (ddr3_cke                  ),
    .ddr3_cs_n                          (ddr3_cs_n                 ),
    .ddr3_dm                            (ddr3_dm                   ),
    .ddr3_odt                           (ddr3_odt                  ),

        // AXI4 写地址
    .s_axi_awid                         (s_axi_awid                ),
    .s_axi_awaddr                       (m_axi_awaddr              ),
    .s_axi_awlen                        (m_axi_awlen               ),
    .s_axi_awsize                       (m_axi_awsize              ),
    .s_axi_awburst                      (m_axi_awburst             ),
    .s_axi_awlock                       (1'b0                      ),
    .s_axi_awcache                      (4'b0000                   ),
    .s_axi_awprot                       (3'b000                    ),
    .s_axi_awqos                        (4'b0000                   ),
    .s_axi_awvalid                      (m_axi_awvalid             ),
    .s_axi_awready                      (m_axi_awready             ),

        // AXI4 写数据
    .s_axi_wdata                        (m_axi_wdata               ),
    .s_axi_wstrb                        (m_axi_wstrb               ),
    .s_axi_wlast                        (m_axi_wlast               ),
    .s_axi_wvalid                       (m_axi_wvalid              ),
    .s_axi_wready                       (m_axi_wready              ),

        // AXI4 写响应
    .s_axi_bid                          (s_axi_bid                 ),
    .s_axi_bresp                        (m_axi_bresp               ),
    .s_axi_bvalid                       (m_axi_bvalid              ),
    .s_axi_bready                       (m_axi_bready              ),

        // AXI4 读地址
    .s_axi_arid                         (s_axi_arid                ),
    .s_axi_araddr                       (m_axi_araddr              ),
    .s_axi_arlen                        (m_axi_arlen               ),
    .s_axi_arsize                       (m_axi_arsize              ),
    .s_axi_arburst                      (m_axi_arburst             ),
    .s_axi_arlock                       (1'b0                      ),
    .s_axi_arcache                      (4'b0000                   ),
    .s_axi_arprot                       (3'b000                    ),
    .s_axi_arqos                        (4'b0000                   ),
    .s_axi_arvalid                      (m_axi_arvalid             ),
    .s_axi_arready                      (m_axi_arready             ),

        // AXI4 读数据
    .s_axi_rid                          (s_axi_rid                 ),
    .s_axi_rdata                        (m_axi_rdata               ),
    .s_axi_rresp                        (m_axi_rresp               ),
    .s_axi_rlast                        (m_axi_rlast               ),
    .s_axi_rvalid                       (m_axi_rvalid              ),
    .s_axi_rready                       (m_axi_rready              ),

    .sys_clk_i                          (clk_200m                  ),
    .ui_clk                             (ui_clk                    ),
    .ui_clk_sync_rst                    (ui_rst                    ),
    .init_calib_complete                (init_calib_complete       ),
    .device_temp                        (                          ),
    .sys_rst                            (sys_rst_sync_n            ),
    .mmcm_locked                        (                          ),

        // AXI 复位：低有效，必须连接（否则 opt_design 因 LUT 输入悬空报错）
    .aresetn                            (ui_rst_n                  ),

        // MIG 的省电/刷新/ZQ 请求：本设计不使用，必须显式接 0。
        // 漏连会导致 MIG 内部 refresh_generation 等逻辑输入悬空，
        // opt_design 报 [Opt 31-67] LUT missing connection。
    .app_sr_req                         (1'b0                      ),
    .app_ref_req                        (1'b0                      ),
    .app_zq_req                         (1'b0                      ),
    .app_sr_active                      (                          ),
    .app_ref_ack                        (                          ),
    .app_zq_ack                         (                          ) 
    );

    assign                              s_axi_awid                  = 4'h0                 ;
    assign                              s_axi_arid                  = 4'h0                 ;

    //============================================================
    // LED
    //============================================================
    assign                              led_pass                    = pass                 ;
    assign                              led_fail                    = fail                 ;
    assign                              led_busy                    = busy                 ;
    assign                              led_calib                   = init_calib_complete  ;

    //============================================================
    // 调试观测信号（供两个独立 ILA 分别抓取）
    //============================================================
    logic                [DATA_W-1:0]   wr_data_dbg              ;
    logic                [DATA_W-1:0]   rd_data_dbg              ;
    logic                [DATA_W-1:0]   exp_data_dbg             ;
    logic                               wr_done_dbg              ;
    logic                               rd_done_dbg              ;
    logic                [LEN_W-1:0]    len_latched_dbg          ;
    logic                               wr_active_dbg            ;
    logic                               rd_active_dbg            ;

    //============================================================
    // ILA_wr：只抓「写通道」（AW / W / B）
    //   触发：进入写阶段（wr_active 上升沿）
    //============================================================
    logic                               wr_act_d                 ;
    always_ff @(posedge ui_clk or negedge ui_rst_n) begin
        if (!ui_rst_n) wr_act_d <= 1'b0;
        else           wr_act_d <= wr_active_dbg;
    end
    logic                               wr_trig                  ;
    assign                              wr_trig                     = wr_active_dbg & ~wr_act_d;

    ila_wr u_ila_wr (
    .clk                                (ui_clk                    ),
    .probe0                             (wr_trig                   ), // 0      触发
    .probe1                             (vio_src_sel               ), // 1
    .probe2                             (len_latched_dbg           ), // 2..17  长度
    .probe3                             (m_axi_awvalid             ), // 18     写地址有效
    .probe4                             (m_axi_awready             ), // 19
    .probe5                             (m_axi_awaddr              ), // 20..51 写地址
    .probe6                             (m_axi_wvalid              ), // 52     写数据有效
    .probe7                             (m_axi_wready              ), // 53
    .probe8                             (m_axi_wlast               ), // 54     突发末拍
    .probe9                             (wr_data_dbg               ), // 55..182 写数据
    .probe10                            (wr_cnt_dbg                ), // 183..198 写计数
    .probe11                            (wr_done_dbg               ) // 199    写完成
    );

    //============================================================
    // ILA_rd：只抓「读通道」（AR / R）
    //   触发：进入读阶段（rd_active 上升沿）
    //============================================================
    logic                               rd_act_d                 ;
    always_ff @(posedge ui_clk or negedge ui_rst_n) begin
        if (!ui_rst_n) rd_act_d <= 1'b0;
        else           rd_act_d <= rd_active_dbg;
    end
    logic                               rd_trig                  ;
    assign                              rd_trig                     = rd_active_dbg & ~rd_act_d;

    ila_rd u_ila_rd (
    .clk                                (ui_clk                    ),
    .probe0                             (rd_trig                   ),
    .probe1                             (vio_src_sel               ),
    .probe2                             (len_latched_dbg           ),
    .probe3                             (m_axi_arvalid             ),
    .probe4                             (m_axi_arready             ),
    .probe5                             (m_axi_araddr              ),
    .probe6                             (m_axi_rvalid              ),
    .probe7                             (m_axi_rlast               ),
    .probe8                             (rd_data_dbg               ),
    .probe9                             (rd_cnt_dbg                ),
    .probe10                            (err_cnt                   ),
    .probe11                            (rd_done_dbg               ) 
    );

endmodule
