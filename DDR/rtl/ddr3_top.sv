`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: ddr3_top
// Description: DDR3L 递增数读写测试顶层（纯 RTL 用户逻辑 + MIG IP）
//
//   功能：
//     1. 上电复位后，MIG 初始化完成 (init_calib_complete=1)
//     2. 写通道把递增数顺序写入 DDR3
//     3. 写完后读通道把数据读回
//     4. 校验模块比对读回数据与递增数，用 LED 指示结果
//
//////////////////////////////////////////////////////////////////////////////////
module ddr3_top #(
    parameter                           ADDR_W                      = 28                   , // app_addr 位宽（由 MIG 配置决定）
    parameter                           DATA_W                      = 128                  , // app 数据位宽（x16, 4:1 → 128bit）
    parameter                           BURST                       = 16                   , // 测试事务数（每事务 BL8 × 128bit）
    parameter                           START_ADDR                  = 28'd0 // 测试起始地址
)(
    //========== 系统 ==========
    input  logic                        sys_clk                    , // 50MHz 系统时钟 (H4)
    input  logic                        sys_rst_n                  , // 复位按键 (低有效)
    //========== 状态指示 ==========
    output logic                        led_pass                   , // 校验通过灯
    output logic                        led_fail                   , // 校验失败灯
    output logic                        led_busy                   , // 测试进行中灯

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
    //   50MHz -> clk_wiz -> 200MHz sys_clk / 200MHz ref_clk
    //   MIG ui_clk 作为用户逻辑时钟
    //============================================================
    logic                               mmcm_locked              ;
    logic                               clk_200m                 ;
    logic                               ui_clk                   ;
    logic                               ui_rst_n                 ;
    logic                               init_calib_complete      ;

    // 复位：诊断版——仅依赖 MMCM 锁定，不依赖外部按键电平
    //   （正式版可恢复为按键与锁定信号相与）
    logic                               sys_rst_n_sync           ;
    logic                [   3:0]       rst_sync                 ;
    always @(posedge clk_200m or negedge mmcm_locked) begin
        if (!mmcm_locked)
            rst_sync <= 4'b0000;
        else
            rst_sync <= {rst_sync[2:0], 1'b1};
    end
    assign                              sys_rst_n_sync              = rst_sync[3] & mmcm_locked;

    //------------------------------------------------------------
    // 时钟 IP: 50MHz -> 200MHz (给 MIG 系统时钟与参考时钟)
    //------------------------------------------------------------
    clk_wiz_0 u_clk_wiz (
    .clk_in1                            (sys_clk                   ),
    .clk_out1                           (clk_200m                  ),
    .resetn                             (1'b1                      ),
    .locked                             (mmcm_locked               ) 
    );

    //------------------------------------------------------------
    // MIG 7-series DDR3 控制器
    //------------------------------------------------------------
    // app 接口信号
    logic                [ADDR_W-1:0]   app_addr                 ;
    logic                [   2:0]       app_cmd                  ;
    logic                               app_en                   ;
    logic                               app_rdy                  ;
    logic                [DATA_W-1:0]   app_wdf_data             ;
    logic                               app_wdf_wren             ;
    logic                               app_wdf_end              ;
    logic                               app_wdf_rdy              ;
    logic                [DATA_W-1:0]   app_rd_data              ;
    logic                               app_rd_data_valid        ;
    logic                               app_rd_data_end          ;
    // 读写通道仲裁后的信号（送往 MIG）
    logic                               wr_app_en                ;
    logic                [   2:0]       wr_app_cmd               ;
    logic                [ADDR_W-1:0]   wr_app_addr              ;
    logic                               wr_app_rdy               ;
    logic                               rd_app_en                ;
    logic                [   2:0]       rd_app_cmd               ;
    logic                [ADDR_W-1:0]   rd_app_addr              ;
    logic                               rd_app_rdy               ;
    logic                [DATA_W-1:0]   wr_app_wdf_data          ;
    logic                               wr_app_wdf_wren          ;
    logic                               wr_app_wdf_end           ;
    logic                               wr_app_wdf_rdy           ;

    mig_7series_0 u_mig (
        // 存储器接口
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

        // app 接口
    .app_addr                           (app_addr                  ),
    .app_cmd                            (app_cmd                   ),
    .app_en                             (app_en                    ),
    .app_wdf_data                       (app_wdf_data              ),
    .app_wdf_end                        (app_wdf_end               ),
    .app_wdf_mask                       (16'h0000                  ),
    .app_wdf_wren                       (app_wdf_wren              ),
    .app_rd_data                        (app_rd_data               ),
    .app_rd_data_end                    (app_rd_data_end           ),
    .app_rd_data_valid                  (app_rd_data_valid         ),
    .app_rdy                            (app_rdy                   ),
    .app_wdf_rdy                        (app_wdf_rdy               ),
    .app_sr_req                         (1'b0                      ),
    .app_ref_req                        (1'b0                      ),
    .app_zq_req                         (1'b0                      ),
    .app_sr_active                      (                          ),
    .app_ref_ack                        (                          ),
    .app_zq_ack                         (                          ),

        // 时钟/复位（参考时钟使用系统时钟，无独立 clk_ref_i 端口）
    .sys_clk_i                          (clk_200m                  ),
    .ui_clk                             (ui_clk                    ),
    .ui_clk_sync_rst                    (ui_rst_n                  ),
    .init_calib_complete                (init_calib_complete       ),
    .device_temp                        (                          ),
    .sys_rst                            (sys_rst_n_sync            ) 
    );

    // 注意: ui_clk_sync_rst 为高有效复位，取反作为低有效
    logic                               user_rst_n                = ~ui_rst_n;





    //============================================================
    // 递增数产生模块（写通道数据源）
    //============================================================
    logic                [DATA_W-1:0]   inc_data                 ;
    logic                               inc_en                   ;
    logic                               inc_load                 ;

    inc_gen #(
    .DATA_W                             (DATA_W                    ),
    .START_V                            (128'h0000_0000_0000_0000_0000_0000_0000_0000) 
    ) u_inc_gen (
    .clk                                (ui_clk                    ),
    .rst_n                              (user_rst_n                ),
    .en                                 (inc_en                    ),
    .load                               (inc_load                  ),
    .data                               (inc_data                  ) 
    );

    //============================================================
    // 写通道
    //============================================================
    logic                               wr_start                 ;
    logic                               wr_done                  ;
    logic                               wr_busy                  ;
    wr_channel #(
    .ADDR_W                             (ADDR_W                    ),
    .DATA_W                             (DATA_W                    ),
    .BURST                              (BURST                     ),
    .START_A                            (START_ADDR                ),
    .INC_A                              (8                         ) 
    ) u_wr_channel (
    .clk                                (ui_clk                    ),
    .rst_n                              (user_rst_n                ),
    .start                              (wr_start                  ),
    .wr_done                            (wr_done                   ),
    .wr_busy                            (wr_busy                   ),
    .inc_en                             (inc_en                    ),
    .inc_load                           (inc_load                  ),
    .inc_data                           (inc_data                  ),
    .app_en                             (wr_app_en                 ),
    .app_cmd                            (wr_app_cmd                ),
    .app_addr                           (wr_app_addr               ),
    .app_rdy                            (wr_app_rdy                ),
    .app_wdf_data                       (wr_app_wdf_data           ),
    .app_wdf_wren                       (wr_app_wdf_wren           ),
    .app_wdf_end                        (wr_app_wdf_end            ),
    .app_wdf_rdy                        (wr_app_wdf_rdy            ) 
    );

    //============================================================
    // 读通道
    //============================================================
    logic                               rd_start                 ;
    logic                               rd_done                  ;
    logic                               rd_busy                  ;
    logic                [DATA_W-1:0]   rd_data                  ;
    logic                               rd_data_valid            ;

    rd_channel #(
    .ADDR_W                             (ADDR_W                    ),
    .DATA_W                             (DATA_W                    ),
    .BURST                              (BURST                     ),
    .START_A                            (START_ADDR                ),
    .INC_A                              (8                         ) 
    ) u_rd_channel (
    .clk                                (ui_clk                    ),
    .rst_n                              (user_rst_n                ),
    .start                              (rd_start                  ),
    .rd_done                            (rd_done                   ),
    .rd_busy                            (rd_busy                   ),
    .rd_data                            (rd_data                   ),
    .rd_data_valid                      (rd_data_valid             ),
    .app_en                             (rd_app_en                 ),
    .app_cmd                            (rd_app_cmd                ),
    .app_addr                           (rd_app_addr               ),
    .app_rdy                            (rd_app_rdy                ),
    .app_rd_data                        (app_rd_data               ),
    .app_rd_data_valid                  (app_rd_data_valid         ) 
    );

    //============================================================
    // 校验模块
    //============================================================
    logic                               check_pass               ;
    logic                               error_flag               ;
    logic                [  15:0]       err_cnt                  ;
    logic                [  15:0]       rd_cnt                   ;

    data_check #(
    .DATA_W                             (DATA_W                    ),
    .BURST                              (BURST                     ),
    .START_V                            (128'h0000_0000_0000_0000_0000_0000_0000_0000) 
    ) u_data_check (
    .clk                                (ui_clk                    ),
    .rst_n                              (user_rst_n                ),
    .start                              (wr_start                  ),
    .rd_data                            (rd_data                   ),
    .rd_data_valid                      (rd_data_valid             ),
    .check_pass                         (check_pass                ),
    .error_flag                         (error_flag                ),
    .err_cnt                            (err_cnt                   ),
    .rd_cnt                             (rd_cnt                    ) 
    );

    //============================================================
    // 读写通道仲裁
    //   写优先：wr_busy 时把 MIG app 命令/数据通道交给写通道；
    //           否则交给读通道。由于读写分时启动，不会冲突。
    //============================================================
    assign                              app_en                      = wr_busy ? wr_app_en       : rd_app_en;
    assign                              app_cmd                     = wr_busy ? wr_app_cmd      : rd_app_cmd;
    assign                              app_addr                    = wr_busy ? wr_app_addr     : rd_app_addr;
    assign                              wr_app_rdy                  = wr_busy ? app_rdy         : 1'b0;
    assign                              rd_app_rdy                  = wr_busy ? 1'b0            : app_rdy;

    assign                              app_wdf_data                = wr_app_wdf_data      ;
    assign                              app_wdf_wren                = wr_app_wdf_wren      ;
    assign                              app_wdf_end                 = wr_app_wdf_end       ;
    assign                              wr_app_wdf_rdy              = app_wdf_rdy          ;

    //============================================================
    // 主状态机：等待标定 → 写 → 读 → 校验 → 循环
    //============================================================
    localparam [2:0]
        ST_IDLE  = 3'd0,                                            // 等待标定
        ST_WR    = 3'd1,                                            // 写
        ST_GAP   = 3'd2,                                            // 写读间隔
        ST_RD    = 3'd3,                                            // 读
        ST_CHK   = 3'd4;                                            // 校验/结束

    logic                [   2:0]       st                       ;
    logic                [   7:0]       gap_cnt                  ;
    logic                               pass_latch               ;
    logic                               fail_latch               ;

    assign                              wr_start                    = (st == ST_IDLE) && init_calib_complete;
    assign                              rd_start                    = (st == ST_GAP) && (gap_cnt == 8'd20);

    always @(posedge ui_clk) begin
        if (!user_rst_n) begin
            st          <= ST_IDLE;
            gap_cnt     <= 8'd0;
            pass_latch  <= 1'b0;
            fail_latch  <= 1'b0;
        end else begin
            case (st)
                ST_IDLE: begin
                    if (init_calib_complete)
                        st <= ST_WR;
                end

                ST_WR: begin
                    if (wr_done)
                        st <= ST_GAP;
                end

                ST_GAP: begin
                    gap_cnt <= gap_cnt + 1'b1;
                    if (gap_cnt == 8'd20) begin
                        gap_cnt <= 8'd0;
                        st      <= ST_RD;
                    end
                end

                ST_RD: begin
                    if (rd_done)
                        st <= ST_CHK;
                end

                ST_CHK: begin
                   
                    pass_latch <= ~error_flag;
                    fail_latch <= error_flag;
                    st <= ST_IDLE;
                end

                default: st <= ST_IDLE;
            endcase
        end
    end

    //============================================================
    // LED 指示
    //============================================================
    assign                              led_busy                    = (st == ST_WR) || (st == ST_RD) || (st == ST_GAP);
    assign                              led_pass                    = pass_latch           ;
    assign                              led_fail                    = fail_latch           ;

    logic                [  15:0]       hb_cnt                   ;
    always @(posedge ui_clk) begin
        if (!user_rst_n)
            hb_cnt <= 16'd0;
        else
            hb_cnt <= hb_cnt + 1'b1;
    end

    // logic                 [ 127:0]       ila_probe                ;
    // assign ila_probe = {
    //     // [127:112] ui_clk 心跳计数（每拍 +1）
    //     hb_cnt,
    //     // [111:96] err_cnt
    //     err_cnt,
    //     // [95:80] rd_cnt
    //     rd_cnt,
    //     // [79:48] app_wdf_data 低32位（写入递增数）
    //     app_wdf_data[31:0],
    //     // [47:16] app_rd_data 低32位（读回数据）
    //     app_rd_data[31:0],
    //     // [15:8] 状态位
    //     app_rd_data_valid,                                          // [15]
    //     app_wdf_rdy,                                                // [14]
    //     app_wdf_wren,                                               // [13]
    //     app_rdy,                                                    // [12]
    //     app_en,                                                     // [11]
    //     wr_done,                                                    // [10]
    //     rd_done,                                                    // [9]
    //     wr_busy,                                                    // [8]
    //     // [7:0] 状态/命令
    //     rd_busy,                                                    // [7]
    //     init_calib_complete,                                        // [6]
    //     led_pass,                                                   // [5]
    //     led_fail,                                                   // [4]
    //     app_cmd[2:0],                                               // [3:1]
    //     1'b0                                                        // [0]
    // };

    // ila_0 u_ila (
    // .clk                                (ui_clk                    ),
    // .probe0                             (ila_probe                 ) 
    // );


    ila_mig ila_mig_inst (
    .clk                                (ui_clk                    ), // input wire clk
    .probe0                             (app_addr                  ), // input wire [0:0]  probe0  
    .probe1                             (app_cmd                   ), // input wire [0:0]  probe1 
    .probe2                             (app_en                    ), // input wire [0:0]  probe2 
    .probe3                             (app_wdf_data              ), // input wire [0:0]  probe3 
    .probe4                             (app_wdf_wren              ), // input wire [0:0]  probe4 
    .probe5                             (app_rd_data               ), // input wire [0:0]  probe5 
    .probe6                             (app_rd_data_end           ), // input wire [0:0]  probe6 
    .probe7                             (app_rd_data_valid         ), // input wire [0:0]  probe7 
    .probe8                             (app_rdy                   ), // input wire [0:0]  probe8 
    .probe9                             (app_wdf_rdy               ), // input wire [0:0]  probe9 
    .probe10                            (error_flag                ) // input wire [0:0]  probe10
);
endmodule
