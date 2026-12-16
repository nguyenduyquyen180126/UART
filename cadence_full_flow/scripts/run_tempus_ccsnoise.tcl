# =============================================================================
# Tempus 23.14 Step 9b: CCS-Noise SI Crosstalk Glitch & Delta-Delay Signoff
# Usage: tempus -stylus -batch -cpus 4 -files scripts/run_tempus_ccsnoise.tcl -log reports/final/tempus_ccsnoise.log
# =============================================================================

file mkdir reports/final
set_multi_cpu_usage -local_cpu 4

read_mmmc scripts/mmmc_ccsnoise.tcl
read_netlist outputs/final/tt_um_hust_apb_uart_final.v -top tt_um_hust_apb_uart
init_design

read_spef outputs/final/tt_um_hust_apb_uart_ss.spef.gz -rc_corner rc_max
read_spef outputs/final/tt_um_hust_apb_uart_ff.spef.gz -rc_corner rc_min

set_db timing_analysis_type ocv
set_db timing_analysis_cppr both
set_db delaycal_enable_si true
set_db si_delay_separate_on_data true
set_db si_delay_enable_report true
set_db si_glitch_enable_report true

update_timing -full

report_analysis_summary -late  > reports/final/tempus_ccs_summary_setup.rpt
report_analysis_summary -early > reports/final/tempus_ccs_summary_hold.rpt

# Peak SI Glitch / Noise analysis across CCS-noise corners (all nets + failures only)
report_noise -out_file reports/final/tempus_si_glitch_all.rpt -sort_by noise -style detailed
report_noise -failure -out_file reports/final/tempus_si_glitch_failures.rpt
report_noise -histogram -out_file reports/final/tempus_si_glitch_hist.rpt

# SI delta-delay timing paths in CCS-noise mode
report_timing -max_paths 10 -view av_ccs_func_ss -nets -split_delay > reports/final/tempus_ccs_func_ss_setup.rpt
report_timing -early -max_paths 10 -view av_ccs_func_ff -nets -split_delay > reports/final/tempus_ccs_func_ff_hold.rpt

exit
