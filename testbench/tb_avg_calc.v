`timescale 1ns / 1ps

module tb_avg_calc();

    // 信号定义
    reg         clk;
    reg         rst_n;
    reg         valid;
    reg  [12:0] current_time;
    wire [12:0] avg_value;

    // 例化被测模块
    avg_calc uut (
        .clk(clk),
        .rst_n(rst_n),
        .valid(valid),
        .current_time(current_time),
        .avg_value(avg_value)
    );

    // 时钟生成：周期10ns (100MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("avg_calc_wave.vcd");
        $dumpvars;
    end

    // 测试主流程
    initial begin
        // 初始化
        rst_n = 0;
        valid = 0;
        current_time = 0;
        
        // 保持复位至少一个时钟周期
        #15;
        
        // 释放复位
        rst_n = 1;
        #10;
        
        // 等待一个时钟，让所有寄存器稳定
        @(posedge clk);
        @(negedge clk);
        @(posedge clk);
        
        // =====================================================
        // 测试1：第1次有效测量 (300ms)
        // =====================================================
        $display("\n========== Test 1: First measurement ==========");
        valid = 1;
        current_time = 300;
        @(posedge clk);
        valid = 0;
        @(posedge clk);
        $display("Time=%0t, avg_value=%0d (expected: 300)", $time, avg_value);
        
        // =====================================================
        // 测试2：第2次有效测量 (400ms)
        // =====================================================
        $display("\n========== Test 2: Second measurement ==========");
        valid = 1;
        current_time = 400;
        @(posedge clk);
        valid = 0;
        @(posedge clk);
        $display("Time=%0t, avg_value=%0d (expected: 350)", $time, avg_value);
        
        // =====================================================
        // 测试3：第3次有效测量 (500ms)
        // =====================================================
        $display("\n========== Test 3: Third measurement ==========");
        valid = 1;
        current_time = 500;
        @(posedge clk);
        valid = 0;
        @(posedge clk);
        $display("Time=%0t, avg_value=%0d (expected: 400)", $time, avg_value);
        
        // =====================================================
        // 测试4：第4次有效测量 (600ms) - 应覆盖最早的300
        // =====================================================
        $display("\n========== Test 4: Fourth measurement (FIFO) ==========");
        valid = 1;
        current_time = 600;
        @(posedge clk);
        valid = 0;
        @(posedge clk);
        $display("Time=%0t, avg_value=%0d (expected: 500)", $time, avg_value);
        
        #50;
        $display("\n========== Simulation Finished ==========");
        $finish;
    end

    // 监控内部寄存器
    initial begin
        $monitor("At time %0t: valid=%b, current=%0d, avg=%0d, cnt=%0d, reg0=%0d, reg1=%0d, reg2=%0d",
                 $time, valid, current_time, avg_value, uut.cnt, 
                 uut.time_reg[0], uut.time_reg[1], uut.time_reg[2]);
    end

endmodule