#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCAN_DIR="$ROOT/scan_dff_full_flow"
TT_DIR="$SCAN_DIR/tinytapeout_scan"
G6_DIR="$SCAN_DIR/g6_sta_lec"
G8_DIR="$SCAN_DIR/g8_post_pnr"
SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"

RUN_DIR="$TT_DIR/runs/wokwi"
NL_FILE="$RUN_DIR/final/nl/tt_um_hust_apb_uart.nl.v"
SDF_DIR="$RUN_DIR/final/sdf"

mkdir -p "$G8_DIR/questa_sdf"

echo "=== [G8.1] Post-P&R Structural Scan-Chain Verification (158/158) ==="
python3 "$SCAN_DIR/scripts/verify_scan_chain_struct.py" \
  --netlist "$NL_FILE" --expected-ffs 158 --mode chain | tee "$G8_DIR/post_pnr_scan_struct.log"

echo "=== [G8.2] Post-P&R Formal EQY (RTL <-> final/nl/tt_um_hust_apb_uart.nl.v @ test_mode=0, scan_en=0) ==="
python3 - << PY
src = open("$ROOT/build/eqy_post_pnr_v2/tt_um_hust_apb_uart_pnr.eqy").read()
matches = [l.strip().replace("gold-match ", "gold-match dut.") for l in src.splitlines() if l.strip().startswith("gold-match ")]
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
eqy -f "$G8_DIR/tt_pnr_scan.eqy" | tee "$G8_DIR/eqy_tt_pnr.log"

echo "=== [G8.3] Locate 5 Stage-1 CDC FF Instances in Post-P&R Scan Netlist ==="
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

echo "=== [G8.4] Questa Full-Timing SDF GLS (3 Corners x 3 Testbenches = 9 Runs) ==="
SDF_WORK="$G8_DIR/questa_sdf/work"
rm -rf "$SDF_WORK"
vlib "$SDF_WORK"
vlog -quiet -work "$SDF_WORK" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$NL_FILE" \
  "$ROOT/tb/tb_tt_tapeout.v" \
  "$ROOT/tb/tb_max_baud.v" \
  "$SCAN_DIR/tb/tb_scan_chain.v"

readarray -t CDC_IDS < "$G8_DIR/cdc_sync1_insts.txt"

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

    tcheck_do=""
    if [ "$tb" != "tb_scan_chain" ]; then
      for id in "${CDC_IDS[@]}"; do
        tcheck_do+="tcheck_set /$tb/dut/$id OFF; "
      done
    fi

    echo "=== Running $tb @ $corner ($flag) ==="
    vsim -c -quiet -t 1ps -lib "$SDF_WORK" "$opt_name" \
      -do "${tcheck_do}run -all; quit -f" > "${tb}_${corner}.log" 2>&1
    grep -E "SUMMARY|PASS|FAIL|Error|Fatal" "${tb}_${corner}.log" | tail -n 5
    err_cnt=$(grep -cE '^# \*\* (Error|Fatal):' "${tb}_${corner}.log" || true)
    echo "Sync timing errors: $err_cnt"
    if [ "$err_cnt" -ne 0 ] || grep -qE "FAIL=[1-9]|\[FAIL\]|Fatal|\*\* Error:" "${tb}_${corner}.log" || ! grep -qE "SUMMARY|PASS" "${tb}_${corner}.log"; then
      echo "ERROR in $tb @ $corner!" >&2
      exit 1
    fi
  done
done

rm -rf "$SDF_WORK"
echo "=== G8 CHIP-LEVEL COMPLETE (EQY + 9/9 SDF PASS) ==="
