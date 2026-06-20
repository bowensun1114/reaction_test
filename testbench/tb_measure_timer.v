`timescale 1ns / 1ps
//已测
module tb_measure_timer();

    reg clk_1ms;
    reg rst_n;
    reg en;
    reg clr;
    wire [12:0] value;

    measure_timer uut (
        .clk_1ms(clk_1ms),
        .rst_n(rst_n),
        .en(en),
        .clr(clr),
        .value(value)
    );

    initial clk_1ms = 0;
    always #500 clk_1ms = ~clk_1ms;

    initial begin
        $dumpfile("measure_timer_wave.vcd");
        $dumpvars;
    end

    initial begin
        rst_n = 0; en = 0; clr = 0;
        #200 rst_n = 1;
        
        // 清零测试
        #100 clr = 1; #1000 clr = 0;
        
        // 计数测试
        en = 1;
        #10000;  // 10ms
        en = 0;
        
        // 再次清零
        #100 clr = 1; #1000 clr = 0;
        
        // 重新计数
        en = 1;
        #10000;   // 5ms
        en = 0;
        
        #20;
        $finish;
    end

endmodule