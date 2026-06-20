// sound_light.v - 音效灯光模块
module beep_light (
    input  clk_1khz,          // 1kHz基准
    input  rst_n,
    input  [2:0] state,       // 主状态机状态
    input  valid,             // 测试有效标志
    output reg beep,          // 蜂鸣器输出
    output reg [2:0] led      // 3个LED
);

    reg [9:0] pwm_cnt;

    always @(posedge clk_1khz or negedge rst_n) begin
        if (!rst_n) begin
            beep <= 0;
            led <= 0;
            pwm_cnt <= 0;
        end else begin
            // 默认
            beep <= 0;

            case (state)
                3'd0: begin // IDLE: 全灭，等待用户按START
                    led <= 3'b000;
                end
                3'd1: begin // RAND_WAIT: 仅LD1闪烁 2Hz
                    if (pwm_cnt < 250) led <= 3'b010;
                    else led <= 3'b000;
                end
                3'd2: begin // REACT_READY: LD2亮 + 蜂鸣器短鸣（提示可以按键了）
                    led <= 3'b100;
                    if (pwm_cnt < 10) beep <= 1;  // 10ms蜂鸣
                end
                3'd3: begin // REACT_PRESS: 按键反馈蜂鸣
                    led <= 3'b111;
                    if (pwm_cnt < 5) beep <= 1;
                end
                3'd4: begin // CHECK:
                    if (valid) led <= 3'b100;  // 有效=绿灯(LD2)
                    else led <= 3'b001;        // 无效=红灯(LD0)
                end
                3'd5: begin // DISP_RESULT: LD2常亮（表示显示结果中）
                    led <= 3'b100;
                end
                3'd6: begin // DISP_AVG: LD0+LD1亮（表示显示平均值中）
                    led <= 3'b011;
                end
                default: led <= 3'b000;
            endcase

            // PWM计数器（用于闪烁和短鸣）
            if (pwm_cnt < 999) pwm_cnt <= pwm_cnt + 1;
            else pwm_cnt <= 0;
        end
    end
endmodule
