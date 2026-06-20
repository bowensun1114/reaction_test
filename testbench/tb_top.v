`timescale 1ns / 1ps

// ============================================================================
// 仿真加速：SIMULATION 模式下 en_1ms = 1µs，正常模式 en_1ms = 1ms
// ============================================================================
`ifdef SIMULATION
    `define TICKS_PER_EN     100           // 100 clk = 1µs (快速仿真)
    `define POR_DELAY        20            // 20 en_1ms ticks (POR=1000 clk)
    `define REACT1_WAIT      300           // 300µs (~300ms 等效)
    `define REACT2_WAIT      200           // 200µs
    `define REACT3_WAIT      5500          // 5500µs (>5000, 应 FAIL)
    `define REACT4_WAIT      50            // 50µs (<100, 应 FAIL)
    `define REACT5_WAIT      150           // 150µs
`else
    `define TICKS_PER_EN     100000        // 100000 clk = 1ms (实机)
    `define POR_DELAY        200           // 200 en_1ms ticks (POR=100ms)
    `define REACT1_WAIT      300           // 300ms
    `define REACT2_WAIT      200           // 200ms
    `define REACT3_WAIT      5500          // 5500ms (>5000, 应 FAIL)
    `define REACT4_WAIT      50            // 50ms (<100, 应 FAIL)
    `define REACT5_WAIT      150           // 150ms
`endif

module tb_reaction_tester_top;
    // ============================================================================
    // 时钟与复位
    // ============================================================================
    reg clk_100m;
    reg rst_n_ext;      // 外部复位按键 (BTNC, 按下=0)

    // ============================================================================
    // 输入按键
    // ============================================================================
    reg start_key;     // START 按键 (BTNU, 按下=0)
    reg react_key;     // REACT 按键 (BTND, 按下=0)

    // ============================================================================
    // 输出信号
    // ============================================================================
    wire [7:0] seg;    // 七段数码管段选
    wire [3:0] an;     // 位选
    wire beep;        // 蜂鸣器
    wire [2:0] led;    // 状态指示 LED
    wire rand_timeout;  // 随机延时结束信号

    // ============================================================================
    // 内部信号观测
    // ============================================================================
    wire rst_n      = uut.rst_n;
    wire en_1ms     = uut.en_1ms;
    wire [3:0] fsm   = uut.u_fsm.state;
    wire [12:0] mval = uut.meas_value;
    wire [12:0] aval = uut.avg_value;
    wire [1:0]  acnt = uut.avg_cnt;
    wire dmode = uut.disp_mode;
    wire dfail = uut.disp_fail;
    wire [12:0] dval = uut.disp_value;

    // ============================================================================
    // DUT 实例化
    // ============================================================================
    reaction_tester_top uut (
        .clk_100m      (clk_100m),
        .rst_n_ext     (rst_n_ext),
        .start_key     (start_key),
        .react_key     (react_key),
        .seg           (seg),
        .an            (an),
        .beep          (beep),
        .led           (led),
        .rand_timeout  (rand_timeout)
    );

    // ============================================================================
    // 100MHz 时钟 (周期 10ns)
    // ============================================================================
    initial begin
        clk_100m = 0;
        forever #5 clk_100m = ~clk_100m;
    end

    // ============================================================================
    // 按键生成任务（直接驱动顶层端口）
    // ============================================================================
    // 按下 key 并保持 25 en_1ms 周期（确保消抖模块通过）
    task press_start;
        begin
            start_key = 1'b0;
            repeat(25 * `TICKS_PER_EN) @(posedge clk_100m);
            start_key = 1'b1;
            repeat(2 * `TICKS_PER_EN) @(posedge clk_100m);
        end
    endtask

    task press_react;
        begin
            react_key = 1'b0;
            repeat(25 * `TICKS_PER_EN) @(posedge clk_100m);
            react_key = 1'b1;
            repeat(2 * `TICKS_PER_EN) @(posedge clk_100m);
        end
    endtask

    // 等待 N 个 en_1ms 周期（每个周期 = TICKS_PER_EN 个 clk 沿）
    task wait_en;
        input integer n;
        begin
            repeat(n * `TICKS_PER_EN) @(posedge clk_100m);
        end
    endtask

    // ============================================================================
    // 显示状态辅助函数
    // ============================================================================
    task status;
        input [127:0] msg;
        begin
            $display("[%0t] %0s  fsm=%0d rand_en=%b meas_en=%b valid=%b dmode=%0d dfail=%b dval=%0d",
                     $time, msg, fsm, uut.rand_en, uut.meas_en, uut.valid_out, dmode, dfail, dval);
        end
    endtask

    // 按 START 一次，用于状态机导航
    task press_start_once;
        begin
            start_key = 1'b0;
            repeat(25 * `TICKS_PER_EN) @(posedge clk_100m);
            start_key = 1'b1;
            repeat(2 * `TICKS_PER_EN) @(posedge clk_100m);
        end
    endtask

    // 等待回到 IDLE 状态 (处理 DISP_RESULT → DISP_AVG → IDLE 导航)
    task wait_idle;
        begin
            // 最多 3 次按 START 导航：DISP_RESULT → DISP_AVG → IDLE
            repeat (3) begin
                if (fsm == 0) disable wait_idle;
                press_start_once();
            end
        end
    endtask

    // ============================================================================
    // VCD 波形输出（仿真时注释掉以加速）
    // ============================================================================
`ifdef VCD_DUMP
    initial begin
        $dumpfile("wave/tb_top.vcd");
        $dumpvars(0, tb_reaction_tester_top);
    end
`endif

    // ============================================================================
    // 测试主序列
    // ============================================================================
    initial begin : test_main
        reg [7:0] test_idx;

        // ----------------------------------------------
        // 初始化
        // ----------------------------------------------
        rst_n_ext = 1'b1;
        start_key = 1'b1;
        react_key = 1'b1;

        $display("=============================================================");
`ifdef SIMULATION
        $display("人体反应测试仪 — 仿真模式 (SIMULATION, 加速 %0dx)", 100000 / 100);
`else
        $display("人体反应测试仪 — 实机模式");
`endif
        $display("时钟: 100MHz (10ns), en_1ms = %0d clk", `TICKS_PER_EN);
        $display("=============================================================");

        #200;  // 等待时钟稳定

        // ==============================================
        // 阶段0: 等待上电复位 (POR_DELAY = 120 en_1ms ticks)
        // ==============================================
        $display("--- 等待上电复位 ---");
        wait_en(`POR_DELAY);
        status("上电复位结束");
        if (rst_n !== 1'b1) begin
            $display("[ERROR] rst_n 未正常释放！rst_n=%b", rst_n);
            $finish;
        end
        if (en_1ms === 1'bx) begin
            $display("[ERROR] en_1ms 为 X，clk_div 可能未正确复位！");
            $finish;
        end

        // ==============================================
        // 测试1: 正常反应 ~300ms (仿真: 300µs)
        // ==============================================
        test_idx = 1;
        $display("--- 测试%0d: 正常反应 ---", test_idx);
        status("START");
        press_start();
        status("WAIT_RAND");
        wait(rand_timeout == 1'b1);
        status("RAND_DONE");
        wait_en(`REACT1_WAIT);
        status("REACT");
        press_react();
        wait_en(50);
        status("RESULT");
        if (dfail)
            $display("  -> FAIL (逾期/过快)");
        else
            $display("  -> PASS: 反应时间 %0d  (avg_cnt=%0d)", dval, acnt);

        // 回到 IDLE (DISP_RESULT -> DISP_AVG -> IDLE)
        status("GO_IDLE_1");
        press_start_once();
        status("GO_IDLE_2");
        press_start_once();

        // ==============================================
        // 测试2: 正常反应 ~200ms (仿真: 200µs)
        // ==============================================
        test_idx = 2;
        $display("--- 测试%0d: 正常反应 ---", test_idx);
        press_start();
        wait(rand_timeout == 1'b1);
        status("RAND_DONE");
        wait_en(`REACT2_WAIT);
        press_react();
        wait_en(50);
        status("RESULT");
        if (dfail)
            $display("  -> FAIL");
        else
            $display("  -> PASS: 反应时间 %0d  (avg_cnt=%0d)", dval, acnt);

        status("GO_IDLE_1");
        press_start_once();
        status("GO_IDLE_2");
        press_start_once();

        // ==============================================
        // 测试3: 反应过慢 >5000ms (仿真: >5ms) → 应 FAIL
        // ==============================================
        test_idx = 3;
        $display("--- 测试%0d: 反应过慢 (应 FAIL) ---", test_idx);
        press_start();
        wait(rand_timeout == 1'b1);
        status("WAIT_SLOW");
        wait_en(`REACT3_WAIT);  // 5500 > 5000
        press_react();
        wait_en(50);
        status("RESULT");
        if (dfail)
            $display("  -> OK 正确判断 FAIL (反应过慢)");
        else
            $display("  -> NG 应 FAIL 但通过 (反应时间 %0d)", dval);

        status("GO_IDLE_1");
        press_start_once();
        status("GO_IDLE_2");
        press_start_once();

        // ==============================================
        // 测试4: 反应过快 <100ms (仿真: <100µs) → 应 FAIL
        // ==============================================
        test_idx = 4;
        $display("--- 测试%0d: 反应过快 (应 FAIL) ---", test_idx);
        press_start();
        wait(rand_timeout == 1'b1);
        status("WAIT_FAST");
        wait_en(`REACT4_WAIT);  // 50 < 100
        press_react();
        wait_en(50);
        status("RESULT");
        if (dfail)
            $display("  -> OK 正确判断 FAIL (反应过快)");
        else
            $display("  -> NG 应 FAIL 但通过 (反应时间 %0d)", dval);

        status("GO_IDLE_1");
        press_start_once();
        status("GO_IDLE_2");
        press_start_once();

        // ==============================================
        // 测试5: 正常反应 ~150ms (仿真: 150µs) — 测试平均值
        // ==============================================
        test_idx = 5;
        $display("--- 测试%0d: 正常反应 (测试平均值) ---", test_idx);
        press_start();
        wait(rand_timeout == 1'b1);
        status("WAIT_150");
        wait_en(`REACT5_WAIT);
        press_react();
        wait_en(50);
        status("RESULT");
        if (dfail)
            $display("  -> FAIL");
        else
            $display("  -> PASS: 反应时间 %0d  (avg_cnt=%0d avg_val=%0d)", dval, acnt, aval);

        // 查看平均值 (DISP_RESULT -> DISP_AVG)
        $display("--- 查看平均值 ---");
        status("DISP_AVG");
        press_start_once();
        wait_en(10);
        if (dmode == 3)
            $display("  -> 平均模式: avg_cnt=%0d  avg_val=%0d", acnt, aval);

        // ==============================================
        // 结束
        // ==============================================
        $display("=============================================================");
        $display("仿真结束");
        $display("=============================================================");
        #10_000;
        $finish;
    end

    // ==============================================
    // 参数检查
    // ==============================================
    initial begin
        #1;
        if (rst_n === 1'bx)
            $display("  [WARN] rst_n 初始为 X");
        if (en_1ms === 1'bx)
            $display("  [WARN] en_1ms 初始为 X");
    end

endmodule
