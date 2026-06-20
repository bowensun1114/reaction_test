// 用移位寄存器计算近三次测量结果平均值
module avg_calc (
    input  clk,
    input  rst_n,
    input  valid,                     // 本次测试有效
    input  [12:0] current_time,       // 本次反应时间
    output reg [12:0] avg_value,       // 平均值
    output reg [1:0] cnt
);
    reg [12:0] time_reg [0:2];

    // 时序逻辑：初始化 + 移位存储
    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 0;
            // 初始化所有寄存器为0
            for (i = 0; i < 3; i = i + 1) begin
                time_reg[i] <= 0;
            end
        end else if (valid) begin
            time_reg[2] <= time_reg[1];
            time_reg[1] <= time_reg[0];
            time_reg[0] <= current_time;
            if (cnt < 3) cnt <= cnt + 1;
        end
    end

    // 组合逻辑：计算平均值
    always @(*) begin
        case (cnt)
            0: avg_value = 0;                             // 无有效测量
            1: avg_value = time_reg[0];                    // 仅1次
            2: avg_value = (time_reg[0] + time_reg[1]) / 2;  // 2次平均
            3: avg_value = (time_reg[0] + time_reg[1] + time_reg[2]) / 3;  // 3次平均
            default: avg_value = 0;
        endcase
    end
endmodule