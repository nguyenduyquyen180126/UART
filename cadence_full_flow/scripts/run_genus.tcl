# Main Cadence Genus 21.19 Synthesis: Full-Scan (158-bit) + Low-Power ICG (sdlclkp)
set_multi_cpu_usage -local_cpu 4
set_db hdl_track_filename_row_col true
set_db lp_power_unit uW
set_db init_hdl_search_path {rtl}

file mkdir reports/syn outputs/syn

read_libs /PDK/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib

# Block non-scan __dlclkp_* (no SCE pin), dual-output scan FFs (bp/bb), and physical-only cells
foreach pat {*__dlclkp_* *sdfrbp* *sdfsbp* *sdfxbp* *sedfxbp* *sdfbb* *lpflow* *decap* *fill* *tap* *diode*} {
    set cells [get_db lib_cells $pat]
    if {[llength $cells] > 0} {
        set_db $cells .avoid true
    }
}
# Verify scan-aware ICG cells (sdlclkp_1/2/4) are usable
foreach c [get_db lib_cells *__sdlclkp_*] {
    set_db $c .dont_use false
    set_db $c .avoid false
}

set_db lp_insert_clock_gating true
set_db lp_clock_gating_prefix dft_icg
set_db auto_ungroup both

read_hdl -v2001 {
    rtl/bit_cnt.v
    rtl/tick_cnt.v
    rtl/rx_baud_gen.v
    rtl/rx_controller.v
    rtl/rx_uart.v
    rtl/tx_bit_cnt.v
    rtl/tx_tick_cnt.v
    rtl/tx_baud_gen.v
    rtl/tx_controller.v
    rtl/tx_uart.v
    rtl/apb_regs.v
    rtl/apb_uart.v
    rtl/spi2apb.v
    rtl/top_uart.v
    rtl/tt_um_hust_apb_uart.v
}
elaborate tt_um_hust_apb_uart
check_design -unresolved > reports/syn/unresolved.rpt

# Preserve u_dft_core boundary pins for clean DFT hookup & formal/post-synth verification
set_db [get_db hinsts u_dft_core] .ungroup_ok false

# Configure Low-Power Scan-Aware ICG (sdlclkp_1/2/4 automatically selected by fanout/load)
set_db design:tt_um_hust_apb_uart .lp_clock_gating_min_flops 3
set_db design:tt_um_hust_apb_uart .lp_clock_gating_style latch
set_db design:tt_um_hust_apb_uart .lp_clock_gating_control_point precontrol
catch {
    foreach r [get_db insts *rts_n_q*] {
        set_db $r .lp_clock_gating_exclude true
    }
}

# Configure Full-Scan DFT (Tiny Tapeout pin mux: ui_in[7]=TM, ui_in[5]=SE, ui_in[6]=SI, uo_out[7]=SO)
set_db dft_scan_style muxed_scan
define_test_signal -function test_mode    -name TM -active high ui_in[7]
define_test_signal -function shift_enable -name SE -active high -hookup_pin u_dft_core/dft_se ui_in[5]
set_db design:tt_um_hust_apb_uart .lp_clock_gating_test_signal SE

define_scan_chain  -name top_chain -sdi ui_in[6] -sdo uo_out[7] \
    -hookup_pin_sdi u_dft_core/dft_si -hookup_pin_sdo u_dft_core/dft_so \
    -shift_enable SE -shared_input -shared_output

read_sdc sdc/tt_um_hust_apb_uart.sdc
check_timing_intent > reports/syn/check_timing_intent.rpt
check_dft_rules     > reports/syn/dft_rules_pre.rpt

set_db syn_generic_effort high
syn_generic

set_db syn_map_effort high
syn_map

connect_scan_chains -auto_create_chains
check_dft_rules     > reports/syn/dft_rules_post.rpt

set_db syn_opt_effort high
syn_opt

# Remove any Verilog assign statements for clean PnR/ATPG
redirect reports/syn/remove_assigns.rpt { remove_assigns_without_optimization -verbose }

# Reports
report_qor            > reports/syn/qor.rpt
report_area           > reports/syn/area.rpt
report_gates          > reports/syn/gates.rpt
report_timing -max_paths 20 > reports/syn/timing.rpt
report_power          > reports/syn/power.rpt
report_clock_gating   > reports/syn/clock_gating.rpt
report_scan_chains    > reports/syn/scan_chains.rpt
report_scan_registers > reports/syn/scan_registers.rpt

# Outputs for Innovus, Xcelium, Conformal, Modus
write_db tt_um_hust_apb_uart -to_file outputs/syn/design.db
write_netlist > outputs/syn/tt_um_hust_apb_uart_syn.v
write_sdc     > outputs/syn/tt_um_hust_apb_uart_syn.sdc
write_sdf -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split > outputs/syn/tt_um_hust_apb_uart_syn.sdf
write_scandef > outputs/syn/tt_um_hust_apb_uart.scandef
write_dft_atpg -library /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v -directory outputs/syn/modus_atpg -serial

exit
