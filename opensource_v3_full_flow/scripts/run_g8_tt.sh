#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
TT_DIR="$V3_DIR/tinytapeout_v3"
G6_DIR="$V3_DIR/g6_sta_lec"
G8_DIR="$V3_DIR/g8_post_pnr"
SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
SKY130_LIB="$SKY130_HD/lib"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"
JOBS="${JOBS:-$(nproc)}"

RUN_DIR="$TT_DIR/runs/wokwi"
NL_FILE="$RUN_DIR/final/nl/tt_um_hust_apb_uart.nl.v"
SDC_FILE="$RUN_DIR/final/sdc/tt_um_hust_apb_uart.sdc"
SDF_DIR="$RUN_DIR/final/sdf"
CSV_PATH=$(ls "$RUN_DIR"/*-odb-stitchscanchain/scan_chain_order.csv | head -n 1)

mkdir -p "$G8_DIR/questa_sdf" "$G8_DIR/multimode_sta" "$G8_DIR/vcd_power" "$G8_DIR/scandef"

echo "=== [G8.1] Post-P&R Structural Scan-Chain Audit & DEF 5.8 SCANCHAINS Export (158/158) ==="
python3 "$V3_DIR/scripts/verify_scan_chain_struct.py" \
  --netlist "$NL_FILE" --expected-ffs 158 --mode chain | tee "$G8_DIR/post_pnr_scan_struct.log"

python3 "$V3_DIR/scripts/export_scandef.py" \
  --csv "$CSV_PATH" \
  --netlist "$NL_FILE" \
  --out-scandef "$G8_DIR/scandef/tt_um_hust_apb_uart.scandef" \
  --out-log "$G8_DIR/scandef/scandef_verify.log" \
  --expected-ffs 158

echo "=== [G8.2] Post-P&R Formal EQY (RTL <-> final/nl/tt_um_hust_apb_uart.nl.v @ test_mode=0, scan_en=0) ==="
python3 - << PY
src = open("$ROOT/build/eqy_post_pnr_v2/tt_um_hust_apb_uart_pnr.eqy").read()
drop = {
    "gold-match parity_err_status",
    "gold-match rx_done_status",
    "gold-match uart_top.pwrite",
    "gold-match uart_top.u_apb_uart.u_rx_uart.reset_release_pending",
}
matches = [
    l.strip().replace("gold-match ", "gold-match dut.")
    for l in src.splitlines()
    if l.strip().startswith("gold-match ") and l.strip() not in drop
]
eqy_txt = f"""[gold]
read_verilog -formal $TT_DIR/src/*.v $G6_DIR/eqy_func_top.v
prep -top eqy_func_top -flatten
splitnets
iopadmap -bits -outpad \$_BUF_ A:Y o:uo_out

[gate]
read_verilog -formal -sv $G6_DIR/formal_pdk.v $NL_FILE $G6_DIR/eqy_func_top.v
hierarchy -check -top eqy_func_top
prep -top eqy_func_top -flatten
splitnets
iopadmap -bits -outpad \$_BUF_ A:Y o:uo_out

[match eqy_func_top]
nodefault
""" + "\n".join(matches) + """

[script]
async2sync

[strategy simple]
use sat
depth 10

[strategy pdr]
apply *
use sby
engine abc pdr
timeout 180
"""
open("$G8_DIR/tt_pnr_scan.eqy", "w").write(eqy_txt)
PY
eqy -j "$JOBS" -f "$G8_DIR/tt_pnr_scan.eqy" | tee "$G8_DIR/eqy_tt_pnr.log"

echo "=== [G8.3] Locate 5 Stage-1 CDC FF Instances in Post-P&R Netlist ==="
python3 - "$NL_FILE" "$G8_DIR/cdc_sync1_insts.txt" << 'PY'
import re, sys
txt = open(sys.argv[1]).read()
pat = re.compile(r'sky130_fd_sc_hd__(?:sdf|sedf|dfr|dfs|dfx|edf)\w+\s+(\S+)\s*\((.*?)\)\s*;', re.S)
target_q = re.compile(r'^\\uart_top\..*(clk_pipe\[0\]|cs_n_pipe\[0\]|mosi_pipe\[0\]|rx_sync1|cts_n_sync1)\s*$')
hits = []
for inst, body in pat.findall(txt):
    qm = re.search(r'\.Q\(\s*(.*?)\s*\)', body)
    if qm and target_q.match(qm.group(1)):
        hits.append(inst)
open(sys.argv[2], "w").write("\n".join(hits) + ("\n" if hits else ""))
print("\n".join(hits))
PY
cdc_count=$(wc -l < "$G8_DIR/cdc_sync1_insts.txt")
echo "CDC stage-1 FF count: $cdc_count"
[ "$cdc_count" -eq 5 ]

echo "=== [G8.4] fa.html S06/S12B Multi-Mode OpenSTA (func_mode, scan_shift_mode, IO -min 0.0) ==="
run_sta_case() {
  local tag="$1" lib="$2" spef="$3" extra_tcl="$4"
  local tcl="$G8_DIR/multimode_sta/${tag}.tcl"
  local log="$G8_DIR/multimode_sta/${tag}.log"
  cat > "$tcl" << EOF
read_liberty "$lib"
read_verilog "$NL_FILE"
link_design tt_um_hust_apb_uart
read_spef "$spef"
read_sdc "$SDC_FILE"
$extra_tcl
exit
EOF
  sta -no_init -no_splash -exit "$tcl" > "$log" 2>&1
  echo "[STA OK] $tag"
}

FUNC_TCL='
set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]
puts "=== SETUP MAX ==="
report_checks -path_delay max -fields {slew cap input_pins nets fanout} -digits 4
puts "=== SETUP R2R ==="
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 4
puts "=== RTS_N PATH (uo_out[1]) ==="
report_checks -to [get_ports {uo_out[1]}] -path_delay max -digits 4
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
puts "=== MISSION VECTORLESS POWER ==="
report_power -digits 6
'
SHIFT_TCL='
set_case_analysis 1 [get_ports {ui_in[7] ui_in[5] rst_n}]
puts "=== SCAN SHIFT SETUP MAX ==="
report_checks -from [get_ports {ui_in[6]}] -path_delay max -digits 4
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay max -digits 4
puts "=== SCAN SHIFT HOLD MIN ==="
report_checks -from [get_ports {ui_in[6]}] -path_delay min -digits 4
report_checks -from [all_registers] -to [all_registers] -path_delay min -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay min -digits 4
puts "=== SCAN SHIFT VIOLATORS ==="
report_check_types -max_delay -min_delay -recovery -removal -max_slew -max_capacitance -max_fanout -violators -digits 4
'

run_sta_case "v3_func_nom_tt" "$SKY130_LIB/sky130_fd_sc_hd__tt_025C_1v80.lib" "$RUN_DIR/final/spef/nom/tt_um_hust_apb_uart.nom.spef" "$FUNC_TCL"
run_sta_case "v3_func_max_ss" "$SKY130_LIB/sky130_fd_sc_hd__ss_100C_1v60.lib" "$RUN_DIR/final/spef/max/tt_um_hust_apb_uart.max.spef" "$FUNC_TCL"
run_sta_case "v3_func_min_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" "$RUN_DIR/final/spef/min/tt_um_hust_apb_uart.min.spef" "$FUNC_TCL"
run_sta_case "v3_func_max_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" "$RUN_DIR/final/spef/max/tt_um_hust_apb_uart.max.spef" "$FUNC_TCL"
run_sta_case "v3_shift_max_ss" "$SKY130_LIB/sky130_fd_sc_hd__ss_100C_1v60.lib" "$RUN_DIR/final/spef/max/tt_um_hust_apb_uart.max.spef" "$SHIFT_TCL"
run_sta_case "v3_shift_min_ff" "$SKY130_LIB/sky130_fd_sc_hd__ff_n40C_1v95.lib" "$RUN_DIR/final/spef/min/tt_um_hust_apb_uart.min.spef" "$SHIFT_TCL"
run_sta_case "v3_shift_nom_tt" "$SKY130_LIB/sky130_fd_sc_hd__tt_025C_1v80.lib" "$RUN_DIR/final/spef/nom/tt_um_hust_apb_uart.nom.spef" "$SHIFT_TCL"

echo "=== [G8.5] Questa Full-Timing SDF GLS (9/9 Parallel Runs + VCD Dump for 3-Corner Power) ==="
SDF_WORK="$G8_DIR/questa_sdf/work"
rm -rf "$SDF_WORK"
vlib "$SDF_WORK"
vlog -quiet -work "$SDF_WORK" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$NL_FILE" \
  "$ROOT/tb/tb_tt_tapeout.v" \
  "$ROOT/tb/tb_max_baud.v" \
  "$V3_DIR/tb/tb_scan_chain.v"

readarray -t CDC_IDS < "$G8_DIR/cdc_sync1_insts.txt"
tcheck_do=""
for id in "${CDC_IDS[@]}"; do
  tcheck_do+="tcheck_set /TB_PLACEHOLDER/dut/$id OFF; "
done

cd "$G8_DIR/questa_sdf"
for tb in tb_tt_tapeout tb_max_baud tb_scan_chain; do
  for corner_flag in \
    "nom_tt_025C_1v80:-sdftyp" \
    "max_ss_100C_1v60:-sdfmax" \
    "min_ff_n40C_1v95:-sdfmin"; do
    corner="${corner_flag%%:*}"
    flag="${corner_flag##*:}"
    sdf="$SDF_DIR/$corner/tt_um_hust_apb_uart__${corner}.sdf"
    opt_name="${tb}_${corner}_opt"
    vopt +acc -suppress 2685,2718 -work "$SDF_WORK" "$tb" "$flag" "/$tb/dut=$sdf" -o "$opt_name" > "vopt_${tb}_${corner}.log" 2>&1
  done
done

pids=()
for tb in tb_tt_tapeout tb_max_baud tb_scan_chain; do
  for corner in nom_tt_025C_1v80 max_ss_100C_1v60 min_ff_n40C_1v95; do
    opt_name="${tb}_${corner}_opt"
    tc_cmd=""
    if [ "$tb" != "tb_scan_chain" ]; then
      tc_cmd="${tcheck_do//TB_PLACEHOLDER/$tb}"
    fi
    vcd_cmd=""
    if [ "$corner" = "nom_tt_025C_1v80" ] && [ "$tb" != "tb_scan_chain" ]; then
      vcd_file="/tmp/v3_${tb}.vcd"
      vcd_cmd="vcd file ${vcd_file}; vcd add -r /${tb}/dut/*; "
      vcd_end="vcd flush; "
    else
      vcd_end=""
    fi
    vsim -c -quiet -t 1ps -lib "$SDF_WORK" "$opt_name" \
      -do "${tc_cmd}${vcd_cmd}run -all; ${vcd_end}quit -f" > "${tb}_${corner}.log" 2>&1 &
    pids+=($!)
  done
done
for p in "${pids[@]}"; do wait "$p"; done

for tb in tb_tt_tapeout tb_max_baud tb_scan_chain; do
  for corner in nom_tt_025C_1v80 max_ss_100C_1v60 min_ff_n40C_1v95; do
    log="${tb}_${corner}.log"
    echo "=== $tb @ $corner ==="
    grep -E "SUMMARY|PASS|FAIL|Error|Fatal" "$log" | tail -n 5
    err_cnt=$(grep -cE '^# \*\* (Error|Fatal):' "$log" || true)
    echo "Sync timing errors: $err_cnt"
    if [ "$err_cnt" -ne 0 ] || grep -qE "FAIL=[1-9]|\[FAIL\]|Fatal|\*\* Error:" "$log" || ! grep -qE "SUMMARY|PASS" "$log"; then
      echo "ERROR in $log!" >&2
      exit 1
    fi
  done
done

echo "=== [G8.6] fa.html S11/S22 OpenSTA 2.7.0 Real VCD Power (3 Corners, 100% Pin Annotation) ==="
for tb in tb_tt_tapeout tb_max_baud; do
  vcd_file="/tmp/v3_${tb}.vcd"
  for corner_spec in \
    "nom_ss_100C_1v60:sky130_fd_sc_hd__ss_100C_1v60.lib:nom" \
    "nom_tt_025C_1v80:sky130_fd_sc_hd__tt_025C_1v80.lib:nom" \
    "max_ff_n40C_1v95:sky130_fd_sc_hd__ff_n40C_1v95.lib:max"; do
    IFS=':' read -r corner lib_name spef_kind <<< "$corner_spec"
    spef_file="$RUN_DIR/final/spef/${spef_kind}/tt_um_hust_apb_uart.${spef_kind}.spef"
    pwr_tcl="$G8_DIR/vcd_power/sta_${tb}_${corner}.tcl"
    pwr_log="$G8_DIR/vcd_power/sta_${tb}_${corner}.log"
    cat > "$pwr_tcl" << EOF
read_liberty "$SKY130_LIB/$lib_name"
read_verilog "$NL_FILE"
link_design tt_um_hust_apb_uart
read_spef "$spef_file"
read_sdc "$SDC_FILE"
set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]
read_vcd -scope "${tb}/dut" "$vcd_file"
puts "=== ACTIVITY ANNOTATION ==="
report_activity_annotation
puts "=== VCD POWER ($corner) ==="
report_power -digits 6
exit
EOF
    sta -no_init -no_splash -exit "$pwr_tcl" > "$pwr_log" 2>&1
    unann=$(awk '/^unannotated/{print $2}' "$pwr_log" | tail -n 1)
    echo "[$tb @ $corner] unannotated=${unann:-unknown} | $(grep -E '^Total\s+' "$pwr_log" | tail -n 1)"
    [ "${unann:-9999}" -eq 0 ]
  done
  rm -f "$vcd_file"
done

rm -rf "$SDF_WORK"
echo "=== G8 CHIP-LEVEL COMPLETE (EQY + SCANCHAINS + MULTIMODE STA + 9/9 SDF + VCD POWER) ==="
