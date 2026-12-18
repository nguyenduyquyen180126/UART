# Standalone apb_uart P&R / Signoff SDC (@ 25 MHz)
set clk_period 40.0
create_clock -name pclk -period $clk_period [get_ports pclk]
set_clock_uncertainty -setup 0.25 [all_clocks]
set_clock_uncertainty -hold  0.10 [all_clocks]
set_clock_transition 0.15 [all_clocks]

set sync_in_ports [get_ports {psel penable pwrite paddr[*] pstrb[*] pwdata[*]}]
set async_in_ports [get_ports {cts_n rx}]
set all_in_ports [get_ports {psel penable pwrite paddr[*] pstrb[*] pwdata[*] cts_n rx}]
set out_ports [get_ports {pready pslverr prdata[*] tx rts_n irq tx_done_status rx_done_status parity_err_status}]

set_input_delay  -max 8.0 -clock pclk $all_in_ports
set_input_delay  -min 0.0 -clock pclk $all_in_ports
set_output_delay -max 8.0 -clock pclk $out_ports
set_output_delay -min 0.0 -clock pclk $out_ports

set_false_path -hold -from $async_in_ports

set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X $all_in_ports
set_input_transition 0.05 [get_ports pclk]
set_load 0.01 [all_outputs]

set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      16   [current_design]
set_load 0.01 [all_outputs]

set_input_delay 0.0 -clock pclk [get_ports presetn]
set_false_path -from [get_ports presetn]

set_max_transition  0.75 [current_design]
set_max_capacitance 0.20 [current_design]
set_max_fanout      10   [current_design]
set_timing_derate -early 0.95
set_timing_derate -late  1.05

if { [info exists ::env(OPENLANE_SDC_IDEAL_CLOCKS)] && $::env(OPENLANE_SDC_IDEAL_CLOCKS) } {
    unset_propagated_clock [all_clocks]
} else {
    set_propagated_clock [all_clocks]
}
