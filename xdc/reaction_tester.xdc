# reaction_tester.xdc - Basys 3 (XC7A35T-CPG236) constraints
# All pin assignments follow Digilent's official Basys-3-Master.xdc
# Revision: clean rewrite (no Chinese chars in XDC to avoid encoding edge cases)

# ============================================================
# Clock (100 MHz onboard oscillator, pin W5)
# ============================================================
create_clock -period 10.000 -name clk_100m [get_ports clk_100m]
set_property PACKAGE_PIN W5  [get_ports clk_100m]
set_property IOSTANDARD LVCMOS33 [get_ports clk_100m]

# ============================================================
# Reset & Buttons (active-low, external PULLUP)
# ============================================================
# BTNC: center button -> reset
set_property PACKAGE_PIN U18 [get_ports rst_n_ext]
set_property IOSTANDARD LVCMOS33 [get_ports rst_n_ext]

# BTNU: up button -> START
set_property PACKAGE_PIN T18 [get_ports start_key]
set_property IOSTANDARD LVCMOS33 [get_ports start_key]

# BTND: down button -> REACT
set_property PACKAGE_PIN U17 [get_ports react_key]
set_property IOSTANDARD LVCMOS33 [get_ports react_key]

# ============================================================
# 7-Segment Display (active-low, common cathode)
# RTL uses output [7:0] seg; seg[7] is used as DP
# Basys 3 official: seg[0..6] = CA..CG on W7..U7, dp on V7
# ============================================================
# Segment lines
set_property PACKAGE_PIN W7 [get_ports seg[0]]   ;# CA
set_property PACKAGE_PIN W6 [get_ports seg[1]]   ;# CB
set_property PACKAGE_PIN U8 [get_ports seg[2]]   ;# CC
set_property PACKAGE_PIN V8 [get_ports seg[3]]   ;# CD
set_property PACKAGE_PIN U5 [get_ports seg[4]]   ;# CE
set_property PACKAGE_PIN V5 [get_ports seg[5]]   ;# CF
set_property PACKAGE_PIN U7 [get_ports seg[6]]   ;# CG
set_property PACKAGE_PIN V7 [get_ports seg[7]]   ;# DP
# IOSTANDARD per-bit (avoids bus-form parsing issues)
set_property IOSTANDARD LVCMOS33 [get_ports seg[0]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[1]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[2]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[3]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[4]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[5]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[6]]
set_property IOSTANDARD LVCMOS33 [get_ports seg[7]]

# Anode lines (active-low)
set_property PACKAGE_PIN U2 [get_ports an[0]]
set_property PACKAGE_PIN U4 [get_ports an[1]]
set_property PACKAGE_PIN V4 [get_ports an[2]]
set_property PACKAGE_PIN W4 [get_ports an[3]]
set_property IOSTANDARD LVCMOS33 [get_ports an[0]]
set_property IOSTANDARD LVCMOS33 [get_ports an[1]]
set_property IOSTANDARD LVCMOS33 [get_ports an[2]]
set_property IOSTANDARD LVCMOS33 [get_ports an[3]]

# ============================================================
# LEDs (active-high, 3 used out of 16 available)
# led[0]=LD0, led[1]=LD1, led[2]=LD2
# ============================================================
set_property PACKAGE_PIN U16 [get_ports led[0]]   ;# LD0
set_property PACKAGE_PIN E19 [get_ports led[1]]   ;# LD1
set_property PACKAGE_PIN U19 [get_ports led[2]]   ;# LD2
set_property IOSTANDARD LVCMOS33 [get_ports led[0]]
set_property IOSTANDARD LVCMOS33 [get_ports led[1]]
set_property IOSTANDARD LVCMOS33 [get_ports led[2]]

# ============================================================
# Buzzer on Pmod JA pin 1 (top of connector)
# JA1 = J1, JA2 = L2, JA3 = J2, JA4 = G2
# ============================================================
set_property PACKAGE_PIN J1 [get_ports beep]
set_property IOSTANDARD LVCMOS33 [get_ports beep]

# ============================================================
# rand_timeout debug output on Pmod JB pin 1
# JB1 = A14, JB2 = A16, JB3 = B15, JB4 = B16
# ============================================================
set_property PACKAGE_PIN A14 [get_ports rand_timeout]
set_property IOSTANDARD LVCMOS33 [get_ports rand_timeout]

# ============================================================
# Default for unused pins
# ============================================================
set_property BITSTREAM.CONFIG.UNUSEDPIN Pulldown [current_design]
