# Scan Shift Mode SDC for Innovus/Tempus MMMC (test_mode=1, scan_en=1)
create_clock -name clk -period 40.0 -waveform {0.0 20.0} [get_ports {clk}]
set_clock_transition -rise 0.15 [get_clocks {clk}]
set_clock_transition -fall 0.15 [get_clocks {clk}]
set_clock_uncertainty -setup 0.25 [get_clocks {clk}]
set_clock_uncertainty -hold  0.10 [get_clocks {clk}]

# Lock DFT shift mode active; keep rst_n deasserted (=1) during scan shift
set_case_analysis 1 [get_ports {ui_in[7] ui_in[5] rst_n}]

set all_in_no_clk [remove_from_collection [all_inputs] [get_ports {clk}]]
set_input_delay  -clock [get_clocks {clk}] -max 8.0 [get_ports {ui_in[6]}]
set_input_delay  -clock [get_clocks {clk}] -min 0.0 [get_ports {ui_in[6]}]
set_output_delay -clock [get_clocks {clk}] -max 8.0 [get_ports {uo_out[7]}]
set_output_delay -clock [get_clocks {clk}] -min 0.0 [get_ports {uo_out[7]}]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} $all_in_no_clk
set_load 0.0334 [all_outputs]

set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]
