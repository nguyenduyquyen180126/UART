# =============================================================================
# Innovus 21.19 Stage 2: VCD-Driven opt_power -post_route + Fillers + Signoff Exports
# Usage: innovus -stylus -no_gui -files scripts/run_innovus_stage2_optpower.tcl -log reports/final/innovus_stage2.log
# =============================================================================

file mkdir reports/final outputs/final db
set_multi_cpu_usage -local_cpu 4

# --- 1. Restore Post-Route DB ---
read_db db/postroute_pre_optpower.db

# --- 2. Load Real Post-Route VCD Activity & Measure BEFORE Power ---
set_db design_power_effort high
set_db opt_power_effort high

read_activity_file -format VCD -scope tb_tt_tapeout/dut sim/postroute_tt_tapeout.vcd
propagate_activity

report_power -view av_func_ss > reports/pnr/power_vcd_before_optpower_ss.rpt
report_power -view av_func_tt > reports/pnr/power_vcd_before_optpower_tt.rpt
report_power -view av_func_ff > reports/pnr/power_vcd_before_optpower_ff.rpt

# --- 3. VCD-Driven Post-Route Power Optimization ---
opt_power -post_route -allow_resize -effort_level high

# Re-extract RC & protect hold margin if downsizing exposed any fast path
set_db timing_analysis_type ocv
set_db timing_analysis_cppr both
set_db delaycal_enable_si true
set_db opt_hold_target_slack 0.020

extract_rc
opt_design -post_route -hold
extract_rc

# --- 4. Measure AFTER opt_power VCD Power (same VCD activity) ---
read_activity_file -format VCD -scope tb_tt_tapeout/dut sim/postroute_tt_tapeout.vcd
propagate_activity

report_power -view av_func_ss > reports/final/power_vcd_after_optpower_ss.rpt
report_power -view av_func_tt > reports/final/power_vcd_after_optpower_tt.rpt
report_power -view av_func_ff > reports/final/power_vcd_after_optpower_ff.rpt

# --- 5. Insert Standard Cell Fillers ---
add_fillers -base_cells { \
    sky130_fd_sc_hd__fill_8 \
    sky130_fd_sc_hd__fill_4 \
    sky130_fd_sc_hd__fill_2 \
    sky130_fd_sc_hd__fill_1 \
} -prefix FILL

# --- 6. Final Signoff Physical & Timing Checks ---
check_drc -out_file reports/final/final_drc.rpt
check_connectivity -out_file reports/final/final_connectivity.rpt
check_process_antenna -out_file reports/final/final_antenna.rpt

report_summary -out_dir reports/final/summary
report_area > reports/final/final_area.rpt
report_clock_trees > reports/final/final_clock_trees.rpt
report_skew_groups > reports/final/final_skew_groups.rpt
report_timing -max_paths 10 > reports/final/final_setup.rpt
report_timing -early -max_paths 10 > reports/final/final_hold.rpt

# --- 7. Final Parasitic Extraction & All Signoff Deliverables ---
reset_parasitics
extract_rc

write_parasitics -rc_corner rc_max -spef_file outputs/final/tt_um_hust_apb_uart_ss.spef.gz
write_parasitics -rc_corner rc_nom -spef_file outputs/final/tt_um_hust_apb_uart_tt.spef.gz
write_parasitics -rc_corner rc_min -spef_file outputs/final/tt_um_hust_apb_uart_ff.spef.gz

write_netlist outputs/final/tt_um_hust_apb_uart_final.v
write_netlist outputs/final/tt_um_hust_apb_uart_final_pg.v -phys -include_pg -include_phys_insts

write_def -routing outputs/final/tt_um_hust_apb_uart_final.def
write_def -scan_chain outputs/final/tt_um_hust_apb_uart_final.scandef

write_sdf -view av_func_ss -recompute_delaycal -target_application verilog -delimiter . -edges check_edge -map_setuphold merge_always -map_recrem merge_always outputs/final/tt_um_hust_apb_uart_ss.sdf
write_sdf -view av_func_tt -recompute_delaycal -target_application verilog -delimiter . -edges check_edge -map_setuphold merge_always -map_recrem merge_always outputs/final/tt_um_hust_apb_uart_tt.sdf
write_sdf -view av_func_ff -recompute_delaycal -target_application verilog -delimiter . -edges check_edge -map_setuphold merge_always -map_recrem merge_always outputs/final/tt_um_hust_apb_uart_ff.sdf

write_sdc -view av_func_ss outputs/final/tt_um_hust_apb_uart_final.sdc

write_stream outputs/final/tt_um_hust_apb_uart.gds \
    -map_file scripts/sky130_streamOut.map \
    -lib_name DesignLib \
    -unit 1000 \
    -mode all \
    -merge {/PDK/sky130_fd_sc_hd/gds/sky130_fd_sc_hd.gds}

write_lef_abstract outputs/final/tt_um_hust_apb_uart.lef

write_timing_model outputs/final/tt_um_hust_apb_uart_ss.lib -view av_func_ss
write_timing_model outputs/final/tt_um_hust_apb_uart_tt.lib -view av_func_tt
set_analysis_view \
    -setup [list av_func_ss av_scan_ss av_func_tt av_func_ff] \
    -hold  [list av_func_ff av_scan_ff av_func_ss av_func_tt]
write_timing_model outputs/final/tt_um_hust_apb_uart_ff.lib -view av_func_ff

write_db db/final_signoff.db

exit
