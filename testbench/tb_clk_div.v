`timescale 1ns/1ps
//已测
module tb_clk_div();
    reg clk_50m = 0;
    reg rst_n;
    wire en_1ms;
    
    always #10 clk_50m = ~clk_50m;  // 20ns周期 = 50MHz
    
    clk_div uut (
        .clk_50m(clk_50m),
        .rst_n(rst_n),
        .en_1ms(en_1ms)
    );

    initial begin
        $dumpfile("clk_div_wave.vcd");
        $dumpvars;
    end
    
    initial begin
        rst_n = 0;
        #100;
        rst_n = 1;
        #(50000*20);  // 仿真1ms多
        $finish;
    end
endmodule