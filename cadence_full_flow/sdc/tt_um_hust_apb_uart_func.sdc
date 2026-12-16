# Functional Mission Mode SDC for Innovus/Tempus MMMC (test_mode=0, scan_en=0, scan_in=0)
create_clock -name clk -period 40.0 -waveform {0.0 20.0} [get_ports {clk}]
set_clock_transition -rise 0.15 [get_clocks {clk}]
set_clock_transition -fall 0.15 [get_clocks {clk}]
set_clock_uncertainty -setup 0.25 [get_clocks {clk}]
set_clock_uncertainty -hold  0.10 [get_clocks {clk}]

# Lock DFT pins in mission mode
set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]

# Synchronous inputs vs asynchronous 2-FF CDC inputs / async reset
set sync_in [get_ports {ena uio_in[*]}]
set async_in [get_ports {rst_n ui_in[0] ui_in[1] ui_in[2] ui_in[3] ui_in[4]}]
set all_in_no_clk [remove_from_collection [all_inputs] [get_ports {clk}]]

set_input_delay  -clock [get_clocks {clk}] -max 8.0 $sync_in
set_input_delay  -clock [get_clocks {clk}] -min 0.0 $sync_in
set_input_delay  -clock [get_clocks {clk}] -max 8.0 $async_in
set_input_delay  -clock [get_clocks {clk}] -min 0.0 $async_in

set_output_delay -clock [get_clocks {clk}] -max 8.0 [all_outputs]
set_output_delay -clock [get_clocks {clk}] -min 0.0 [all_outputs]

# Waive Hold/Min-Delay ONLY on the 5 async 2-FF CDC pins; keep rst_n recovery/removal & IO setup/max_delay active
set_false_path -hold -from [get_ports {ui_in[0] ui_in[1] ui_in[2] ui_in[3] ui_in[4]}]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} $all_in_no_clk
set_load 0.0334 [all_outputs]

set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]
