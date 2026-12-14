#!/usr/bin/env bash
set -euo pipefail

ROOT="/home/vietanh/Downloads/code/UART/UART"
OUT_DIR="$ROOT/doc/reports/fa_html_audit/multimode_sta"
STA_BIN="/nix/store/xm73qknd8ykzyzm5y8813w3r5r6996hv-opensta/bin/sta"
SKY130_LIB="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib"

NS_RUN="$ROOT/nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi"
SC_RUN="$ROOT/scan_dff_full_flow/tinytapeout_scan/runs/wokwi"

mkdir -p "$OUT_DIR"

run_sta_case() {
  local tag="$1"
  local lib="$2"
  local nl="$3"
  local spef="$4"
  local sdc="$5"
  local extra_tcl="$6"
  local log_file="$OUT_DIR/${tag}.log"
  local tcl_file="$OUT_DIR/${tag}.tcl"

  cat > "$tcl_file" << EOF
read_liberty "$lib"
read_verilog "$nl"
link_design tt_um_hust_apb_uart
read_spef "$spef"
read_sdc "$sdc"
$extra_tcl
exit
EOF
  "$STA_BIN" -no_splash -exit "$tcl_file" > "$log_file" 2>&1
  echo "[OK] $tag -> $log_file"
}

# ---------------------------------------------------------------------------
# 1. Scan-R4 Mission Mode (func_mode): ui_in[5]=0 (SE), ui_in[6]=0 (SI), ui_in[7]=0 (TM)
# ---------------------------------------------------------------------------
FUNC_TCL='
set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]
puts "=== SETUP MAX ==="
report_checks -path_delay max -fields {slew cap input_pins nets fanout} -digits 4
puts "=== SETUP R2R ==="
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 4
puts "=== HOLD MIN ==="
report_checks -path_delay min -fields {slew cap input_pins nets fanout} -digits 4
puts "=== ASYNC RECOVERY / REMOVAL ==="
report_checks -path_group asynchronous -path_delay max -digits 4
report_checks -path_group asynchronous -path_delay min -digits 4
puts "=== DRV VIOLATORS ==="
report_check_types -max_slew -max_capacitance -max_fanout -violators -digits 4
puts "=== WNS / TNS ==="
report_wns -max -digits 4
report_tns -max -digits 4
report_wns -min -digits 4
report_tns -min -digits 4
puts {=== POWER (ui_in[5..7]=0) ===}
report_power -digits 6
'

run_sta_case "scan_r4_func_nom_tt" "$SKY130_LIB/sky130_fd_sc_hd__tt_025C_1v80.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/nom/tt_um_hust_apb_uart.nom.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$FUNC_TCL"

run_sta_case "scan_r4_func_nom_ss" "$SKY130_LIB/sky130_fd_sc_hd__ss_100C_1v60.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/nom/tt_um_hust_apb_uart.nom.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$FUNC_TCL"

run_sta_case "scan_r4_func_max_ss" "$SKY130_LIB/sky130_fd_sc_hd__ss_100C_1v60.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/max/tt_um_hust_apb_uart.max.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$FUNC_TCL"

run_sta_case "scan_r4_func_min_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/min/tt_um_hust_apb_uart.min.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$FUNC_TCL"

run_sta_case "scan_r4_func_max_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/max/tt_um_hust_apb_uart.max.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$FUNC_TCL"

# Also check case_analysis 0 on ui_in[5,7] only (leaving ui_in[6] unconstrained) + constraints_tt_scan.sdc to explain 387.24 vs 393 uW
FUNC_DIAG_TCL='
puts {=== POWER: case_analysis 0 on ui_in[5,7] only (ui_in[6] active) ===}
set_case_analysis 0 [get_ports {ui_in[5] ui_in[7]}]
report_power -digits 6
puts {=== POWER: case_analysis 0 on ui_in[5,6,7] ===}
set_case_analysis 0 [get_ports {ui_in[6]}]
report_power -digits 6
'
run_sta_case "scan_r4_power_diag_nom_tt" "$SKY130_LIB/sky130_fd_sc_hd__tt_025C_1v80.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/nom/tt_um_hust_apb_uart.nom.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$FUNC_DIAG_TCL"

# ---------------------------------------------------------------------------
# 2. Scan-R4 Scan Shift Mode (scan_shift_mode): ui_in[7]=1 (TM), ui_in[5]=1 (SE)
# ---------------------------------------------------------------------------
SHIFT_TCL='
set_case_analysis 1 [get_ports {ui_in[7] ui_in[5]}]
puts "=== SCAN SHIFT SETUP MAX (ALL) ==="
report_checks -path_delay max -fields {slew cap input_pins nets fanout} -digits 4
puts {=== SCAN SHIFT SETUP (SI ui_in[6] -> FF, FF -> FF, FF -> SO uo_out[7]) ===}
report_checks -from [get_ports {ui_in[6]}] -path_delay max -digits 4
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay max -digits 4
puts "=== SCAN SHIFT HOLD MIN (ALL) ==="
report_checks -path_delay min -fields {slew cap input_pins nets fanout} -digits 4
puts "=== SCAN SHIFT HOLD R2R ==="
report_checks -from [all_registers] -to [all_registers] -path_delay min -digits 4
puts "=== SCAN SHIFT HOLD FROM SI / TO SO ==="
report_checks -from [get_ports {ui_in[6]}] -path_delay min -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay min -digits 4
puts "=== SCAN SHIFT ALL VIOLATORS ==="
report_check_types -max_delay -min_delay -recovery -removal -max_slew -max_capacitance -max_fanout -violators -digits 4
puts "=== SCAN SHIFT POWER ==="
report_power -digits 6
'

run_sta_case "scan_r4_shift_max_ss" "$SKY130_LIB/sky130_fd_sc_hd__ss_100C_1v60.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/max/tt_um_hust_apb_uart.max.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$SHIFT_TCL"

run_sta_case "scan_r4_shift_min_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/min/tt_um_hust_apb_uart.min.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$SHIFT_TCL"

run_sta_case "scan_r4_shift_nom_tt" "$SKY130_LIB/sky130_fd_sc_hd__tt_025C_1v80.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/nom/tt_um_hust_apb_uart.nom.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$SHIFT_TCL"

# ---------------------------------------------------------------------------
# 3. IO Hold Boundary Stress Check (input_delay -min 0.0, output_delay -min 0.0)
#    Matching fa.html Slide 06 at min_ff_n40C_1v95
# ---------------------------------------------------------------------------
IO_MIN0_TCL='
set data_in [get_ports {ena rst_n ui_in[*] uio_in[*]}]
set_input_delay -min 0.0 -clock [get_clocks {clk}] $data_in
set_output_delay -min 0.0 -clock [get_clocks {clk}] [all_outputs]
puts "=== HOLD MIN R2R ==="
report_checks -from [all_registers] -to [all_registers] -path_delay min -digits 4
puts "=== HOLD MIN INPUT -> REG ==="
report_checks -from $data_in -to [all_registers] -path_delay min -digits 4
puts "=== HOLD MIN REG -> OUTPUT ==="
report_checks -from [all_registers] -to [all_outputs] -path_delay min -digits 4
puts "=== HOLD MIN OVERALL ==="
report_checks -path_delay min -digits 4
puts "=== MIN DELAY VIOLATORS ==="
report_check_types -min_delay -recovery -removal -violators -digits 4
'

run_sta_case "nonscan_opt_min0_min_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" \
  "$NS_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$NS_RUN/final/spef/min/tt_um_hust_apb_uart.min.spef" \
  "$NS_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$IO_MIN0_TCL"

run_sta_case "scan_r4_min0_min_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" \
  "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v" \
  "$SC_RUN/final/spef/min/tt_um_hust_apb_uart.min.spef" \
  "$SC_RUN/final/sdc/tt_um_hust_apb_uart.sdc" "$IO_MIN0_TCL"
