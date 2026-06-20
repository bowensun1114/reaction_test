// 消除机械按键抖动，输出单周期高脉冲(验证通过）
module debounce #(
    parameter DELAY_MS = 20   // 声明常量参数，20ms
)(
    input clk_1ms,          // 1ms时钟
    input rst_n,
    input key_in,
    output reg key_out       // 一个时钟周期的高脉冲
);

    reg [4:0] cnt;           // 0~31
    reg key_sync, key_prev;

    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 0;
            key_sync <= 1;
            key_prev <= 1;
            key_out <= 0;
        end else begin
            key_prev <= key_sync;
            key_sync <= key_in;     // 实际应同步到clk_1ms，这里简化
            if (key_sync != key_prev) begin
                cnt <= 0;
            end else if (cnt < DELAY_MS-1) begin
                cnt <= cnt + 1;
            end
            
            if (cnt == DELAY_MS-2 && key_sync == 0)  // 确认按下
                key_out <= 1;
            else
                key_out <= 0;
        end
    end
endmodule
