# ----------------------------------------------------------------------------
# Real Digital Boolean Board - Camera to HDMI Pipeline COMPLETE
# ----------------------------------------------------------------------------

# 1. The 100 MHz On-Board Clock
set_property -dict {PACKAGE_PIN F14 IOSTANDARD LVCMOS33} [get_ports {clk_100mhz}]

# 2. Debug LEDs (LD0 = Init, LD1 = VSYNC, LD2 = RAM Save Success)
set_property -dict {PACKAGE_PIN G1 IOSTANDARD LVCMOS33} [get_ports {led_init_done}]
set_property -dict {PACKAGE_PIN G2 IOSTANDARD LVCMOS33} [get_ports {led_vsync_blink}]
set_property -dict {PACKAGE_PIN F1 IOSTANDARD LVCMOS33} [get_ports {led_capture_success}]

# 3. PMODA (Control & Sync Signals - BOTTOM HALF)
# -- Top Row --
set_property -dict {PACKAGE_PIN B13 IOSTANDARD LVCMOS33} [get_ports {cam_xclk}]  ; # Pin 1
set_property -dict {PACKAGE_PIN A13 IOSTANDARD LVCMOS33} [get_ports {cam_vsync}] ; # Pin 2
set_property -dict {PACKAGE_PIN B14 IOSTANDARD LVCMOS33} [get_ports {cam_pwdn}]  ; # Pin 3
set_property -dict {PACKAGE_PIN A14 IOSTANDARD LVCMOS33} [get_ports {cam_reset}] ; # Pin 4
# -- Bottom Row --
# INTEGRATED I2C PULL-UPS TO PREVENT FLOATING BUS LINES
set_property -dict {PACKAGE_PIN E12 IOSTANDARD LVCMOS33 PULLUP TRUE} [get_ports {i2c_scl}]   ; # Pin 7
set_property -dict {PACKAGE_PIN D12 IOSTANDARD LVCMOS33 PULLUP TRUE} [get_ports {i2c_sda}]   ; # Pin 8
set_property -dict {PACKAGE_PIN C13 IOSTANDARD LVCMOS33} [get_ports {cam_pclk}]  ; # Pin 9
set_property -dict {PACKAGE_PIN C14 IOSTANDARD LVCMOS33} [get_ports {cam_href}]  ; # Pin 10

# 4. PMODB (Pixel Data Bus D7-D0 - TOP HALF)
# -- Top Row --
set_property -dict {PACKAGE_PIN B15 IOSTANDARD LVCMOS33} [get_ports {cam_d[7]}]  ; # Pin 1
set_property -dict {PACKAGE_PIN A15 IOSTANDARD LVCMOS33} [get_ports {cam_d[6]}]  ; # Pin 2
set_property -dict {PACKAGE_PIN B16 IOSTANDARD LVCMOS33} [get_ports {cam_d[5]}]  ; # Pin 3
set_property -dict {PACKAGE_PIN A16 IOSTANDARD LVCMOS33} [get_ports {cam_d[4]}]  ; # Pin 4
# -- Bottom Row --
set_property -dict {PACKAGE_PIN B17 IOSTANDARD LVCMOS33} [get_ports {cam_d[3]}]  ; # Pin 7
set_property -dict {PACKAGE_PIN A17 IOSTANDARD LVCMOS33} [get_ports {cam_d[2]}]  ; # Pin 8
set_property -dict {PACKAGE_PIN C17 IOSTANDARD LVCMOS33} [get_ports {cam_d[1]}]  ; # Pin 9
set_property -dict {PACKAGE_PIN B18 IOSTANDARD LVCMOS33} [get_ports {cam_d[0]}]  ; # Pin 10

# 5. HDMI OUTPUT PINS (Connected to external TMDS encoder IP)
set_property -dict { PACKAGE_PIN T14 IOSTANDARD TMDS_33 } [get_ports {hdmi_clk_n}]
set_property -dict { PACKAGE_PIN R14 IOSTANDARD TMDS_33 } [get_ports {hdmi_clk_p}]
set_property -dict { PACKAGE_PIN T15 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_n[0]}]
set_property -dict { PACKAGE_PIN R17 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_n[1]}]
set_property -dict { PACKAGE_PIN P16 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_n[2]}]
set_property -dict { PACKAGE_PIN R15 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_p[0]}]
set_property -dict { PACKAGE_PIN R16 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_p[1]}]
set_property -dict { PACKAGE_PIN N15 IOSTANDARD TMDS_33 } [get_ports {hdmi_tx_p[2]}]

# 6. Physical Camera Reboot Button
set_property -dict {PACKAGE_PIN J2 IOSTANDARD LVCMOS33} [get_ports {btn0}]

# ----------------------------------------------------------------------------
# Critical Timing Constraints & Clock Domain Crossing (CDC)
# ----------------------------------------------------------------------------

# 1. Define the 100 MHz Internal System Clock
create_clock -period 10.000 -name sys_clk_pin -waveform {0.000 5.000} -add [get_ports clk_100mhz]

# 2. Define the 24 MHz External Camera Pixel Clock (~41.66 ns period)
create_clock -period 41.667 -name cam_pclk_pin -waveform {0.000 20.833} -add [get_ports cam_pclk]

# 3. Declare the Camera Clock and System Clocks as Asynchronous 
# (This tells Vivado it is safe to cross data through the Dual-Port RAM without timing failure)
set_clock_groups -name async_cam_sys -asynchronous -group [get_clocks cam_pclk_pin] -group [get_clocks -include_generated_clocks sys_clk_pin]

# 4. Bypass routing errors for Pmod clocks coming in on standard IO pins
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets cam_vsync_IBUF]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets cam_pclk_IBUF]

# Hardware Switches for Debug Mode Control
set_property -dict {PACKAGE_PIN V2 IOSTANDARD LVCMOS33} [get_ports {sw[0]}]
set_property -dict {PACKAGE_PIN U2 IOSTANDARD LVCMOS33} [get_ports {sw[1]}]