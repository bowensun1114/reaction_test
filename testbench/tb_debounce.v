`timescale 1ns / 1ps
//已测
module tb_debounce();

    reg clk_1ms;
    reg rst_n;
    reg key_in;
    wire key_out;

    debounce #(.DELAY_MS(5)) uut (  // 仿真用5ms，加快速度
        .clk_1ms(clk_1ms),
        .rst_n(rst_n),
        .key_in(key_in),
        .key_out(key_out)
    );

    // 1ms时钟
    initial clk_1ms = 0;
    always #500 clk_1ms = ~clk_1ms;  // 1ms周期

    initial begin
        $dumpfile("debounce_wave.vcd");
        $dumpvars;
    end

    initial begin
        rst_n = 0; key_in = 1;
        #2000 rst_n = 1;
        
        // 模拟抖动按下（5ms内多次跳变）
        #1000 key_in = 0;  #2000 key_in = 1; #2000 key_in = 0; 
        #2000 key_in = 1; #2000 key_in = 0; #2000 key_in = 1;
        #1000 key_in = 0;  // 稳定低电平
        
        #6000;  // 超过5ms消抖时间
        
        // 模拟释放抖动
        key_in = 1; #2000 key_in = 0; #2000 key_in = 1; #2000 key_in = 0;
        #1000 key_in = 1;
        
        #5000;
        $finish;
    end

endmodule