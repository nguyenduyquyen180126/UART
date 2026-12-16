# =============================================================================
# Tempus 23.14 Step 9a: Independent 3-Corner Signoff STA + SI (func & scan)
# Usage: tempus -stylus -batch -cpus 4 -files scripts/run_tempus_si.tcl -log reports/final/tempus_si.log
# =============================================================================

file mkdir reports/final
set_multi_cpu_usage -local_cpu 4

read_mmmc scripts/mmmc.tcl
read_netlist outputs/final/tt_um_hust_apb_uart_final.v -top tt_um_hust_apb_uart
init_design

read_spef outputs/final/tt_um_hust_apb_uart_ss.spef.gz -rc_corner rc_max
read_spef outputs/final/tt_um_hust_apb_uart_tt.spef.gz -rc_corner rc_nom
read_spef outputs/final/tt_um_hust_apb_uart_ff.spef.gz -rc_corner rc_min

set_db timing_analysis_type ocv
set_db timing_analysis_cppr both
set_db delaycal_enable_si true

update_timing -full

report_analysis_summary -late  > reports/final/tempus_sta_summary_setup.rpt
report_analysis_summary -early > reports/final/tempus_sta_summary_hold.rpt
report_constraint -all_violators > reports/final/tempus_sta_violators.rpt

report_timing -max_paths 10 -view av_func_ss -nets -split_delay > reports/final/tempus_sta_func_ss_setup.rpt
report_timing -max_paths 10 -view av_scan_ss -nets -split_delay > reports/final/tempus_sta_scan_ss_setup.rpt
report_timing -max_paths 10 -view av_func_tt -nets -split_delay > reports/final/tempus_sta_func_tt_setup.rpt

report_timing -early -max_paths 10 -view av_func_ff -nets -split_delay > reports/final/tempus_sta_func_ff_hold.rpt
report_timing -early -max_paths 10 -view av_scan_ff -nets -split_delay > reports/final/tempus_sta_scan_ff_hold.rpt
report_timing -early -max_paths 10 -view av_func_ss -nets -split_delay > reports/final/tempus_sta_func_ss_hold.rpt

exit
