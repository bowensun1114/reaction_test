`timescale 1ns / 1ps
module tb_quick;

    reg clk_100m, rst_n_ext, start_key, react_key;
    wire [7:0] seg;
    wire [3:0] an;
    wire beep;
    wire [2:0] led;
    wire rand_timeout;

    reaction_tester_top uut (
        .clk_100m(clk_100m), .rst_n_ext(rst_n_ext),
        .start_key(start_key), .react_key(react_key),
        .seg(seg), .an(an), .beep(beep), .led(led),
        .rand_timeout(rand_timeout)
    );

    always #5 clk_100m = ~clk_100m;

    initial begin
        $dumpfile("wave/tb_quick.vcd");
        $dumpvars(0, tb_quick);

        clk_100m = 0; rst_n_ext = 1; start_key = 1; react_key = 1;
        #200;

        $display("=== 开始诊断 ===");
        $display("t=%0t  clk=%b rst_n=%b en_1ms=%b", $time, clk_100m, uut.rst_n, uut.en_1ms);

        // 等待 rst_n 释放
        wait(uut.rst_n == 1'b1);
        $display("t=%0t  rst_n 已释放! en_1ms=%b", $time, uut.en_1ms);

        // 等待第一个 en_1ms 脉冲
        @(posedge uut.en_1ms);
        $display("t=%0t  en_1ms 第一个脉冲!", $time);

        // 检查 FSM 初始状态
        $display("t=%0t  fsm=%d  en_1ms=%b", $time, uut.u_fsm.state, uut.en_1ms);

        // 按 START
        $display("t=%0t  按 START...", $time);
        start_key = 0;
        repeat(3000) @(posedge clk_100m);
        start_key = 1;
        repeat(500) @(posedge clk_100m);
        $display("t=%0t  START 释放, fsm=%d", $time, uut.u_fsm.state);

        // 等待 rand_timeout
        if (uut.u_fsm.state == 1) begin
            $display("t=%0t  FSM 已进入 RAND_WAIT! 等待 rand_timeout...", $time);
            wait(rand_timeout == 1'b1);
            $display("t=%0t  rand_timeout=%b! fsm=%d", $time, rand_timeout, uut.u_fsm.state);

            // 按 REACT (~300µs)
            @(posedge uut.en_1ms);
            $display("t=%0t  按 REACT...", $time);
            react_key = 0;
            repeat(3000) @(posedge clk_100m);
            react_key = 1;
            repeat(500) @(posedge clk_100m);
            $display("t=%0t  REACT 释放, fsm=%d meas_en=%b meas_val=%d",
                     $time, uut.u_fsm.state, uut.meas_en, uut.meas_value);

            // 检查结果
            repeat(1000) @(posedge clk_100m);
            $display("t=%0t  结果: fsm=%d disp_mode=%d disp_fail=%b disp_val=%d",
                     $time, uut.u_fsm.state, uut.disp_mode, uut.disp_fail, uut.disp_value);
        end else begin
            $display("ERROR: FSM 在 START 后未进入 RAND_WAIT! fsm=%d", uut.u_fsm.state);
            $display("        start_pulse=%b rand_en=%b", uut.start_pulse, uut.rand_en);
        end

        $display("=== 诊断结束 ===");
        #10_000;
        $finish;
    end

endmodule
