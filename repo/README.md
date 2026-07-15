# Basys3 VGA Scope with External 3-Bit ADC

This repository contains the curated source set for a Basys3 FPGA waveform
display driven by an external sample-and-hold, reference multiplexer, and
comparator. The FPGA performs a three-step SAR-style conversion, detects a
waveform trigger, captures samples, and renders the result over 640x480 VGA.

## Repository layout

- `src/top_main.vhd` - active top-level design
- `src/top_adc.vhd` - SAR conversion controller and trigger FSM
- `src/vga_adc_scope_3bits.vhd` - triggered capture buffer and VGA renderer
- `constraints/basys3.xdc` - active Basys3 pin and clock constraints
- `ip/clk_wiz_0/clk_wiz_0.xci` - 100 MHz to 25 MHz Clocking Wizard definition
- `analog/` - LTspice schematic and the two MOSFET model files it references
- `build_bitstream.tcl` - creates a clean Vivado project and runs through bitgen

The recovery copies, disabled HDL prototypes, stale simulation testbench, and
generated Vivado/LTspice outputs are intentionally excluded from this tree.

## Build

From this directory, start Vivado in batch/Tcl mode:

```bash
vivado -mode batch -source build_bitstream.tcl
```

The Clocking Wizard was authored with Vivado 2023.2 and the Digilent Basys3
board definition. Use that tool/board combination to regenerate the IP. The Tcl
script stops with a clear error if a newer installation reports the XCI as
locked; do not upgrade the IP blindly without reviewing the resulting clock
configuration.

Generated projects, reports, and the bitstream are written below `build/`,
which is intentionally ignored by Git.

## Current verification status

The recovered source trio has been synthesized, implemented, routed, and used
to generate a bitstream with Vivado 2025.2 using the preserved 2023.2 clock-IP
checkpoint. Bitgen completed with zero errors.

Timing is not closed: the last routed result reported WNS `-2.845 ns` and TNS
`-30.963 ns`. The main cleanup is replacing the internally generated `dclk`
domain in `top_adc.vhd` with a clock-enable design in the 100 MHz domain (or
constraining that generated clock correctly). Do not describe the current
design as timing-clean.

## Hardware interface

- `clk_100_in`: Basys3 100 MHz clock
- `din`: comparator decision input
- `hold`: external sample-and-hold control
- `sel[2:0]`: external reference-MUX selection
- `led_out[2:0]`: current ADC code
- `VGA_HS`, `VGA_VS`, `VGA_R/G/B`: VGA output
