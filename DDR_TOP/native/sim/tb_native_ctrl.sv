`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// tb_native_ctrl.sv - ddr_native_ctrl 全流程自检（内置行为级 MIG 模型）
//
//   行为级模型模拟 MIG 的关键行为：
//     - app_rdy / app_wdf_rdy 随机停顿（模拟真实 MIG 的背压）
//     - 写命令+数据存入内部数组
//     - 读命令按 app_addr 取回数据，延迟若干拍后给 app_rd_data_valid
//
//   验证点：
//     1. 写满 len 拍后自动转读
//     2. 读回 len 拍
//     3. 递增 / PRBS 两种数据源均能逐拍比对通过（err_cnt == 0）
//     4. pass=1 / fail=0
//     5. 第二次 en 能重新跑一轮
//////////////////////////////////////////////////////////////////////////////////
module tb_native_ctrl;

    localparam int DATA_W  = 128;
    localparam int ADDR_W  = 28;
    localparam int LEN_W   = 16;
    localparam int BL8     = 8;

    logic clk = 0;
    logic rst_n = 0;

    logic        vio_en = 0;
    logic        src_sel = 0;
    logic [15:0] len_cfg = 16'd64;

    // DUT 端口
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

    logic busy, pass, fail;
    logic [15:0] err_cnt, wr_cnt_dbg, rd_cnt_dbg;

    always #5 clk = ~clk;   // 100MHz

    // 新增的调试观测端口
    logic [DATA_W-1:0] wr_data_dbg, rd_data_dbg, exp_data_dbg;
    logic              wr_done_dbg, rd_done_dbg, wr_active_dbg, rd_active_dbg;
    logic [15:0]       len_latched_dbg;

    ddr_native_ctrl #(
        .DATA_W(DATA_W), .ADDR_W(ADDR_W), .LEN_W(LEN_W)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .en(vio_en), .src_sel(src_sel), .len_cfg(len_cfg),
        .app_addr(app_addr), .app_cmd(app_cmd), .app_en(app_en),
        .app_wdf_data(app_wdf_data), .app_wdf_end(app_wdf_end),
        .app_wdf_mask(app_wdf_mask), .app_wdf_wren(app_wdf_wren),
        .app_rd_data(app_rd_data), .app_rd_data_end(app_rd_data_end),
        .app_rd_data_valid(app_rd_data_valid),
        .app_rdy(app_rdy), .app_wdf_rdy(app_wdf_rdy),
        .busy(busy), .pass(pass), .fail(fail),
        .err_cnt(err_cnt), .wr_cnt_dbg(wr_cnt_dbg), .rd_cnt_dbg(rd_cnt_dbg),
        .wr_data_dbg(wr_data_dbg), .rd_data_dbg(rd_data_dbg),
        .exp_data_dbg(exp_data_dbg), .wr_done_dbg(wr_done_dbg),
        .rd_done_dbg(rd_done_dbg), .len_latched_dbg(len_latched_dbg),
        .wr_active_dbg(wr_active_dbg), .rd_active_dbg(rd_active_dbg)
    );

    //============================================================
    // 行为级 MIG 模型
    //============================================================
    localparam int MEM_DEPTH = 4096;              // 覆盖最大 1024 拍 * 8
    logic [DATA_W-1:0] mem [0:MEM_DEPTH-1];

    // 背压：随机 ready
    logic bp_en = 1;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            app_rdy     <= 1'b0;
            app_wdf_rdy <= 1'b0;
        end else if (bp_en) begin
            app_rdy     <= ($urandom % 5) != 0;   // 80% ready
            app_wdf_rdy <= ($urandom % 4) != 0;   // 75% ready
        end else begin
            app_rdy     <= 1'b1;
            app_wdf_rdy <= 1'b1;
        end
    end

    // ---- 写：命令 + 数据同拍 ----
    always @(posedge clk) begin
        if (rst_n && app_en && app_cmd == 3'b000 && app_wdf_wren && app_rdy && app_wdf_rdy) begin
            mem[app_addr] <= app_wdf_data;
        end
    end

    // ---- 读：命令入队，延迟若干拍后返回数据 ----
    // 队列必须足够深（最大 1024 拍 + 余量），否则取模会覆盖未消费条目
    localparam int RDQ = 2048;
    logic [ADDR_W-1:0] rd_q [0:RDQ-1];
    int rd_q_wr = 0, rd_q_rd = 0;
    int rd_delay [0:RDQ-1];

    always @(posedge clk) begin
        if (rst_n && app_en && app_cmd == 3'b001 && app_rdy && rd_q_wr < RDQ) begin
            rd_q[rd_q_wr]     <= app_addr;
            // 模拟读延迟 4~12 拍
            rd_delay[rd_q_wr] <= 4 + ($urandom % 9);
            rd_q_wr++;
        end
    end

    // 延迟返回
    logic rd_pending = 0;
    logic [ADDR_W-1:0] rd_addr_hold;
    int rd_wait = 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            app_rd_data_valid <= 1'b0;
            app_rd_data_end   <= 1'b0;
            app_rd_data       <= '0;
            rd_pending        <= 1'b0;
            rd_q_rd           <= 0;
            rd_q_wr           <= 0;
        end else begin
            app_rd_data_valid <= 1'b0;
            app_rd_data_end   <= 1'b0;

            if (!rd_pending && rd_q_rd < rd_q_wr) begin
                rd_pending  <= 1'b1;
                rd_addr_hold<= rd_q[rd_q_rd];
                rd_wait     <= rd_delay[rd_q_rd];
                rd_q_rd     <= rd_q_rd + 1;
            end else if (rd_pending) begin
                if (rd_wait > 0) begin
                    rd_wait <= rd_wait - 1;
                end else begin
                    app_rd_data       <= mem[rd_addr_hold];
                    app_rd_data_valid <= 1'b1;
                    app_rd_data_end   <= 1'b1;
                    rd_pending        <= 1'b0;
                end
            end
        end
    end

    //============================================================
    // 主激励
    //============================================================
    int total_err = 0;

    task automatic run_case(input logic sel, input [15:0] len, input logic bp,
                            input string name);
        int exp_len;
        begin
            exp_len = (len / 8) * 8;
            if (exp_len < 8) exp_len = 8;
            if (exp_len > 1024) exp_len = 1024;

            src_sel = sel;
            len_cfg = len;
            bp_en   = bp;

            // 重置读队列（跨用例会累积，必须清零，否则队列满后读数据停止返回）
            rd_q_wr   = 0;
            rd_q_rd   = 0;
            rd_pending<= 1'b0;
            rd_wait   = 0;

            repeat (5) @(posedge clk);
            vio_en <= 1'b1;
            @(posedge clk);
            vio_en <= 1'b0;

            // 先等 busy 拉高（确认真的启动了），再等它落下
            wait (busy === 1'b1);
            wait (busy === 1'b0);
            repeat (3) @(posedge clk);

            if (err_cnt != 0) begin
                $display("[FAIL] %s: err_cnt=%0d (闭区间应有 0)", name, err_cnt);
                total_err++;
            end else if (pass !== 1'b1) begin
                $display("[FAIL] %s: pass=%b fail=%b", name, pass, fail);
                total_err++;
            end else if (rd_cnt_dbg != exp_len) begin
                $display("[FAIL] %s: rd_cnt=%0d, expected %0d", name, rd_cnt_dbg, exp_len);
                total_err++;
            end else begin
                $display("[ OK ] %s: len=%0d wr=%0d rd=%0d err=0 pass=1",
                         name, exp_len, wr_cnt_dbg, rd_cnt_dbg);
            end

            repeat (10) @(posedge clk);
        end
    endtask

    initial begin
        $display("==== tb_native_ctrl start ====");

        // 初始化存储器为随机值，确保不是'0 导致误判
        for (int i = 0; i < MEM_DEPTH; i++) mem[i] = $urandom;

        repeat (10) @(posedge clk);
        rst_n = 1;
        repeat (10) @(posedge clk);

        run_case(1'b0, 16'd1024, 1'b0, "INC 1024 no-bp");
        run_case(1'b0, 16'd1024, 1'b1, "INC 1024 with-bp");
        run_case(1'b1, 16'd1024, 1'b1, "PRBS 1024 with-bp");
        run_case(1'b0, 16'd64,   1'b1, "INC 64 with-bp");
        run_case(1'b1, 16'd64,   1'b1, "PRBS 64 with-bp");
        run_case(1'b0, 16'd8,    1'b1, "INC 8 with-bp");
        run_case(1'b1, 16'd100,  1'b1, "PRBS 100->96 with-bp");
        // 重复一轮，验证可重入
        run_case(1'b0, 16'd128,  1'b1, "INC 128 rerun");

        $display("==== tb_native_ctrl done: %0d failures ====", total_err);
        if (total_err == 0) $display("**** RESULT: PASS ****");
        else                $display("**** RESULT: FAIL ****");
        $finish;
    end

    // 超时保护（无限等待由 $finish 兜底，这里给足 10ms）
    initial begin
        #10000000;
        $display("[FAIL] GLOBAL TIMEOUT");
        $finish;
    end

endmodule
