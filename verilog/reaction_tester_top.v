// reaction_tester_top.v - 人体反应测试仪顶层模块
module reaction_tester_top (
    input  clk_100m,
    input  rst_n_ext,    // 外部复位按键 (BTNC)
    input  start_key,
    input  react_key,
    output [7:0] seg,
    output [3:0] an,
    output beep,
    output [2:0] led,
    output rand_timeout   // 内部信号引出，供 testbench 观测
);

    // 内部信号
    wire rst_n;          // 全局复位（经过上电复位模块）
    wire en_1ms;
    // rand_timeout 是 output 端口，直接使用（内部已有 wire 声明）
    wire [12:0] meas_value;
    wire [12:0] avg_value;
    wire [1:0]  avg_cnt;
    wire rand_en, meas_en, meas_clr, valid_out;
    wire [12:0] valid_time;
    wire [2:0] disp_mode;
    wire [12:0] disp_value;
    wire disp_fail;
    wire [12:0] debug_state;

    // ========== 极性转换：Basys 3 按键高有效 → 内部低有效 ==========
    // Basys 3 按键按下=3.3V(高)，松开=0V(低)
    // 内部 RTL 各模块均假设按键按下=0(低)，因此需要反相
    wire rst_n_ext_n, start_key_n, react_key_n;
    assign rst_n_ext_n = ~rst_n_ext;
    assign start_key_n = ~start_key;
    assign react_key_n = ~react_key;

    // ========== 启动锁定：屏蔽上电/复位后的虚假按键脉冲 ==========
    // 上电后 rst_n 释放瞬间，按键引脚电平可能不稳定，导致 debounce
    // 输出一个假的脉冲。启动锁定计数约 200ms 后释放，期间屏蔽按键。
    reg [7:0] startup_cnt;     // 0~255 计数
    wire startup_ready;
    always @(posedge en_1ms or negedge rst_n) begin
        if (!rst_n) begin
            startup_cnt <= 8'd0;
        end else if (startup_cnt < 8'd200) begin
            startup_cnt <= startup_cnt + 1'b1;
        end
    end
    assign startup_ready = (startup_cnt >= 8'd200);

    // ========== 全局复位（异步上电复位 + 手动复位）==========
    wire por_rst_n;
    power_on_reset u_por (
        .clk(clk_100m),
        .btn_n(rst_n_ext_n),   // 已反相：按下=0，松开=1
        .rst_n(por_rst_n)
    );
    assign rst_n = por_rst_n;

    // ========== 时钟分频 ==========
    // Basys3 板载 100MHz 晶振，分频至 1kHz (周期 1ms)
`ifdef SIMULATION
    clk_div #(.DIV(100 - 1)) u_clk_div (    // 仿真加速: 100 cycles = 1µs
`else
    clk_div #(.DIV(100000 - 1)) u_clk_div (  // 实机: 100000 cycles = 1ms
`endif
        .clk_100m(clk_100m),
        .rst_n(rst_n),           // 连接全局复位信号，确保仿真和综合一致
        .en_1ms(en_1ms)
    );
    
    // ========== 按键消抖 ==========
    wire start_pulse_raw, react_pulse_raw;
    debounce #(.DELAY_MS(20)) u_deb_start (
        .clk_1ms(en_1ms),
        .rst_n(rst_n),
        .key_in(start_key_n),     // 已反相：按下=0，松开=1
        .key_out(start_pulse_raw)
    );

    debounce #(.DELAY_MS(20)) u_deb_react (
        .clk_1ms(en_1ms),
        .rst_n(rst_n),
        .key_in(react_key_n),     // 已反相：按下=0，松开=1
        .key_out(react_pulse_raw)
    );

    // 启动锁定：startup_ready 为低时屏蔽按键脉冲
    wire start_pulse, react_pulse;
    assign start_pulse = start_pulse_raw & startup_ready;
    assign react_pulse = react_pulse_raw & startup_ready;
    
    // ========== 随机延时 ==========
    rand_delay u_rand_delay (
        .clk_1ms(en_1ms),
        .rst_n(rst_n),
        .en(rand_en),
        .timeout(rand_timeout)
    );
    // rand_timeout 作为输出，供 testbench 同步（直接使用内部信号）
    
    // ========== 测量计时器 ==========
    measure_timer u_measure_timer (
        .clk_1ms(en_1ms),
        .rst_n(rst_n),
        .en(meas_en),
        .clr(meas_clr),
        .value(meas_value)
    );
    
    // ========== 平均值计算 ==========
    avg_calc u_avg_calc (
        .clk(en_1ms),
        .rst_n(rst_n),
        .valid(valid_out),
        .current_time(valid_time),
        .avg_value(avg_value),
        .cnt(avg_cnt)
    );
    
    // ========== 主状态机 ==========
    reaction_fsm u_fsm (
        .clk_1ms(en_1ms),
        .rst_n(rst_n),
        .start_pulse(start_pulse),
        .react_pulse(react_pulse),
        .rand_timeout(rand_timeout),
        .meas_value(meas_value),
        .avg_value(avg_value),
        .avg_cnt(avg_cnt),
        .rand_en(rand_en),
        .meas_en(meas_en),
        .meas_clr(meas_clr),
        .valid_out(valid_out),
        .valid_time(valid_time),
        .disp_mode(disp_mode),
        .disp_value(disp_value),
        .disp_fail(disp_fail),
        .debug_state(debug_state)
    );
    
    // ========== 显示处理 ==========
    wire [3:0] bcd0, bcd1, bcd2, bcd3;
    wire [3:0] thou, hund, tens, ones;
    reg [15:0] bcd_concat;

    assign thou = disp_value / 1000;
    assign hund = (disp_value % 1000) / 100;
    assign tens = (disp_value % 100) / 10;
    assign ones = disp_value % 10;
    
    always @(*) begin
        case (disp_mode)
            3'd0: bcd_concat = {4'hA, 4'hA, 4'hA, 4'hA};  // "----"（IDLE/等待）
            3'd1: bcd_concat = {4'hA, 4'hA, 4'hA, 4'hA};  // "----"（随机等待中）
            3'd2: bcd_concat = {4'hB, 4'hB, 4'hB, 4'hB};  // "||||"（反应就绪）
            3'd3: begin
                if (disp_fail) bcd_concat = {4'hC, 4'hD, 4'hE, 4'hF};  // "FaiL"
                else bcd_concat = {thou, hund, tens, ones};
            end
            3'd4: bcd_concat = {thou, hund, tens, ones};   // 平均值
            default: bcd_concat = {4'hA, 4'hA, 4'hA, 4'hA};
        endcase
    end

    assign {bcd3, bcd2, bcd1, bcd0} = bcd_concat;
    
    wire [7:0] seg0, seg1, seg2, seg3;
    bcd_to_7seg u_seg0 (.bcd(bcd0), .seg(seg0));
    bcd_to_7seg u_seg1 (.bcd(bcd1), .seg(seg1));
    bcd_to_7seg u_seg2 (.bcd(bcd2), .seg(seg2));
    bcd_to_7seg u_seg3 (.bcd(bcd3), .seg(seg3));
    
    display_driver u_display (
        .clk_1ms(en_1ms),
        .rst_n(rst_n),
        .data0(seg0),
        .data1(seg1),
        .data2(seg2),
        .data3(seg3),
        .seg(seg),
        .an(an)
    );
    
    // ========== 音效灯光 ==========
    // 注：beep_light期望clk_1khz，但en_1ms是1ms使能脉冲
    // 两者时序特性相近，均可驱动
    beep_light u_beep_light (
        .clk_1khz(en_1ms),
        .rst_n(rst_n),
        .state(debug_state[2:0]),
        .valid(valid_out),
        .beep(beep),
        .led(led)
    );

endmodule