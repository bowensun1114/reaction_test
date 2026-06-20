//反应时间测量(测试通过）
module measure_timer (
    input clk_1ms,
    input rst_n,
    input en,            // 使能计数（出现||||后）
    input clr,           // 清零（开始新测量）
    output reg [12:0] value  // 0~5000
);

    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            value <= 0;
        end else if (clr) begin
            value <= 0;
        end else if (en && value < 13'd8191) begin
            // 13位最大8191，让FSM判断是否超5000ms
            value <= value + 1;
        end
    end
endmodule