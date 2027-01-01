# Run from Vivado Tcl or batch mode: vivado -mode batch -source build.tcl
set script_dir [file dirname [file normalize [info script]]]
set repo_root [file normalize [file join $script_dir .. ..]]
set rtl_dir [file join $repo_root fpga rtl]
set build_dir [file join $repo_root build vivado]
file mkdir $build_dir

set part xc7a35tcpg236-1
set rtl_files [glob -directory $rtl_dir -types f *.v]
read_verilog {*}$rtl_files
read_xdc [file join $repo_root fpga constraints Basys3.xdc]

synth_design -top ascon_fpga_top -part $part
check_timing -verbose
report_utilization -file [file join $build_dir utilization_synth.rpt]
write_checkpoint -force [file join $build_dir post_synth.dcp]

opt_design
place_design
phys_opt_design
route_design
report_drc -file [file join $build_dir drc_route.rpt]
report_timing_summary -file [file join $build_dir timing_route.rpt]
report_utilization -file [file join $build_dir utilization_route.rpt]
write_checkpoint -force [file join $build_dir post_route.dcp]
write_bitstream -force [file join $build_dir ascon_fpga_top.bit]

puts "Build complete: [file join $build_dir ascon_fpga_top.bit]"
