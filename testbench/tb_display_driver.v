`timescale 1ns / 1ps
//已测
module tb_display_driver();

    reg clk_1ms;
    reg rst_n;
    reg [7:0] data0, data1, data2, data3;
    wire [7:0] seg;
    wire [3:0] an;

    display_driver uut (
        .clk_1ms(clk_1ms),
        .rst_n(rst_n),
        .data0(data0),
        .data1(data1),
        .data2(data2),
        .data3(data3),
        .seg(seg),
        .an(an)
    );

    initial clk_1ms = 0;
    always #500 clk_1ms = ~clk_1ms;  // 1kHz

    initial begin
        $dumpfile("display_driver_wave.vcd");
        $dumpvars;
    end

    initial begin
        rst_n = 0;
        data0 = 8'hC0;  // 0
        data1 = 8'hF9;  // 1
        data2 = 8'hA4;  // 2
        data3 = 8'hB0;  // 3
        #20 rst_n = 1;
        
        #20000;  // 观察5个扫描周期
        $finish;
    end

endmodule