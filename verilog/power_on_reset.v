// power_on_reset.v - 上电复位 + 手动复位
// 上电时通过下降沿触发各模块复位
// 时序: 1(初始) -> 0(第一个时钟沿后) -> 计数100ms -> 1(保持)
module power_on_reset (
    input  clk,        // 任意时钟域，本模块使用全局时钟
    input  btn_n,      // 外部手动复位按键（低有效按钮）
    output wire rst_n    // 全局复位信号（低有效）
);
    reg [23:0] cnt = 24'd0;    // 计数器，初始化为 0 确保仿真正确
    reg rst_n_int = 1'b1;     // 上电默认为高，第一个时钟沿后被拉低

`ifdef SIMULATION
    localparam POR_CNT_MAX = 24'd1000;   // 仿真: 1000 clk ≈ 10µs (足够所有模块复位)
`else
    localparam POR_CNT_MAX = 24'd10_000_000;  // 实机: 100ms
`endif

    // 上电后先产生一个下降沿，让各模块复位逻辑 (negedge rst_n) 触发
    // 然后保持低 POR_CNT_MAX 个时钟周期，最后拉高释放
    always @(posedge clk or negedge btn_n) begin
        if (!btn_n) begin
            rst_n_int <= 1'b0;   // 按键按下，立即复位
            cnt       <= 24'd0;
        end else if (cnt < POR_CNT_MAX) begin
            cnt       <= cnt + 1'b1;
            rst_n_int <= 1'b0;   // 计数期间保持低
        end else begin
            cnt       <= cnt;
            rst_n_int <= 1'b1;   // 计数结束，释放
        end
    end

    assign rst_n = rst_n_int;

endmodule
