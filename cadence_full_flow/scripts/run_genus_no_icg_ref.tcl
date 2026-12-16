# Quick No-ICG + Full-Scan Reference Synthesis (for Before/After ICG comparison)
set_multi_cpu_usage -local_cpu 4
set_db hdl_track_filename_row_col true
set_db lp_power_unit uW
set_db init_hdl_search_path {rtl}

read_libs /PDK/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib

# Avoid dual-output scan FFs (bp/bb), non-scan ICG without SCE, and layout-only cells
foreach pat {*dlclkp* *sdfrbp* *sdfsbp* *sdfxbp* *sedfxbp* *sdfbb* *lpflow* *decap* *fill* *tap* *diode*} {
    set_db [get_db lib_cells $pat] .avoid true
}

set_db lp_insert_clock_gating false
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
set_db [get_db hinsts u_dft_core] .ungroup_ok false

read_sdc sdc/tt_um_hust_apb_uart.sdc

set_db dft_scan_style muxed_scan
define_test_signal -function test_mode    -name TM -active high ui_in[7]
define_test_signal -function shift_enable -name SE -active high -hookup_pin u_dft_core/dft_se ui_in[5]
define_scan_chain  -name top_chain -sdi ui_in[6] -sdo uo_out[7] \
    -hookup_pin_sdi u_dft_core/dft_si -hookup_pin_sdo u_dft_core/dft_so \
    -shift_enable SE -shared_output

check_dft_rules > reports/genus_no_icg_dft_rules.rpt

set_db syn_generic_effort high
syn_generic
set_db syn_map_effort high
syn_map
connect_scan_chains -auto_create_chains
set_db syn_opt_effort high
syn_opt

file mkdir reports/no_icg_ref outputs/no_icg_ref
report_qor   > reports/no_icg_ref/qor.rpt
report_area  > reports/no_icg_ref/area.rpt
report_power > reports/no_icg_ref/power.rpt
report_gates > reports/no_icg_ref/gates.rpt
report_scan_chains > reports/no_icg_ref/scan_chains.rpt
exit
