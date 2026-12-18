#!/usr/bin/env bash
set -euo pipefail

ROOT="/home/vietanh/Downloads/code/UART/UART"
OUT_DIR="$ROOT/doc/reports/fa_html_audit/vcd_power"
TMP_DIR="/tmp/fa_html_audit_work"
STA_BIN="/nix/store/xm73qknd8ykzyzm5y8813w3r5r6996hv-opensta/bin/sta"
QUESTA_BIN="/home/vietanh/altera_lite/25.1std/questa_fse/bin"
export PATH="$QUESTA_BIN:$PATH"

SKY130_HD="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd"
SKY130_LIB="$SKY130_HD/lib"

NS_RUN="$ROOT/nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi"
NS_CDC="$ROOT/nonscan_opt_full_flow/g8_post_pnr/cdc_sync1_insts.txt"
SC_RUN="$ROOT/scan_dff_full_flow/tinytapeout_scan/runs/wokwi"
SC_CDC="$ROOT/scan_dff_full_flow/g8_post_pnr/cdc_sync1_insts.txt"

mkdir -p "$OUT_DIR" "$TMP_DIR"

compile_design() {
  local design="$1"
  local nl_file="$2"
  local work_dir="$TMP_DIR/work_${design}"

  rm -rf "$work_dir"
  vlib "$work_dir"
  vlog -quiet -work "$work_dir" \
    "$SKY130_HD/verilog/primitives.v" \
    "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
    "$nl_file" \
    "$ROOT/tb/tb_tt_tapeout.v" \
    "$ROOT/tb/tb_max_baud.v"
}

run_one_vcd_and_power() {
  local design="$1"
  local run_dir="$2"
  local cdc_file="$3"
  local tb="$4"
  local extra_sdc="$5"

  local work_dir="$TMP_DIR/work_${design}"
  local nl_file="$run_dir/final/nl/tt_um_hust_apb_uart.nl.v"
  local sdc_file="$run_dir/final/sdc/tt_um_hust_apb_uart.sdc"
  local sdf_tt="$run_dir/final/sdf/nom_tt_025C_1v80/tt_um_hust_apb_uart__nom_tt_025C_1v80.sdf"
  local tag="${design}_${tb}"
  local vcd_file="$TMP_DIR/${tag}.vcd"
  local sim_log="$OUT_DIR/sim_${tag}.log"
  local opt_name="${tag}_opt"

  echo "=== [1/2] Questa Post-Layout SDF VCD Dump: $tag ==="
  vopt +acc -suppress 2685,2718 -work "$work_dir" "$tb" \
    -sdftyp "/${tb}/dut=${sdf_tt}" -o "$opt_name" > "$OUT_DIR/vopt_${tag}.log" 2>&1

  local tcheck_do=""
  while IFS= read -r id; do
    [ -z "$id" ] && continue
    tcheck_do+="tcheck_set /${tb}/dut/${id} OFF; "
  done < "$cdc_file"

  vsim -c -quiet -t 1ps -lib "$work_dir" "$opt_name" \
    -do "${tcheck_do}vcd file ${vcd_file}; vcd add -r /${tb}/dut/*; run -all; vcd flush; quit -f" \
    > "$sim_log" 2>&1

  local err_cnt
  err_cnt=$(grep -cE '^# \*\* (Error|Fatal):' "$sim_log" || true)
  if [ "$err_cnt" -ne 0 ] || grep -qE "FAIL=[1-9]|\[FAIL\]|Fatal" "$sim_log" || ! grep -qE "SUMMARY|PASS" "$sim_log"; then
    echo "ERROR: Simulation failed for $tag (err_cnt=$err_cnt)" >&2
    tail -n 20 "$sim_log" >&2
    exit 1
  fi
  local vcd_bytes
  vcd_bytes=$(stat -c %s "$vcd_file")
  echo "  Sim PASS (0 sync errors), VCD size = ${vcd_bytes} bytes"

  echo "=== [2/2] OpenSTA 2.7.0 3-Corner VCD Power: $tag ==="
  for corner_spec in \
    "nom_ss_100C_1v60:sky130_fd_sc_hd__ss_100C_1v60.lib:nom" \
    "nom_tt_025C_1v80:sky130_fd_sc_hd__tt_025C_1v80.lib:nom" \
    "max_ff_n40C_1v95:sky130_fd_sc_hd__ff_n40C_1v95.lib:max"; do
    IFS=':' read -r corner lib_name spef_kind <<< "$corner_spec"
    local spef_file="$run_dir/final/spef/${spef_kind}/tt_um_hust_apb_uart.${spef_kind}.spef"
    local pwr_tcl="$OUT_DIR/sta_${tag}_${corner}.tcl"
    local pwr_log="$OUT_DIR/sta_${tag}_${corner}.log"

    cat > "$pwr_tcl" << EOF
read_liberty "$SKY130_LIB/$lib_name"
read_verilog "$nl_file"
link_design tt_um_hust_apb_uart
read_spef "$spef_file"
read_sdc "$sdc_file"
$extra_sdc
read_vcd -scope "${tb}/dut" "$vcd_file"
puts "=== ACTIVITY ANNOTATION ==="
report_activity_annotation
puts "=== VCD POWER ($corner) ==="
report_power -digits 6
exit
EOF
    "$STA_BIN" -no_splash -exit "$pwr_tcl" > "$pwr_log" 2>&1
    local ann_line tot_line unann_cnt
    ann_line=$(grep -E "Annotated|annotated|unannotated" "$pwr_log" | head -n 3 | tr '\n' '; ')
    unann_cnt=$(awk '/^unannotated/{print $2}' "$pwr_log" | tail -n 1)
    if [ "${unann_cnt:-9999}" -ne 0 ]; then
      echo "ERROR: Unannotated pins = ${unann_cnt:-unknown} in $pwr_log" >&2
      exit 1
    fi
    tot_line=$(grep -E "^Total\s+" "$pwr_log" | tail -n 1)
    echo "  [$corner] $ann_line | $tot_line"
  done

  rm -f "$vcd_file"
}

compile_design "nonscan_opt" "$NS_RUN/final/nl/tt_um_hust_apb_uart.nl.v"
run_one_vcd_and_power "nonscan_opt" "$NS_RUN" "$NS_CDC" "tb_tt_tapeout" ""
run_one_vcd_and_power "nonscan_opt" "$NS_RUN" "$NS_CDC" "tb_max_baud" ""

compile_design "scan_r4" "$SC_RUN/final/nl/tt_um_hust_apb_uart.nl.v"
# Lock DFT ports to mission mode (0) to match functional VCD simulation cleanly
run_one_vcd_and_power "scan_r4" "$SC_RUN" "$SC_CDC" "tb_tt_tapeout" "set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]"
run_one_vcd_and_power "scan_r4" "$SC_RUN" "$SC_CDC" "tb_max_baud" "set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]"

rm -rf "$TMP_DIR/work_nonscan_opt" "$TMP_DIR/work_scan_r4"
echo "=== VCD POWER 12 RUNS COMPLETE ==="
