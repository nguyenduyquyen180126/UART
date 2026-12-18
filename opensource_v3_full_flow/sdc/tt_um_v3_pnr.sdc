# LibreLane P&R / Signoff SDC for tt_um_hust_apb_uart (Full-Scan V3 @ 25 MHz)
# Combines LibreLane base.sdc conventions (OPENLANE_SDC_IDEAL_CLOCKS, OCV derate)
# with fa.html S05-S06 boundary checks (-min 0.0) while leaving DFT scan pins
# unconstrained by case_analysis during P&R so scan shift & SCE are timing/DRV repaired.
set clock_port clk
if { [info exists ::env(CLOCK_PORT)] && [llength $::env(CLOCK_PORT)] > 0 } {
    set clock_port [lindex $::env(CLOCK_PORT) 0]
}
create_clock [get_ports $clock_port] -name $clock_port -period 40.0

set clocks [get_clocks $clock_port]
set_clock_transition 0.15 $clocks
set_clock_uncertainty -setup 0.25 $clocks
set_clock_uncertainty -hold  0.10 $clocks

set clk_input [get_ports $clock_port]
set all_inputs_wo_clk [list]
foreach port [all_inputs] {
    if { [get_property $port full_name] ne $clock_port } {
        lappend all_inputs_wo_clk $port
    }
}

# -max 8.0 / -min 0.0 matching fa.html S06 boundary check
set_input_delay  -max 8.0 -clock $clocks $all_inputs_wo_clk
set_input_delay  -min 0.0 -clock $clocks $all_inputs_wo_clk
set_output_delay -max 8.0 -clock $clocks [all_outputs]
set_output_delay -min 0.0 -clock $clocks [all_outputs]

# Waive Hold ONLY on the 5 external async 2-FF CDC inputs; keep rst_n recovery/removal & sync IO hold active
set_false_path -hold -from [get_ports {ui_in[0] ui_in[1] ui_in[2] ui_in[3] ui_in[4]}]

set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -pin Y $all_inputs_wo_clk
set_driving_cell -lib_cell sky130_fd_sc_hd__clkinv_2 -pin Y $clk_input
set_load 0.0334 [all_outputs]

set_max_fanout 10 [current_design]
set_max_transition 0.75 [current_design]
set_max_capacitance 0.20 [current_design]

set_timing_derate -early 0.95
set_timing_derate -late  1.05

if { [info exists ::env(OPENLANE_SDC_IDEAL_CLOCKS)] && $::env(OPENLANE_SDC_IDEAL_CLOCKS) } {
    unset_propagated_clock [all_clocks]
} else {
    set_propagated_clock [all_clocks]
}
