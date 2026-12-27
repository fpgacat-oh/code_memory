`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// tb_axi_ctrl.sv - ddr_axi_ctrl 全流程自检（内置行为级 AXI4 Slave 模型）
//
//   行为级 AXI4 Slave 模型模拟 MIG 的 AXI 行为：
//     - awready / wready / arready / rvalid 随机停顿（背压）
//     - 按 awaddr + awlen 收写数据入内部数组
//     - 按 araddr + arlen 返回读数据，带随机延迟
//     - 正确产生 bresp / rlast / bid / rid
//
//   验证点：
//     1. 1024 拍自动拆成 4 个 burst × 256
//     2. 写读完成后 err_cnt == 0（数据 + 顺序全对）
//     3. pass=1 / fail=0
//     4. 递增 / PRBS 双数据源
//     5. 非 256 整数倍长度（如 96）能正确处理
//////////////////////////////////////////////////////////////////////////////////
module tb_axi_ctrl;

    localparam int DATA_W = 128;
    localparam int ADDR_W = 32;
    localparam int LEN_W  = 16;
    localparam int BPB    = DATA_W / 8;    // 16 字节/beat

    logic clk = 0;
    logic rst_n = 0;

    logic        vio_en  = 0;
    logic        src_sel = 0;
    logic [15:0] len_cfg = 16'd64;

    // AXI 信号
    logic [ADDR_W-1:0]   awaddr;
    logic [7:0]          awlen;
    logic [2:0]          awsize;
    logic [1:0]          awburst;
    logic                awvalid, awready;

    logic [DATA_W-1:0]   wdata;
    logic [DATA_W/8-1:0] wstrb;
    logic                wlast, wvalid, wready;

    logic [1:0]          bresp;
    logic                bvalid, bready;

    logic [ADDR_W-1:0]   araddr;
    logic [7:0]          arlen;
    logic [2:0]          arsize;
    logic [1:0]          arburst;
    logic                arvalid, arready;

    logic [DATA_W-1:0]   rdata;
    logic [1:0]          rresp;
    logic                rlast, rvalid, rready;

    logic busy, pass, fail;
    logic [15:0] err_cnt, wr_cnt_dbg, rd_cnt_dbg;

    always #5 clk = ~clk;

    // 新增调试观测端口
    logic [DATA_W-1:0] wr_data_dbg, rd_data_dbg, exp_data_dbg;
    logic              wr_done_dbg, rd_done_dbg, wr_active_dbg, rd_active_dbg;
    logic [15:0]       len_latched_dbg;

    ddr_axi_ctrl #(
        .DATA_W(DATA_W), .ADDR_W(ADDR_W), .LEN_W(LEN_W)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .en(vio_en), .src_sel(src_sel), .len_cfg(len_cfg),
        .m_axi_awaddr(awaddr), .m_axi_awlen(awlen), .m_axi_awsize(awsize),
        .m_axi_awburst(awburst), .m_axi_awvalid(awvalid), .m_axi_awready(awready),
        .m_axi_wdata(wdata), .m_axi_wstrb(wstrb), .m_axi_wlast(wlast),
        .m_axi_wvalid(wvalid), .m_axi_wready(wready),
        .m_axi_bresp(bresp), .m_axi_bvalid(bvalid), .m_axi_bready(bready),
        .m_axi_araddr(araddr), .m_axi_arlen(arlen), .m_axi_arsize(arsize),
        .m_axi_arburst(arburst), .m_axi_arvalid(arvalid), .m_axi_arready(arready),
        .m_axi_rdata(rdata), .m_axi_rresp(rresp), .m_axi_rlast(rlast),
        .m_axi_rvalid(rvalid), .m_axi_rready(rready),
        .busy(busy), .pass(pass), .fail(fail),
        .err_cnt(err_cnt), .wr_cnt_dbg(wr_cnt_dbg), .rd_cnt_dbg(rd_cnt_dbg),
        .wr_data_dbg(wr_data_dbg), .rd_data_dbg(rd_data_dbg),
        .exp_data_dbg(exp_data_dbg), .wr_done_dbg(wr_done_dbg),
        .rd_done_dbg(rd_done_dbg), .len_latched_dbg(len_latched_dbg),
        .wr_active_dbg(wr_active_dbg), .rd_active_dbg(rd_active_dbg)
    );

    //============================================================
    // 行为级 AXI4 Slave 模型
    //============================================================
    localparam int MEM_BYTES = 4096 * BPB;   // 64KB，覆盖 1024 拍
    logic [7:0] mem [0:MEM_BYTES-1];

    logic bp_en = 1;

    // ---- 随机 ready（背压）----
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            awready <= 1'b0;
            wready  <= 1'b0;
            arready <= 1'b0;
        end else if (bp_en) begin
            awready <= ($urandom % 4) != 0;
            wready  <= ($urandom % 5) != 0;
            arready <= ($urandom % 4) != 0;
        end else begin
            awready <= 1'b1;
            wready  <= 1'b1;
            arready <= 1'b1;
        end
    end

    // ---- 写数据通道：按 awaddr 顺序写入 ----
    // awlen+1 在 256 拍时溢出 8 bit，故用 9 bit
    logic [ADDR_W-1:0] wr_base = '0;
    logic [8:0]        wr_len_left = 0;
    logic              wr_active = 0;
    logic [8:0]        wr_beat = 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_active  <= 1'b0;
            wr_len_left<= 0;
            wr_beat    <= 0;
        end else begin
            // AW 握手：记录本 burst 的起始地址和长度
            if (awvalid && awready) begin
                wr_base    <= awaddr;
                wr_len_left<= {1'b0, awlen} + 9'd1;
                wr_active  <= 1'b1;
                wr_beat    <= 0;
            end

            // W 握手：写入存储器
            if (wvalid && wready && wr_active) begin
                for (int b = 0; b < BPB; b++) begin
                    if (wstrb[b]) begin
                        mem[wr_base + wr_beat*BPB + b] <= wdata[b*8 +: 8];
                    end
                end
                if (wlast) begin
                    wr_active <= 1'b0;
                end else begin
                    wr_beat <= wr_beat + 1'b1;
                end
            end
        end
    end

    // ---- 写响应 ----
    logic b_pending = 0;
    int   b_wait = 0;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bvalid    <= 1'b0;
            bresp     <= 2'b00;
            b_pending <= 1'b0;
            b_wait    <= 0;
        end else begin
            if (wvalid && wready && wlast) begin
                b_pending <= 1'b1;
                b_wait    <= 1 + ($urandom % 4);
            end

            if (b_pending) begin
                if (b_wait > 0) b_wait <= b_wait - 1;
                else begin
                    bvalid    <= 1'b1;
                    bresp     <= 2'b00;   // OKAY
                    b_pending <= 1'b0;
                end
            end else if (bvalid && bready) begin
                bvalid <= 1'b0;
            end
        end
    end

    // ---- 读：命令入队，延迟返回 ----
    // 注意：burst 长度用 9 bit 存！arlen+1 在 256 拍时为 256，8 bit 会溢出成 0，
    // 这是 AXI 设计中的经典陷阱（arlen=255 表示 256 拍）。
    localparam int RDQ = 2048;
    logic [ADDR_W-1:0] rq_addr [0:RDQ-1];
    logic [8:0]        rq_len  [0:RDQ-1];    // 9 bit 容纳 256
    int rq_wr = 0, rq_rd = 0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rq_wr <= 0;
            rq_rd <= 0;
        end else begin
            if (arvalid && arready && rq_wr < RDQ) begin
                rq_addr[rq_wr] <= araddr;
                rq_len [rq_wr] <= {1'b0, arlen} + 9'd1;   // 9 bit 加法
                rq_wr <= rq_wr + 1;
            end
        end
    end

    // 读数据返回状态机
    // 关键：rvalid 拉高后必须一直保持到 rready 握手完成，不能自己清除。
    logic              rd_busy = 0;
    logic [ADDR_W-1:0] rd_base;
    logic [8:0]        rd_len;
    logic [8:0]        rd_beat;
    int                rd_wait = 0;
    logic              rv = 0;   // 当前拍数据已备好

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rvalid  <= 1'b0;
            rlast   <= 1'b0;
            rdata   <= '0;
            rresp   <= 2'b00;
            rd_busy <= 1'b0;
            rd_beat <= 0;
            rv      <= 1'b0;
        end else begin
            // 握手完成：推进到下一拍
            if (rvalid && rready) begin
                if (rlast) begin
                    rvalid  <= 1'b0;
                    rlast   <= 1'b0;
                    rv      <= 1'b0;
                    rd_busy <= 1'b0;      // 本 burst 结束
                end else begin
                    // 继续下一拍：立即准备新数据
                    for (int b = 0; b < BPB; b++) begin
                        rdata[b*8 +: 8] <= mem[rd_base + (rd_beat+1)*BPB + b];
                    end
                    rd_beat <= rd_beat + 1'b1;
                    rlast   <= ((rd_beat + 1) == rd_len - 1);
                    rvalid  <= 1'b1;      // 保持有效
                end
            end else if (!rd_busy && rq_rd < rq_wr) begin
                // 启动新 burst（带随机延迟）
                rd_busy <= 1'b1;
                rd_base <= rq_addr[rq_rd];
                rd_len  <= rq_len[rq_rd];
                rd_beat <= 0;
                rd_wait <= 2 + ($urandom % 6);
                rq_rd   <= rq_rd + 1;
                rvalid  <= 1'b0;
                rlast   <= 1'b0;
            end else if (rd_busy && !rvalid) begin
                if (rd_wait > 0) begin
                    rd_wait <= rd_wait - 1;
                end else begin
                    // 输出第一拍
                    for (int b = 0; b < BPB; b++) begin
                        rdata[b*8 +: 8] <= mem[rd_base + rd_beat*BPB + b];
                    end
                    rvalid <= 1'b1;
                    rlast  <= (rd_beat == rd_len - 1);
                    rresp  <= 2'b00;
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

            // 重置读队列
            rq_wr = 0; rq_rd = 0; rd_busy = 0; rd_beat = 0; rd_wait = 0;
            wr_active = 0; wr_beat = 0; b_pending = 0; b_wait = 0;
            rvalid = 0; bvalid = 0;

            repeat (5) @(posedge clk);
            vio_en <= 1'b1;
            @(posedge clk);
            vio_en <= 1'b0;

            wait (busy === 1'b1);
            wait (busy === 1'b0);
            repeat (3) @(posedge clk);

            if (err_cnt != 0) begin
                $display("[FAIL] %s: err_cnt=%0d", name, err_cnt);
                total_err++;
            end else if (pass !== 1'b1) begin
                $display("[FAIL] %s: pass=%b fail=%b err=%0d", name, pass, fail, err_cnt);
                total_err++;
            end else if (rd_cnt_dbg != exp_len) begin
                $display("[FAIL] %s: rd_cnt=%0d expected %0d", name, rd_cnt_dbg, exp_len);
                total_err++;
            end else begin
                $display("[ OK ] %s: len=%0d wr=%0d rd=%0d err=0 pass=1",
                         name, exp_len, wr_cnt_dbg, rd_cnt_dbg);
            end

            repeat (10) @(posedge clk);
        end
    endtask

    initial begin
        $display("==== tb_axi_ctrl start ====");
        for (int i = 0; i < MEM_BYTES; i++) mem[i] = $urandom;

        repeat (10) @(posedge clk);
        rst_n = 1;
        repeat (10) @(posedge clk);

        // 1024 拍：4 个 burst × 256
        run_case(1'b0, 16'd1024, 1'b0, "INC 1024 no-bp");
        run_case(1'b0, 16'd1024, 1'b1, "INC 1024 with-bp");
        run_case(1'b1, 16'd1024, 1'b1, "PRBS 1024 with-bp");

        // 非 256 整数倍：512 = 2 burst，96 = 1 burst（<256）
        run_case(1'b0, 16'd512,  1'b1, "INC 512(2burst) with-bp");
        run_case(1'b0, 16'd96,   1'b1, "INC 96(1burst) with-bp");
        run_case(1'b1, 16'd96,   1'b1, "PRBS 96 with-bp");

        // 中间长度：300 = 256 + 44
        run_case(1'b0, 16'd300,  1'b1, "INC 300(256+44) with-bp");

        // 最小值
        run_case(1'b0, 16'd8,    1'b1, "INC 8 with-bp");

        // 重入
        run_case(1'b1, 16'd256,  1'b1, "PRBS 256 rerun");

        $display("==== tb_axi_ctrl done: %0d failures ====", total_err);
        if (total_err == 0) $display("**** RESULT: PASS ****");
        else                $display("**** RESULT: FAIL ****");
        $finish;
    end

    initial begin
        #200000000;
        $display("[FAIL] GLOBAL TIMEOUT");
        $finish;
    end

endmodule
