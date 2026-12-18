# Scan Shift Mode SDC for Post-P&R Multi-Mode OpenSTA (test_mode=1, scan_en=1, rst_n=1)
create_clock -name clk -period 40.0 -waveform {0.0 20.0} [get_ports {clk}]
set_clock_transition 0.15 [get_clocks {clk}]
set_clock_uncertainty -setup 0.25 [get_clocks {clk}]
set_clock_uncertainty -hold  0.10 [get_clocks {clk}]
set_propagated_clock [get_clocks {clk}]

set_case_analysis 1 [get_ports {ui_in[7] ui_in[5] rst_n}]

set all_in_no_clk [list]
foreach port [all_inputs] {
    if { [get_property $port full_name] ne "clk" } {
        lappend all_in_no_clk $port
    }
}
set_input_delay  -clock [get_clocks {clk}] -max 8.0 [get_ports {ui_in[6]}]
set_input_delay  -clock [get_clocks {clk}] -min 0.0 [get_ports {ui_in[6]}]
set_output_delay -clock [get_clocks {clk}] -max 8.0 [get_ports {uo_out[7]}]
set_output_delay -clock [get_clocks {clk}] -min 0.0 [get_ports {uo_out[7]}]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y $all_in_no_clk
set_driving_cell -lib_cell sky130_fd_sc_hd__clkinv_2 -pin Y [get_ports {clk}]
set_load 0.0334 [all_outputs]

set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]
set_timing_derate -early 0.95
set_timing_derate -late  1.05
