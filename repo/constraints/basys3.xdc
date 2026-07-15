##========================================================
## Basys3 Constraints for entity: top_main
##========================================================

##--------------------------
## 100 MHz system clock
##--------------------------
set_property PACKAGE_PIN W5 [get_ports clk_100_in]
set_property IOSTANDARD LVCMOS33 [get_ports clk_100_in]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk_100_in]


##--------------------------
## VGA output (Basys3)
##--------------------------
## VGA RED
set_property PACKAGE_PIN G19 [get_ports {VGA_R[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_R[0]}]
set_property PACKAGE_PIN H19 [get_ports {VGA_R[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_R[1]}]
set_property PACKAGE_PIN J19 [get_ports {VGA_R[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_R[2]}]
set_property PACKAGE_PIN N19 [get_ports {VGA_R[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_R[3]}]

## VGA GREEN
set_property PACKAGE_PIN J17 [get_ports {VGA_G[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_G[0]}]
set_property PACKAGE_PIN H17 [get_ports {VGA_G[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_G[1]}]
set_property PACKAGE_PIN G17 [get_ports {VGA_G[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_G[2]}]
set_property PACKAGE_PIN D17 [get_ports {VGA_G[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_G[3]}]

## VGA BLUE
set_property PACKAGE_PIN N18 [get_ports {VGA_B[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_B[0]}]
set_property PACKAGE_PIN L18 [get_ports {VGA_B[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_B[1]}]
set_property PACKAGE_PIN K18 [get_ports {VGA_B[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_B[2]}]
set_property PACKAGE_PIN J18 [get_ports {VGA_B[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {VGA_B[3]}]

## VGA HS / VS
set_property PACKAGE_PIN P19 [get_ports VGA_HS]
set_property IOSTANDARD LVCMOS33 [get_ports VGA_HS]
set_property PACKAGE_PIN R19 [get_ports VGA_VS]
set_property IOSTANDARD LVCMOS33 [get_ports VGA_VS]


##--------------------------
## Debug LEDs (optional)
##--------------------------
set_property PACKAGE_PIN U16 [get_ports {led_out[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led_out[0]}]
set_property PACKAGE_PIN E19 [get_ports {led_out[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led_out[1]}]
set_property PACKAGE_PIN U19 [get_ports {led_out[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led_out[2]}]





##--------------------------
## SAR control outputs (temporary mapping to PMOD JB)
## JB1..JB4 are easy headers for scope/probing
##--------------------------
## sel[0..2]
set_property PACKAGE_PIN A14 [get_ports {sel[0]}]   ;# JB1
set_property IOSTANDARD LVCMOS33 [get_ports {sel[0]}]

set_property PACKAGE_PIN A16 [get_ports {sel[1]}]   ;# JB2
set_property IOSTANDARD LVCMOS33 [get_ports {sel[1]}]

set_property PACKAGE_PIN B15 [get_ports {sel[2]}]   ;# JB3
set_property IOSTANDARD LVCMOS33 [get_ports {sel[2]}]

## hold
set_property PACKAGE_PIN B16 [get_ports hold]       ;# JB4
set_property IOSTANDARD LVCMOS33 [get_ports hold]

##Sch name = JC1
set_property PACKAGE_PIN K17 [get_ports din]
	set_property IOSTANDARD LVCMOS33 [get_ports din]
