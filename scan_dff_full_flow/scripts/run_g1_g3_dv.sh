#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCAN_DIR="$ROOT/scan_dff_full_flow"
RTL_DIR="$SCAN_DIR/rtl"
OUT_DIR="$SCAN_DIR/g1_g3_dv"
PUB_DIR="$ROOT/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests"
mkdir -p "$OUT_DIR"

export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$HOME/miniconda3/bin:$PATH"

APBUART_RTL=(
  "$RTL_DIR/apb_regs.v"
  "$RTL_DIR/apb_uart.v"
  "$RTL_DIR/bit_cnt.v"
  "$RTL_DIR/rx_baud_gen.v"
  "$RTL_DIR/rx_controller.v"
  "$RTL_DIR/rx_uart.v"
  "$RTL_DIR/tick_cnt.v"
  "$RTL_DIR/tx_baud_gen.v"
  "$RTL_DIR/tx_bit_cnt.v"
  "$RTL_DIR/tx_controller.v"
  "$RTL_DIR/tx_tick_cnt.v"
  "$RTL_DIR/tx_uart.v"
)

ALL_TT_RTL=(
  "${APBUART_RTL[@]}"
  "$RTL_DIR/spi2apb.v"
  "$RTL_DIR/top_uart.v"
  "$RTL_DIR/tt_um_hust_apb_uart.v"
)

echo "=== [G1] Verilator strict --lint-only -Wall ==="
{
  verilator --lint-only -Wall --top-module apb_uart "${APBUART_RTL[@]}"
  echo "Verilator apb_uart: PASS (0 warnings)"
  verilator --lint-only -Wall --top-module top_uart "${APBUART_RTL[@]}" "$RTL_DIR/spi2apb.v" "$RTL_DIR/top_uart.v"
  echo "Verilator top_uart: PASS (0 warnings)"
  verilator --lint-only -Wall --top-module tt_um_hust_apb_uart "${ALL_TT_RTL[@]}"
  echo "Verilator tt_um_hust_apb_uart: PASS (0 warnings)"
} | tee "$OUT_DIR/g1_verilator_lint.log"

echo "=== [G1] Static synthesizability grep checks ==="
if grep -rnE "\binitial\b|\$display|\$finish|sky130_" "$RTL_DIR"/*.v; then
  echo "ERROR: non-synthesizable construct or sky130_ cell found in RTL!" >&2
  exit 1
fi
echo "Static RTL check: PASS (0 violations)" | tee "$OUT_DIR/g1_static_check.log"

echo "=== [G2] Running Icarus Verilog 6 suites ==="
bash "$SCAN_DIR/tb/run_icarus_g2.sh"

echo "=== [G3] Running Questa Full Regression (SUITE=all: 128 tests) ==="
QUESTA_WORK="$OUT_DIR/questa_rtl_work"
rm -rf "$QUESTA_WORK"
mkdir -p "$QUESTA_WORK"
vlib "$QUESTA_WORK/work"
(
  cd "$PUB_DIR"
  LC_ALL=C vlog -sv -mfcu -lint -quiet -work "$QUESTA_WORK/work" -f files_hidden.f "${APBUART_RTL[@]}" > "$OUT_DIR/g3_vlog.log" 2>&1
)
if grep -qE "^\*\* (Warning|Error)" "$OUT_DIR/g3_vlog.log"; then
  cat "$OUT_DIR/g3_vlog.log"
  exit 1
fi

SUMMARY="$OUT_DIR/g3_questa_128_summary.csv"
echo "test,seed,checks,errors,result,seconds" > "$SUMMARY"
npass=0
nfail=0
t0=$(date +%s)
for t in $(grep -vE '^\s*(#|$)' "$PUB_DIR/suites/all.txt" | awk '{print $1}'); do
  rdir="$OUT_DIR/questa_runs/run_${t}_1"
  rm -rf "$rdir"
  mkdir -p "$rdir"
  echo 2 > "$rdir/sim.status"
  ts=$(date +%s)
  (
    cd "$rdir"
    LC_ALL=C vsim -c -quiet -suppress 2685,2718 -lib "$QUESTA_WORK/work" tb_top +TEST="$t" +SEED=1 \
      -l transcript -do "onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1
  ); rc=$?
  sec=$(( $(date +%s) - ts ))
  ce=$(sed -nE 's/^# (PASS|FAIL) [^ ]+ checks=([0-9]+) errors=([0-9]+).*/\2,\3/p' "$rdir/sim.log" | tail -1)
  [ -n "$ce" ] || ce=","
  if [ "$rc" -eq 0 ] && grep -qE "^# PASS $t( |$)" "$rdir/sim.log" && ! grep -qE "^# (\*\* (Error|Fatal)|FAIL)" "$rdir/sim.log"; then
    res=PASS
    npass=$((npass + 1))
  else
    res=FAIL
    nfail=$((nfail + 1))
    echo "FAIL $t rc=$rc"
  fi
  echo "$t,1,$ce,$res,$sec" >> "$SUMMARY"
done
echo "G3 Questa SUITE=all: PASS=$npass FAIL=$nfail total=$(( $(date +%s) - t0 ))s" | tee "$OUT_DIR/g3_questa_summary.txt"
rm -rf "$OUT_DIR/questa_runs" "$QUESTA_WORK"
[ "$nfail" -eq 0 ]
