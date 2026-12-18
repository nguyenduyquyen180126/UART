# =============================================================================
# Final Signoff 3-Corner VCD Power Measurement (tb_tt_tapeout & tb_max_baud @ TT SDF VCD)
# Usage: innovus -stylus -no_gui -files scripts/run_final_vcd_power.tcl -log reports/final/power_final_vcd.log
# =============================================================================

set_multi_cpu_usage -local_cpu 4
read_db db/final_signoff.db
set_db design_power_effort high

# 1) Workload A: Full Functional Suite (tb_tt_tapeout, 728 checks)
read_activity_file -reset
read_activity_file -format VCD -scope tb_tt_tapeout/dut sim/final_tt_tapeout.vcd
propagate_activity
report_power -view av_func_ss > reports/final/power_final_tt_tapeout_ss.rpt
report_power -view av_func_tt > reports/final/power_final_tt_tapeout_tt.rpt
report_power -view av_func_ff > reports/final/power_final_tt_tapeout_ff.rpt

# 2) Workload B: Peak 1,562,500 bps Stress (tb_max_baud, 137 checks)
read_activity_file -reset
read_activity_file -format VCD -scope tb_max_baud/dut sim/final_max_baud.vcd
propagate_activity
report_power -view av_func_ss > reports/final/power_final_max_baud_ss.rpt
report_power -view av_func_tt > reports/final/power_final_max_baud_tt.rpt
report_power -view av_func_ff > reports/final/power_final_max_baud_ff.rpt

exit
