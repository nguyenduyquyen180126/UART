# =============================================================================
# Innovus 21.19 Multi-Mode Multi-Corner (MMMC) Configuration for SKY130 HD
# 3 Corners (SS 100C 1.60V, TT 25C 1.80V, FF -40C 1.95V) x 2 Modes (func, scan)
# =============================================================================

set LIB_DIR "/PDK/sky130_fd_sc_hd/lib"
set QRC_TCH "/PDK/sky130qrc.tch"

# Library sets
create_library_set -name lib_ss -timing [list "${LIB_DIR}/sky130_fd_sc_hd__ss_100C_1v60.lib"]
create_library_set -name lib_tt -timing [list "${LIB_DIR}/sky130_fd_sc_hd__tt_025C_1v80.lib"]
create_library_set -name lib_ff -timing [list "${LIB_DIR}/sky130_fd_sc_hd__ff_n40C_1v95.lib"]

# Operating / timing conditions
create_timing_condition -name tc_ss -library_sets [list lib_ss]
create_timing_condition -name tc_tt -library_sets [list lib_tt]
create_timing_condition -name tc_ff -library_sets [list lib_ff]

# RC Corners using SKY130 QRC techfile
create_rc_corner -name rc_max \
    -temperature 100 \
    -pre_route_res 1 \
    -post_route_res 1 \
    -pre_route_cap 1 \
    -post_route_cap 1 \
    -post_route_cross_cap 1 \
    -pre_route_clock_res 0 \
    -pre_route_clock_cap 0 \
    -qrc_tech "${QRC_TCH}"

create_rc_corner -name rc_nom \
    -temperature 25 \
    -pre_route_res 1 \
    -post_route_res 1 \
    -pre_route_cap 1 \
    -post_route_cap 1 \
    -post_route_cross_cap 1 \
    -pre_route_clock_res 0 \
    -pre_route_clock_cap 0 \
    -qrc_tech "${QRC_TCH}"

create_rc_corner -name rc_min \
    -temperature -40 \
    -pre_route_res 1 \
    -post_route_res 1 \
    -pre_route_cap 1 \
    -post_route_cap 1 \
    -post_route_cross_cap 1 \
    -pre_route_clock_res 0 \
    -pre_route_clock_cap 0 \
    -qrc_tech "${QRC_TCH}"

# Delay Corners
create_delay_corner -name dc_ss -timing_condition {tc_ss} -rc_corner rc_max
create_delay_corner -name dc_tt -timing_condition {tc_tt} -rc_corner rc_nom
create_delay_corner -name dc_ff -timing_condition {tc_ff} -rc_corner rc_min

# Constraint Modes
create_constraint_mode -name func_mode -sdc_files [list sdc/tt_um_hust_apb_uart_func.sdc]
create_constraint_mode -name scan_mode -sdc_files [list sdc/tt_um_hust_apb_uart_scan.sdc]

# Analysis Views
create_analysis_view -name av_func_ss -constraint_mode func_mode -delay_corner dc_ss
create_analysis_view -name av_func_tt -constraint_mode func_mode -delay_corner dc_tt
create_analysis_view -name av_func_ff -constraint_mode func_mode -delay_corner dc_ff
create_analysis_view -name av_scan_ss -constraint_mode scan_mode -delay_corner dc_ss
create_analysis_view -name av_scan_ff -constraint_mode scan_mode -delay_corner dc_ff

set_analysis_view \
    -setup [list av_func_ss av_scan_ss av_func_tt] \
    -hold  [list av_func_ff av_scan_ff av_func_ss av_func_tt]
