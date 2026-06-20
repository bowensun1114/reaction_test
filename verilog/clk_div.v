//分频产生周期为1ms的时钟信号
//采用复位信号，确保仿真和实际电路的一致性
//Basys3: 100MHz -> DIV=100000-1 (1kHz)
module clk_div #(
    parameter DIV = 100000 - 1  // 可配置分频系数
)(
    input clk_100m,         
    input rst_n,           // 增加复位
    output reg en_1ms
);

    reg [16:0] cnt;

    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 17'd0;
            en_1ms <= 1'b0;
        end else if (cnt == DIV) begin
            cnt <= 17'd0;
            en_1ms <= 1'b1;
        end else begin
            cnt <= cnt + 17'd1;
            en_1ms <= 1'b0;
        end
    end
endmodule