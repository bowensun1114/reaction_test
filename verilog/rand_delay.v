//随机等待时间生成(测试通过）
//使用16位LFSR生成伪随机数，并在空闲时持续运行，
//将用户按下START的时机引入随机源，提高上板随机性。
module rand_delay (
    input clk_1ms,
    input rst_n,
    input en,                // 使能随机计数
    output reg timeout       // 延时结束
);

    reg [15:0] lfsr;         // 伪随机数
    reg [12:0] target_cnt;   // 500~5000 范围需13位(最大8191)
    reg [12:0] cur_cnt;

    // LFSR (x^16 + x^14 + x^13 + x^11 + 1)
    // 空闲时也持续运行，使START按下时刻影响随机状态
    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            lfsr <= 16'hACE1;   // 初始种子
        end else begin
            lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};
        end
    end

    // 生成随机目标值 (500~5000)
    // 保持原有低资源策略：仅当LFSR值落在范围内时锁定，否则保持上次有效值。
    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            target_cnt <= 500;
        end else if (en && (cur_cnt == 0)) begin
            if (lfsr[12:0] >= 500 && lfsr[12:0] <= 5000)
                target_cnt <= lfsr[12:0];
            else
                target_cnt <= target_cnt;
        end
    end

    // 延时计数器
    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            cur_cnt <= 0;
            timeout <= 0;
        end else if (!en) begin
            cur_cnt <= 0;
            timeout <= 0;
        end else if (cur_cnt < target_cnt) begin
            cur_cnt <= cur_cnt + 1;
            timeout <= 0;
        end else begin
            timeout <= 1;
        end
    end
endmodule
