# Makefile for Icarus Verilog simulation
# 用法: make tb_top (运行测试) | make wave (查看波形)

SIM_DIR  = icarus
WAVE_DIR = wave
SRC_DIR  = verilog
TB_DIR   = testbench
TB_FILE  = tb_top
TB       = tb_reaction_tester_top
SRC_FILES = $(SRC_DIR)/clk_div.v \
            $(SRC_DIR)/debounce.v \
            $(SRC_DIR)/rand_delay.v \
            $(SRC_DIR)/measure_timer.v \
            $(SRC_DIR)/avg_calc.v \
            $(SRC_DIR)/reaction_fsm.v \
            $(SRC_DIR)/power_on_reset.v \
            $(SRC_DIR)/display_driver.v \
            $(SRC_DIR)/sound_light.v \
            $(SRC_DIR)/reaction_tester_top.v

IVERILOG = iverilog
VVP      = vvp
VCD_FILE = $(WAVE_DIR)/$(TB_FILE)_wave.vcd

.PHONY: all sim wave clean

all: sim

# 编译 testbench
$(SIM_DIR)/$(TB).vvp: $(TB_DIR)/$(TB_FILE).v $(SRC_FILES)
	@mkdir -p $(SIM_DIR) $(WAVE_DIR)
	$(IVERILOG) -g2012 -o $@ -s $(TB) $(TB_DIR)/$(TB_FILE).v $(SRC_FILES)

# 运行仿真
sim: $(SIM_DIR)/$(TB).vvp
	$(VVP) $<

# 运行仿真并生成波形
wave: sim
	@if command -v gtkwave &> /dev/null; then \
		gtkwave $(VCD_FILE) & \
	else \
		echo "gtkwave not found, VCD saved to $(VCD_FILE)"; \
	fi

# 清理
clean:
	rm -f $(SIM_DIR)/$(TB).vvp $(VCD_FILE)