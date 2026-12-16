# =============================================================================
# Tempus 23.14 MMMC Configuration for CCS-Noise SI Crosstalk & Glitch Analysis
# =============================================================================

set LIB_DIR "/PDK/sky130_fd_sc_hd/lib"
set QRC_TCH "/PDK/sky130qrc.tch"

# CCS-noise .lib files provide ccsn_dc/ccsn_pnlh noise tables via -timing directly;
# do NOT pass -si (which triggers legacy .cdb mode unsupported in CMMMC).
create_library_set -name lib_ss_ccs \
    -timing   [list "${LIB_DIR}/sky130_fd_sc_hd__ss_n40C_1v60_ccsnoise.lib"]

create_library_set -name lib_ff_ccs \
    -timing   [list "${LIB_DIR}/sky130_fd_sc_hd__ff_n40C_1v95_ccsnoise.lib"]

create_timing_condition -name tc_ss_ccs -library_sets [list lib_ss_ccs]
create_timing_condition -name tc_ff_ccs -library_sets [list lib_ff_ccs]

create_rc_corner -name rc_max -temperature -40 -qrc_tech "${QRC_TCH}"
create_rc_corner -name rc_min -temperature -40 -qrc_tech "${QRC_TCH}"

create_delay_corner -name dc_ss_ccs -timing_condition {tc_ss_ccs} -rc_corner rc_max
create_delay_corner -name dc_ff_ccs -timing_condition {tc_ff_ccs} -rc_corner rc_min

create_constraint_mode -name func_mode -sdc_files [list sdc/tt_um_hust_apb_uart_func.sdc]
create_constraint_mode -name scan_mode -sdc_files [list sdc/tt_um_hust_apb_uart_scan.sdc]

create_analysis_view -name av_ccs_func_ss -constraint_mode func_mode -delay_corner dc_ss_ccs
create_analysis_view -name av_ccs_func_ff -constraint_mode func_mode -delay_corner dc_ff_ccs
create_analysis_view -name av_ccs_scan_ss -constraint_mode scan_mode -delay_corner dc_ss_ccs
create_analysis_view -name av_ccs_scan_ff -constraint_mode scan_mode -delay_corner dc_ff_ccs

set_analysis_view \
    -setup [list av_ccs_func_ss av_ccs_scan_ss] \
    -hold  [list av_ccs_func_ff av_ccs_scan_ff av_ccs_func_ss]
