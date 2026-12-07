#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCAN_DIR="$ROOT/scan_dff_full_flow"
RTL_DIR="$SCAN_DIR/rtl"
G6_DIR="$SCAN_DIR/g6_sta_lec"
IP_DIR="$SCAN_DIR/apb_uart_standalone"
PUB_DIR="$ROOT/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests"
SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export PDK_ROOT="/home/vietanh/.ciel"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"

mkdir -p "$IP_DIR/gls_sdf_20x3"

cp "$ROOT/build/g8_apb_uart_pnr_v2/apb_uart_pnr.sdc" "$IP_DIR/apb_uart_pnr.sdc"

cat > "$IP_DIR/config.json" << EOF
{
  "DESIGN_NAME": "apb_uart",
  "DFT_SCAN_MODE": "tied",
  "VERILOG_FILES": [
    "$RTL_DIR/apb_uart.v",
    "$RTL_DIR/apb_regs.v",
    "$RTL_DIR/rx_uart.v",
    "$RTL_DIR/rx_baud_gen.v",
    "$RTL_DIR/rx_controller.v",
    "$RTL_DIR/tick_cnt.v",
    "$RTL_DIR/bit_cnt.v",
    "$RTL_DIR/tx_uart.v",
    "$RTL_DIR/tx_baud_gen.v",
    "$RTL_DIR/tx_controller.v",
    "$RTL_DIR/tx_bit_cnt.v",
    "$RTL_DIR/tx_tick_cnt.v"
  ],
  "SYNTH_STRATEGY": "AREA 0",
  "EXTRA_EXCLUDED_CELLS": [
    "sky130_fd_sc_hd__clkdlybuf*",
    "sky130_fd_sc_hd__sdfrbp*",
    "sky130_fd_sc_hd__sdfsbp*",
    "sky130_fd_sc_hd__sdfxbp*",
    "sky130_fd_sc_hd__sedfxbp*",
    "sky130_fd_sc_hd__sdfbb*",
    "sky130_fd_sc_hd__dfrbp*",
    "sky130_fd_sc_hd__dfsbp*",
    "sky130_fd_sc_hd__dfxbp*",
    "sky130_fd_sc_hd__edfxbp*"
  ],
  "CLOCK_PORT": "pclk",
  "CLOCK_PERIOD": 40,
  "PNR_SDC_FILE": "$IP_DIR/apb_uart_pnr.sdc",
  "SIGNOFF_SDC_FILE": "$IP_DIR/apb_uart_pnr.sdc",
  "RSZ_CORNERS": ["nom_tt_025C_1v80", "max_ss_100C_1v60", "min_ff_n40C_1v95"],
  "CTS_ROOT_BUFFER": "sky130_fd_sc_hd__clkbuf_4",
  "CTS_CLK_BUFFERS": ["sky130_fd_sc_hd__clkbuf_4", "sky130_fd_sc_hd__clkbuf_2"],
  "CTS_MAX_CAP": 0.04,
  "FP_SIZING": "relative",
  "FP_CORE_UTIL": 45,
  "PL_TARGET_DENSITY_PCT": 65,
  "PL_RESIZER_HOLD_SLACK_MARGIN": 0.1,
  "GRT_RESIZER_HOLD_SLACK_MARGIN": 0.05,
  "RUN_POST_GRT_DESIGN_REPAIR": 1,
  "RUN_POST_GRT_RESIZER_TIMING": 1,
  "DESIGN_REPAIR_MAX_SLEW_PCT": 40,
  "GRT_DESIGN_REPAIR_MAX_SLEW_PCT": 45,
  "RUN_LINTER": 0,
  "RUN_KLAYOUT_DRC": 0,
  "RUN_MAGIC_DRC": 0,
  "RUN_LVS": 0
}
EOF

echo "=== [Ext.1] Hardening standalone apb_uart with 118/118 Scan-DFFs ==="
rm -rf "$IP_DIR/runs/v2_scan_pnr"
mkdir -p "$IP_DIR/runs/v2_scan_pnr"
python "$SCAN_DIR/scripts/dft_scan_librelane_flow.py" \
  --pdk-root "$PDK_ROOT" --pdk sky130A --design-dir "$IP_DIR" --run-tag v2_scan_pnr --overwrite \
  --force-run-dir "$IP_DIR/runs/v2_scan_pnr" "$IP_DIR/config.json" | tee "$IP_DIR/harden.log"

NL_FILE="$IP_DIR/runs/v2_scan_pnr/final/nl/apb_uart.nl.v"
SDF_DIR="$IP_DIR/runs/v2_scan_pnr/final/sdf"

python3 "$SCAN_DIR/scripts/verify_scan_chain_struct.py" \
  --netlist "$NL_FILE" --expected-ffs 118 --mode tied | tee "$IP_DIR/post_pnr_scan_struct.log"

echo "=== [Ext.2] Standalone apb_uart Post-P&R Formal EQY ==="
sed -e "s|/home/vietanh/Downloads/code/UART/UART/rtl/|$RTL_DIR/|g" \
    -e "s|/home/vietanh/Downloads/code/UART/UART/build/g4_g6_v2/formal_pdk.v|$G6_DIR/formal_pdk.v|g" \
    -e "s|/home/vietanh/Downloads/code/UART/UART/build/g8_apb_uart_pnr_v2/runs/v2_pnr/final/nl/apb_uart.nl.v|$NL_FILE|g" \
    "$ROOT/build/eqy_post_pnr_v2/apb_uart_pnr.eqy" > "$IP_DIR/apb_uart_pnr.eqy"
eqy -f "$IP_DIR/apb_uart_pnr.eqy" | tee "$IP_DIR/eqy_apb_pnr.log"

echo "=== [Ext.3] Locate 2 Stage-1 CDC FF Instances in apb_uart.nl.v ==="
python3 - "$NL_FILE" "$IP_DIR/gls_sdf_20x3/cdc_sync1_insts.txt" << 'PY'
import re, sys
txt = open(sys.argv[1]).read()
pat = re.compile(r'sky130_fd_sc_hd__(?:sdf|sedf|dfr|dfs|dfx|edf)\w+\s+(\S+)\s*\((.*?)\)\s*;', re.S)
target_q = re.compile(r'^\\u_(?:rx|tx)_uart\..*(?:rx_sync1|cts_n_sync1)\s*$')
hits = []
for inst, body in pat.findall(txt):
    qm = re.search(r'\.Q\(\s*(.*?)\s*\)', body)
    if qm and target_q.match(qm.group(1)):
        hits.append(inst)
open(sys.argv[2], "w").write("\n".join(hits) + ("\n" if hits else ""))
print("\n".join(hits))
PY
cdc_cnt=$(wc -l < "$IP_DIR/gls_sdf_20x3/cdc_sync1_insts.txt")
[ "$cdc_cnt" -eq 2 ]
readarray -t CDC_IDS < "$IP_DIR/gls_sdf_20x3/cdc_sync1_insts.txt"

echo "=== [Ext.4] Standalone apb_uart 60/60 SDF GLS (20 public x 3 corners) ==="
GLS_WORK="$IP_DIR/gls_sdf_20x3/work"
rm -rf "$GLS_WORK"
vlib "$GLS_WORK"
vlog -quiet -work "$GLS_WORK" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$NL_FILE"
(
  cd "$PUB_DIR"
  vlog -sv -mfcu -quiet -work "$GLS_WORK" -f files.f
)

tcheck_do=""
for id in "${CDC_IDS[@]}"; do
  tcheck_do+="tcheck_set /tb_top/dut/$id OFF; "
done

SUMMARY="$IP_DIR/gls_sdf_20x3/summary_60.csv"
echo "corner,test,checks,errors,result" > "$SUMMARY"
npass=0
nfail=0

for corner_flag in \
  "nom_tt_025C_1v80:-sdftyp:tt" \
  "max_ss_100C_1v60:-sdfmax:ss" \
  "min_ff_n40C_1v95:-sdfmin:ff"; do
  corner="${corner_flag%%:*}"
  rest="${corner_flag#*:}"
  flag="${rest%%:*}"
  tag="${rest##*:}"
  sdf="$SDF_DIR/$corner/apb_uart__${corner}.sdf"
  opt_name="tb_opt_${tag}"
  vopt +acc -suppress 2685,2718,2732 -work "$GLS_WORK" tb_top "$flag" "/tb_top/dut=$sdf" -o "$opt_name" > "$IP_DIR/gls_sdf_20x3/vopt_${tag}.log" 2>&1

  for t in $(cat "$PUB_DIR/suites/public.txt"); do
    rdir="$IP_DIR/gls_sdf_20x3/${corner}_${t}"
    rm -rf "$rdir"
    mkdir -p "$rdir"
    echo 2 > "$rdir/sim.status"
    (
      cd "$rdir"
      vsim -c -quiet -t 1ps -suppress 2685,2718,2732 -lib "$GLS_WORK" "$opt_name" \
        +TEST="$t" +SEED=1 -l transcript \
        -do "${tcheck_do}onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1
    ); rc=$?
    ce=$(sed -nE 's/^# (PASS|FAIL) [^ ]+ checks=([0-9]+) errors=([0-9]+).*/\2,\3/p' "$rdir/sim.log" | tail -1)
    [ -n "$ce" ] || ce=","
    sync_err=$(grep -cE '^# \*\* (Error|Fatal):' "$rdir/sim.log" || true)
    if [ "$rc" -eq 0 ] && [ "$sync_err" -eq 0 ] && grep -qE "^# PASS $t( |$)" "$rdir/sim.log"; then
      res=PASS
      npass=$((npass + 1))
    else
      res=FAIL
      nfail=$((nfail + 1))
      echo "FAIL $corner $t rc=$rc sync_err=$sync_err"
    fi
    echo "$corner,$t,$ce,$res" >> "$SUMMARY"
    rm -rf "$rdir"
  done
done
rm -rf "$GLS_WORK"
echo "Standalone apb_uart Scan-DFF SDF GLS: $npass/60 PASS ($nfail FAIL)"
[ "$npass" -eq 60 ] && [ "$nfail" -eq 0 ]
