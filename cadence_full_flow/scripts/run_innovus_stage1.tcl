# =============================================================================
# Innovus 21.19 Stage 1 P&R: Full-Scan + ICG + SI-Driven + Antenna (pre-opt_power)
# Usage: innovus -stylus -no_gui -files scripts/run_innovus_stage1.tcl -log reports/pnr/innovus_stage1.log
# =============================================================================

file mkdir reports/pnr outputs/pnr db

set_multi_cpu_usage -local_cpu 4

# --- 1. Design Initialization ---
set_db design_process_node 130
set_db init_power_nets {VPWR}
set_db init_ground_nets {VGND}

read_mmmc scripts/mmmc.tcl
read_physical -lef { \
    /PDK/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef \
    /PDK/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef \
}
read_netlist outputs/syn/tt_um_hust_apb_uart_syn.v
init_design

# Load Genus ScanDEF for scan chain reordering during placement
read_def outputs/syn/tt_um_hust_apb_uart.scandef

# --- 2. Floorplan (Tiny Tapeout 1x1 Die: 161.0 x 111.52 um2, 5.0 um margins) ---
create_floorplan -site unithd -die_size {161.0 111.52 5.0 5.0 5.0 5.0}

# --- 3. Global PG Net Connections ---
# Note: sky130_fd_sc_hd VPB/VNB are physical well-bias pins (tied via tapvpwrvgnd_1),
# not signal-routable metal pins; do not register VPB/VNB in Innovus PG routing.
delete_global_net_connections
connect_global_net VPWR -type pg_pin -pin_base_name VPWR -inst_base_name *
connect_global_net VPWR -type tie_hi -inst_base_name *
connect_global_net VGND -type pg_pin -pin_base_name VGND -inst_base_name *
connect_global_net VGND -type tie_lo -inst_base_name *

# --- 4. IO Pin Placement (met3 horizontal pins on Left & Right edges) ---
# met3 minArea = 0.24 um2 -> 0.30 x 0.90 = 0.27 um2 meets min-area cleanly.
# Keep pins within y = [12.0 .. 99.5] well clear of top/bottom met3 rings.
set_db assign_pins_edit_in_batch true

set in_pins {
    clk rst_n ena
    ui_in[0] ui_in[1] ui_in[2] ui_in[3] ui_in[4] ui_in[5] ui_in[6] ui_in[7]
    uio_in[0] uio_in[1] uio_in[2] uio_in[3] uio_in[4] uio_in[5] uio_in[6] uio_in[7]
}
set out_pins {
    uo_out[0] uo_out[1] uo_out[2] uo_out[3] uo_out[4] uo_out[5] uo_out[6] uo_out[7]
    uio_out[0] uio_out[1] uio_out[2] uio_out[3] uio_out[4] uio_out[5] uio_out[6] uio_out[7]
    uio_oe[0] uio_oe[1] uio_oe[2] uio_oe[3] uio_oe[4] uio_oe[5] uio_oe[6] uio_oe[7]
}

edit_pin -pin $in_pins -layer met3 -pin_width 0.30 -pin_depth 0.90 \
    -side LEFT -spread_type range -start {0.0 12.0} -end {0.0 99.5} \
    -snap track -fix_overlap 1

edit_pin -pin $out_pins -layer met3 -pin_width 0.30 -pin_depth 0.90 \
    -side RIGHT -spread_type range -start {161.0 12.0} -end {161.0 99.5} \
    -snap track -fix_overlap 1

set_db assign_pins_edit_in_batch false
check_pin_assignment

# --- 5. Power Grid (Rings + Stripes + Well Taps + Special Route) ---
set_db add_rings_target default
set_db add_rings_extend_over_row 0
set_db add_rings_ignore_rows 0
set_db add_rings_avoid_short 1
set_db add_rings_skip_shared_inner_ring none
set_db add_rings_stacked_via_top_layer met4
set_db add_rings_stacked_via_bottom_layer met1
set_db add_rings_via_using_exact_crossover_size 1
set_db add_rings_orthogonal_only true
set_db add_rings_skip_via_on_pin {standardcell}
set_db add_rings_skip_via_on_wire_shape {noshape}

add_rings -nets {VPWR VGND} -type core_rings -follow core \
    -layer {top met3 bottom met3 left met4 right met4} \
    -width {top 1.4 bottom 1.4 left 1.4 right 1.4} \
    -spacing {top 0.8 bottom 0.8 left 0.8 right 0.8} \
    -offset {top 0.8 bottom 0.8 left 0.8 right 0.8} \
    -center 0 -threshold 0 -jog_distance 0 -snap_wire_center_to_grid none

set_db add_stripes_ignore_block_check false
set_db add_stripes_break_at none
set_db add_stripes_route_over_rows_only false
set_db add_stripes_rows_without_stripes_only false
set_db add_stripes_extend_to_closest_target none
set_db add_stripes_stop_at_last_wire_for_area false
set_db add_stripes_partial_set_through_domain false
set_db add_stripes_ignore_non_default_domains false
set_db add_stripes_trim_antenna_back_to_shape none
set_db add_stripes_stacked_via_top_layer met4
set_db add_stripes_stacked_via_bottom_layer met1

add_stripes -nets {VPWR VGND} -layer met4 -direction vertical \
    -width 1.4 -spacing 1.2 -set_to_set_distance 35.0 \
    -start_from left -start_offset 14.0 -stop_offset 14.0 \
    -switch_layer_over_obs false -max_same_layer_jog_length 2 \
    -pad_core_ring_top_layer_limit met5 -pad_core_ring_bottom_layer_limit met1 \
    -block_ring_top_layer_limit met5 -block_ring_bottom_layer_limit met1 \
    -use_wire_group 0 -snap_wire_center_to_grid none

# Well taps (SKY130 max tap distance = 15 um; checkerboard 22.0 um interval gives <11 um
# horizontal tap radius while leaving >21 um gaps for wide cells like sedfxtp_1 (13.34 um))
add_well_taps -cell sky130_fd_sc_hd__tapvpwrvgnd_1 -cell_interval 22.0 -checker_board -prefix TAP

# Standard cell PG rails (met1 followpin) connected up to met4 stripes/rings
route_special -connect {core_pin} -layer_change_range {met1 met4} \
    -block_pin_target {nearest_target} -core_pin_target {first_after_row_end} \
    -allow_jogging 1 -crossover_via_layer_range {met1 met4} \
    -nets {VPWR VGND} -allow_layer_change 1

# --- 6. Routing Layer Limits & Scan-Aware Placement ---
# TechLEF layer order: 1=li1, 2=met1, 3=met2, 4=met3, 5=met4, 6=met5
set_db route_design_bottom_routing_layer 2
set_db route_design_top_routing_layer 5

set_db place_global_reorder_scan true
set_db place_global_clock_gate_aware true
set_db place_global_cong_effort auto

set_db timing_analysis_type ocv
set_db timing_analysis_cppr both

place_opt_design

report_timing -max_paths 10 > reports/pnr/pre_cts_timing.rpt
report_summary -out_dir reports/pnr/pre_cts_summary
report_area > reports/pnr/pre_cts_area.rpt

# --- 7. Clock Tree Synthesis (CCOpt, ICG-Aware) ---
set_db cts_buffer_cells { \
    sky130_fd_sc_hd__clkbuf_1 \
    sky130_fd_sc_hd__clkbuf_2 \
    sky130_fd_sc_hd__clkbuf_4 \
    sky130_fd_sc_hd__clkbuf_8 \
}
set_db cts_inverter_cells { \
    sky130_fd_sc_hd__clkinv_1 \
    sky130_fd_sc_hd__clkinv_2 \
    sky130_fd_sc_hd__clkinv_4 \
    sky130_fd_sc_hd__clkinv_8 \
}
set_db cts_clock_gating_cells { \
    sky130_fd_sc_hd__sdlclkp_1 \
    sky130_fd_sc_hd__sdlclkp_2 \
    sky130_fd_sc_hd__sdlclkp_4 \
}

set_db cts_target_max_transition_time 0.400
set_db cts_target_skew 0.150

ccopt_design

opt_design -post_cts -setup
opt_design -post_cts -hold

report_clock_trees > reports/pnr/post_cts_clock_trees.rpt
report_skew_groups > reports/pnr/post_cts_skew_groups.rpt
report_timing -max_paths 10 > reports/pnr/post_cts_timing_setup.rpt
report_timing -early -max_paths 10 > reports/pnr/post_cts_timing_hold.rpt

# --- 8. SI-Driven + Timing-Driven NanoRoute + Antenna Diode Fix ---
set_db route_design_with_timing_driven true
set_db route_design_with_si_driven true
set_db route_design_detail_fix_antenna true
set_db route_design_antenna_diode_insertion true
set_db route_design_antenna_cell_name sky130_fd_sc_hd__diode_2
set_db route_design_with_via_in_pin true

route_design

# --- 9. Post-Route SI-Aware Extraction & Timing Optimization ---
set_db delaycal_enable_si true
set_db opt_hold_target_slack 0.020

extract_rc

opt_design -post_route -setup
opt_design -post_route -hold

# Re-extract clean RC after post-route opt
extract_rc

# Reports before opt_power
report_summary -out_dir reports/pnr/postroute_pre_optpower_summary
report_area > reports/pnr/postroute_pre_optpower_area.rpt
report_timing -max_paths 10 > reports/pnr/postroute_pre_optpower_setup.rpt
report_timing -early -max_paths 10 > reports/pnr/postroute_pre_optpower_hold.rpt
report_power -view av_func_tt > reports/pnr/postroute_pre_optpower_vectorless_tt.rpt

check_drc -out_file reports/pnr/stage1_drc.rpt
check_connectivity -out_file reports/pnr/stage1_connectivity.rpt
check_process_antenna -out_file reports/pnr/stage1_antenna.rpt

# --- 10. Save Pre-opt_power Checkpoint & Intermediate Netlist/SDF for VCD ---
write_db db/postroute_pre_optpower.db
write_netlist outputs/pnr/pre_optpower_layout.v
write_sdf -view av_func_tt -recompute_delaycal -target_application verilog -delimiter . -edges check_edge -map_setuphold merge_always -map_recrem merge_always outputs/pnr/pre_optpower_tt.sdf

exit
