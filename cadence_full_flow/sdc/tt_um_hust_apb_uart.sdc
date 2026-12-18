# Base SDC for Genus Synthesis (tt_um_hust_apb_uart @ 25 MHz, SKY130 HD)
# Units from sky130_fd_sc_hd .lib: time = 1ns, cap = 1pf

create_clock -name clk -period 40.0 -waveform {0.0 20.0} [get_ports {clk}]
set_clock_transition -rise 0.15 [get_clocks {clk}]
set_clock_transition -fall 0.15 [get_clocks {clk}]
set_clock_uncertainty -setup 0.25 [get_clocks {clk}]
set_clock_uncertainty -hold  0.10 [get_clocks {clk}]

set data_in [remove_from_collection [all_inputs] [get_ports {clk}]]
set_input_delay  -clock [get_clocks {clk}] -max 8.0 $data_in
set_input_delay  -clock [get_clocks {clk}] -min 0.0 $data_in
set_output_delay -clock [get_clocks {clk}] -max 8.0 [all_outputs]
set_output_delay -clock [get_clocks {clk}] -min 0.0 [all_outputs]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin {Y} $data_in
set_load 0.0334 [all_outputs]

set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]
