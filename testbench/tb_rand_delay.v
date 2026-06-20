`timescale 1ns / 1ps
//已测
module tb_rand_delay();

    reg clk_1ms;
    reg rst_n;
    reg en;
    wire timeout;

    rand_delay uut (
        .clk_1ms(clk_1ms),
        .rst_n(rst_n),
        .en(en),
        .timeout(timeout)
    );

    initial clk_1ms = 0;
    always #500 clk_1ms = ~clk_1ms;

    initial begin
        $dumpfile("rand_delay_wave.vcd");
        $dumpvars;
    end

    initial begin
        rst_n = 0; en = 0;
        #200 rst_n = 1;
        
        // 第一次使能
        #500 en = 1;
        wait(timeout);  // 等待延时结束
        #500 en = 0;
        
        // 第二次使能（应产生不同延时）
        #1000 en = 1;
        wait(timeout);
        #500 en = 0;
        
        #5000;
        $finish;
    end

    // 打印延时值
    always @(posedge timeout) begin
        $display("Timeout at time %t", $time);
    end

endmodule