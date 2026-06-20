# CLAUDE.md

本文档为 Claude Code (claude.ai/code) 在本项目中工作时提供指导。

## 项目概述

基于 FPGA 的人体反应时间测试仪，采用 Verilog 实现。使用 4 位数码管显示，测量反应时间（毫秒为单位，范围 100–5000ms），并计算最近 3 次测量的滚动平均值。目标开发板时钟：50MHz。

## 开发命令

### 使用 Icarus Verilog 进行仿真

```bash
# 编译测试bench并运行
iverilog -o icarus/tb_<name>.vvp testbench/tb_<name>.v verilog/*.v
vvp icarus/tb_<name>.vvp
# 查看波形（如果安装了GTKWave）
gtkwave wave/<name>_wave.vcd <name>_wave.view &
```

每个测试bench都在 `icarus/` 目录下有预编译的 `.vvp` 文件，在 `wave/` 目录下有对应的 `.vcd` 波形文件和 `.view` 视图文件。

### 使用 Yosys 综合

```bash
# 综合模块并保存JSON网表
yosys -s netlist/<module>.ys
```

已有的综合脚本和网表文件位于 `netlist/` 目录（debounce、display_driver）。

## 代码架构

### 模块层次

```
reaction_tester_top          # 顶层模块，连接各子模块
├── clk_div                # 50MHz → 1ms脉冲 (en_1ms)
├── debounce ×2            # START 和 REACT 按键消抖
├── rand_delay             # LFSR伪随机延时 (500–5000ms)
├── measure_timer          # 毫秒计数器
├── avg_calc               # 移位寄存器计算最近3次平均值
├── reaction_fsm           # 主状态机 (IDLE → RAND_WAIT → REACT_READY → …)
├── bcd_to_7seg ×4         # BCD码转七段码 (data0–data3)
├── display_driver         # 4位数码管动态扫描
└── beep_light             # 测试过程中的音效和灯光反馈
```

### 关键设计决策

- **所有时序都基于 `en_1ms`（clk_div产生的1ms脉冲）**。1ms时钟域简化了消抖、计时器和状态机的步进粒度。

- **消抖模块输出单周期高脉冲**，而不是电平信号。这作为边沿触发事件供 `reaction_fsm` 消费。

- **随机延时使用16位LFSR**（多项式 `x^16 + x^14 + x^13 + x^11 + 1`），种子设为 `0xACE1`。代码仅在每次使能的第一周期锁定 `target_cnt`，确保同一随机值在整个等待期间保持不变。

- **`reaction_fsm` 负责所有控制输出**（`rand_en`、`meas_en`、`meas_clr`、`valid_out`、`disp_*`）。其他模块都是纯被动从属。

- **显示模式编码**：`disp_mode=0` 显示 "----"，`disp_mode=1` 显示 "||||"，`disp_mode=2` 显示测量结果（或失败时显示 "FaiL"），`disp_mode=3` 显示平均值。

- **失败显示**：`{4'hC, 4'hD, 4'hE, 4'hF}` 在共阴极数码管上显示 "FaiL"（C=11001111，D=10101111，E=10011111，F=10001111，假设段选低有效）。

### 文件位置

| 路径 | 用途 |
|---|---|
| `verilog/*.v` | RTL 源码模块 |
| `testbench/tb_*.v` | 测试激励源文件 |
| `icarus/*.vvp` | 已编译的 Icarus 仿真可执行文件 |
| `wave/*.vcd` / `.view` | 波形转储文件 + GTKWave 视图状态 |
| `netlist/*.ys` / `.json` | Yosys 综合脚本和输出网表 |