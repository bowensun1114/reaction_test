`timescale 1ns / 1ps

module tb_beep_light();

    reg clk_1khz;
    reg rst_n;
    reg [2:0] state;
    reg valid;
    wire beep;
    wire [2:0] led;

    beep_light uut (
        .clk_1khz(clk_1khz),
        .rst_n(rst_n),
        .state(state),
        .valid(valid),
        .beep(beep),
        .led(led)
    );

    initial clk_1khz = 0;
    always #500 clk_1khz = ~clk_1khz;

    initial begin
        rst_n = 0; state = 0; valid = 0;
        #2 rst_n = 1;
        
        // 测试各个状态
        #100 state = 1;  // RAND_WAIT
        #100 state = 2;  // REACT_READY
        #100 state = 3;  // REACT_PRESS
        #100 state = 4; valid = 1;  // CHECK 有效
        #100 state = 4; valid = 0;  // CHECK 无效
        #100 state = 5;  // DISP_RESULT
        
        #200;
        $finish;
    end

endmodule