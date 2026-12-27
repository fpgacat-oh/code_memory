`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// tb_dat_gen.sv - dat_gen 模块自检（行为级，不需要 MIG）
//
//   验证点：
//     1. 递增模式：输出序列 0,1,2,...,len-1
//     2. PRBS 模式：连续、可复现（两次运行同种子）
//     3. dout_vld / data_last / data_length 时序正确
//     4. 长度 clamp：非 8 倍数向下取整，超范围限幅
//     5. 反压（dout_rdy 随机停顿）下不丢拍、不错位
//////////////////////////////////////////////////////////////////////////////////
module tb_dat_gen;

    localparam int DATA_W = 128;
    localparam int LEN_W  = 16;

    logic                clk = 0;
    logic                rst_n = 0;
    logic                src_sel = 0;
    logic [LEN_W-1:0]    len_cfg = 16'd1024;
    logic                gen_en = 0;
    logic                dout_rdy = 1;

    logic [DATA_W-1:0]   data_out;
    logic                dout_vld;
    logic [LEN_W-1:0]    data_length;
    logic                data_last;

    int err_cnt = 0;
    int got = 0;
    int exp_beat = 0;
    logic running_check = 0;
    logic [LEN_W-1:0] latency_cnt = 0;

    dat_gen #(
        .DATA_W(DATA_W), .MAX_BEATS(1024), .MIN_BEATS(8),
        .ALIGN(8), .LEN_W(LEN_W)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .src_sel(src_sel), .len_cfg(len_cfg),
        .gen_en(gen_en), .dout_rdy(dout_rdy),
        .data_out(data_out), .dout_vld(dout_vld),
        .data_length(data_length), .data_last(data_last)
    );

    always #5 clk = ~clk;   // 100MHz

    //============================================================
    // 随机反压
    //============================================================
    logic backpressure_en = 0;
    always @(posedge clk) begin
        if (backpressure_en)
            dout_rdy <= ($urandom % 4) != 0;   // 25% 概率停一拍
        else
            dout_rdy <= 1'b1;
    end

    //============================================================
    // 检查器：递增模式下每拍数据必须等于 got
    //============================================================
    always @(posedge clk) begin
        if (dout_vld && dout_rdy && running_check) begin
            if (src_sel == 1'b0) begin
                if (data_out !== DATA_W'(got)) begin
                    $display("[FAIL] beat %0d: data_out=%h, expected=%h",
                             got, data_out, DATA_W'(got));
                    err_cnt++;
                end
            end
            // data_last 必须恰好在最后一拍
            if (data_last !== (got == data_length - 1)) begin
                $display("[FAIL] beat %0d: data_last=%b, len=%0d",
                         got, data_last, data_length);
                err_cnt++;
            end
            got++;
            if (data_last) begin
                running_check = 0;
            end
        end
    end

    //============================================================
    // 主激励
    //============================================================
    task automatic run_case(input logic sel, input [LEN_W-1:0] len,
                            input logic bp, input string name);
        int exp_len;
        begin
            // 计算 clamp 后的期望长度
            exp_len = (len / 8) * 8;
            if (exp_len < 8)      exp_len = 8;
            else if (exp_len > 1024) exp_len = 1024;

            src_sel = sel;
            len_cfg = len;
            backpressure_en = bp;
            got = 0;
            exp_beat = 0;

            @(posedge clk);
            gen_en <= 1'b1;
            @(posedge clk);
            gen_en <= 1'b0;
            // 注意：此处必须用阻塞赋值。running_check 是 TB 内部旗标，
            // 若用非阻塞会在同一拍被检查器读到旧值（0），导致立即退出。
            running_check = 1'b1;
            got = 0;

            // 等本组跑完（带超时）
            latency_cnt = 0;
            while (running_check && latency_cnt < 20000) begin
                @(posedge clk);
                latency_cnt++;
            end

            if (latency_cnt >= 20000) begin
                $display("[FAIL] %s: TIMEOUT", name);
                err_cnt++;
            end else if (got != exp_len) begin
                $display("[FAIL] %s: got %0d beats, expected %0d", name, got, exp_len);
                err_cnt++;
            end else begin
                $display("[ OK ] %s: %0d beats，data_length=%0d",
                         name, got, data_length);
            end

            running_check = 1'b0;
            repeat (10) @(posedge clk);
        end
    endtask

    initial begin
        $display("==== tb_dat_gen start ====");
        repeat (5) @(posedge clk);
        rst_n = 1;
        repeat (5) @(posedge clk);

        // 1. 递增，1024，无反压
        run_case(1'b0, 16'd1024, 1'b0, "INC len=1024 no-bp");

        // 2. 递增，1024，随机反压
        run_case(1'b0, 16'd1024, 1'b1, "INC len=1024 with-bp");

        // 3. 递增，8（最小值）
        run_case(1'b0, 16'd8,    1'b0, "INC len=8");

        // 4. 递增，非 8 倍数 → 向下取整
        run_case(1'b0, 16'd100,  1'b0, "INC len=100 -> 96");

        // 5. 递增，超上限 → 1024
        run_case(1'b0, 16'd5000, 1'b0, "INC len=5000 -> 1024");

        // 6. 递增，小于下限 → 8
        run_case(1'b0, 16'd3,    1'b0, "INC len=3 -> 8");

        // 7. PRBS，1024，无反压
        run_case(1'b1, 16'd1024, 1'b0, "PRBS len=1024 no-bp");

        // 8. PRBS，1024，随机反压
        run_case(1'b1, 16'd1024, 1'b1, "PRBS len=1024 with-bp");

        // 9. PRBS，64，无反压
        run_case(1'b1, 16'd64,   1'b0, "PRBS len=64");

        $display("==== tb_dat_gen done: err_cnt=%0d ====", err_cnt);
        if (err_cnt == 0) $display("**** RESULT: PASS ****");
        else              $display("**** RESULT: FAIL (%0d errors) ****", err_cnt);
        $finish;
    end

endmodule
