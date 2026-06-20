// reaction_fsm.v - 人体反应测试仪主状态机
module reaction_fsm (
    input  clk_1ms,           // 1ms时钟脉冲
    input  rst_n,
    input  start_pulse,       // START按键去抖后脉冲
    input  react_pulse,       // REACT按键去抖后脉冲
    input  rand_timeout,      // 随机延时结束信号
    input  [12:0] meas_value, // 当前测量的反应时间
    input  [12:0] avg_value,  // 最近三次平均值
    input  [1:0]  avg_cnt,    // 有效测量次数（来自avg_calc）

    // 控制输出
    output reg rand_en,        // 随机延时模块使能
    output reg meas_en,        // 测量计时器使能
    output reg meas_clr,       // 测量计时器清零
    output reg valid_out,      // 有效测量标志（给avg_calc）
    output reg [12:0] valid_time, // 锁存后的有效测量值（给avg_calc）

    // 显示输出
    output reg [2:0] disp_mode, // 0:IDLE空白, 1:随机等待"----", 2:反应就绪"||||", 3:显示结果, 4:显示平均
    output reg [12:0] disp_value, // 要显示的时间值
    output reg disp_fail,       // 显示FAIL标志
    output wire [12:0] debug_state // 调试用
);

    // 状态编码
    localparam IDLE         = 4'd0;
    localparam RAND_WAIT    = 4'd1;
    localparam REACT_READY  = 4'd2;
    localparam REACT_PRESS  = 4'd3;
    localparam CHECK        = 4'd4;
    localparam DISP_RESULT  = 4'd5;
    localparam DISP_AVG     = 4'd6;

    reg [3:0] state, next_state;
    reg [12:0] current_time;  // 保存本次测量时间

    // 时序逻辑：状态转移
    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // 组合逻辑：下一状态
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if (start_pulse)
                    next_state = RAND_WAIT;
            end

            RAND_WAIT: begin
                if (rand_timeout)
                    next_state = REACT_READY;
            end

            REACT_READY: begin
                if (react_pulse)
                    next_state = REACT_PRESS;
            end

            REACT_PRESS: begin
                next_state = CHECK;
            end

            CHECK: begin
                next_state = DISP_RESULT;
            end

            DISP_RESULT: begin
                if (start_pulse)
                    next_state = DISP_AVG;
            end

            DISP_AVG: begin
                if (start_pulse)
                    next_state = RAND_WAIT;  // 直接重新开始测试
            end

            default: next_state = IDLE;
        endcase
    end

    // 时序逻辑：控制信号和数据显示
    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            rand_en <= 1'b0;
            meas_en <= 1'b0;
            meas_clr <= 1'b0;
            valid_out <= 1'b0;
            valid_time <= 13'd0;
            disp_mode <= 3'd0;
            disp_value <= 13'd0;
            disp_fail <= 1'b0;
            current_time <= 13'd0;
        end else begin
            // 默认值（清零所有单周期信号）
            rand_en <= 1'b0;
            meas_en <= 1'b0;
            meas_clr <= 1'b0;
            valid_out <= 1'b0;

            case (state)
                IDLE: begin
                    disp_mode <= 3'd0;      // 空白
                    disp_fail <= 1'b0;
                    meas_clr <= 1'b1;       // 清零计时器
                end

                RAND_WAIT: begin
                    disp_mode <= 3'd1;      // 显示 "----"
                    rand_en <= 1'b1;        // 启动随机延时
                    meas_clr <= 1'b1;       // 保持清零
                end

                REACT_READY: begin
                    disp_mode <= 3'd2;      // 显示 "||||"
                    meas_en <= 1'b1;        // 开始计时
                end

                REACT_PRESS: begin
                    disp_mode <= 3'd2;
                    meas_en <= 1'b0;        // 停止计时
                    current_time <= meas_value; // 保存当前时间
                end

                CHECK: begin
                    // 判断反应时间有效性：100ms ~ 5000ms
                    if (current_time >= 100 && current_time <= 5000) begin
                        valid_out <= 1'b1;       // 通知avg_calc保存
                        valid_time <= current_time; // 保存与显示一致的锁存值
                        disp_fail <= 1'b0;
                        disp_value <= current_time;
                    end else begin
                        valid_out <= 1'b0;
                        disp_fail <= 1'b1;
                        disp_value <= 13'd0;
                    end
                    disp_mode <= 3'd3;      // 结果显示模式
                end

                DISP_RESULT: begin
                    disp_mode <= 3'd3;
                    if (!disp_fail) begin
                        disp_value <= current_time;
                    end
                end

                DISP_AVG: begin
                    disp_mode <= 3'd4;      // 显示平均值
                    disp_fail <= 1'b0;
                    if (avg_cnt == 0)
                        disp_value <= 13'd0;
                    else
                        disp_value <= avg_value;
                end

                default: ;
            endcase
        end
    end

    // 调试输出
    assign debug_state = {1'b0, state};

endmodule