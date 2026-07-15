# Create and build the curated ECD_PROJE source tree.
# Run from any directory with:
#   vivado -mode batch -source /path/to/repo/build_bitstream.tcl

set root [file normalize [file dirname [info script]]]
set build_root [file join $root build]
set project_dir [file join $build_root vivado]
set artifact_dir [file join $build_root artifacts]

proc require_complete {run_name} {
  set status [get_property STATUS [get_runs $run_name]]
  puts "ECD_RUN_STATUS $run_name {$status}"
  if {![string match {*Complete*} $status]} {
    error "$run_name did not complete successfully: $status"
  }
}

file delete -force $project_dir
file mkdir $project_dir $artifact_dir

create_project ECD_PROJE $project_dir -part xc7a35tcpg236-1
set_property target_language VHDL [current_project]
set_property simulator_language VHDL [current_project]
set_property default_lib xil_defaultlib [current_project]

set basys3_board digilentinc.com:basys3:part0:1.2
if {[llength [get_board_parts -quiet $basys3_board]] == 1} {
  set_property board_part $basys3_board [current_project]
} else {
  puts "WARNING: Digilent Basys3 board files are not installed; using the explicit FPGA part and XDC."
}

add_files -norecurse [list \
  [file join $root src top_adc.vhd] \
  [file join $root src vga_adc_scope_3bits.vhd] \
  [file join $root src top_main.vhd]]
add_files -fileset constrs_1 -norecurse [file join $root constraints basys3.xdc]
add_files -norecurse [file join $root ip clk_wiz_0 clk_wiz_0.xci]

set_property top top_main [get_filesets sources_1]
update_compile_order -fileset sources_1

set clock_ip [get_ips -quiet clk_wiz_0]
if {[llength $clock_ip] != 1} {
  error "Expected one clk_wiz_0 IP instance, found: $clock_ip"
}
if {[get_property IS_LOCKED $clock_ip]} {
  error "clk_wiz_0 is locked. Use Vivado 2023.2 with the Digilent Basys3 board files, or deliberately review and regenerate the IP before building."
}

generate_target all $clock_ip
create_ip_run $clock_ip
set ip_run [get_runs -quiet clk_wiz_0_synth_1]
if {[llength $ip_run] == 1 && ![string match {*Complete*} [get_property STATUS $ip_run]]} {
  launch_runs $ip_run -jobs 2
  wait_on_run $ip_run
  require_complete clk_wiz_0_synth_1
}

launch_runs synth_1 -jobs 2
wait_on_run synth_1
require_complete synth_1

launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1
require_complete impl_1

open_run impl_1
set timing_report [file join $artifact_dir top_main_timing_summary.rpt]
set drc_report [file join $artifact_dir top_main_drc.rpt]
file delete -force $timing_report $drc_report
report_timing_summary -delay_type min_max -report_unconstrained \
  -check_timing_verbose -max_paths 10 -input_pins -file $timing_report
report_drc -file $drc_report

set bitstream [file join [get_property DIRECTORY [get_runs impl_1]] top_main.bit]
if {![file exists $bitstream]} {
  error "Implementation completed but no bitstream was found at $bitstream"
}
file copy -force $bitstream [file join $artifact_dir top_main.bit]

puts "ECD_BITSTREAM {[file join $artifact_dir top_main.bit]}"
puts "ECD_BUILD_RESULT PASS"
close_project
exit 0
