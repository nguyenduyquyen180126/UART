#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
RTL_DIR="$V3_DIR/rtl"
OUT_DIR="$V3_DIR/g1_g3_dv"
PUB_DIR="$ROOT/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests"
mkdir -p "$OUT_DIR"

export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$HOME/miniconda3/bin:$PATH"
JOBS="${JOBS:-$(nproc)}"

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

echo "=== [G1.0] Verify 14 core RTL modules match latest $ROOT/rtl ==="
for f in apb_regs.v apb_uart.v bit_cnt.v rx_baud_gen.v rx_controller.v rx_uart.v spi2apb.v tick_cnt.v top_uart.v tx_baud_gen.v tx_bit_cnt.v tx_controller.v tx_tick_cnt.v tx_uart.v; do
  diff -u "$ROOT/rtl/$f" "$RTL_DIR/$f"
done
echo "14/14 core RTL files match latest rtl/ byte-for-byte." | tee "$OUT_DIR/g1_rtl_diff.log"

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
bash "$V3_DIR/tb/run_icarus_g2.sh"

echo "=== [G3] Running Questa Full Regression (SUITE=all: 128 tests, parallel=$JOBS, with coverage) ==="
QUESTA_WORK="$OUT_DIR/questa_rtl_work"
rm -rf "$QUESTA_WORK" "$OUT_DIR/questa_runs"
mkdir -p "$QUESTA_WORK" "$OUT_DIR/questa_runs"
vlib "$QUESTA_WORK/work"
(
  cd "$PUB_DIR"
  LC_ALL=C vlog -sv -mfcu -lint -quiet +cover=sbfec -work "$QUESTA_WORK/work" -f files_hidden.f "${APBUART_RTL[@]}" > "$OUT_DIR/g3_vlog.log" 2>&1
)
if grep -qE "^\*\* (Warning|Error)" "$OUT_DIR/g3_vlog.log"; then
  cat "$OUT_DIR/g3_vlog.log"
  exit 1
fi
vopt +acc -suppress 2685,2718 -work "$QUESTA_WORK/work" tb_top -o tb_top_opt > "$OUT_DIR/g3_vopt.log" 2>&1

run_one_rtl_test() {
  local t="$1"
  local rdir="$OUT_DIR/questa_runs/run_${t}_1"
  rm -rf "$rdir"
  mkdir -p "$rdir"
  echo 2 > "$rdir/sim.status"
  local ts=$(date +%s)
  local rc=0
  (
    cd "$rdir"
    LC_ALL=C vsim -c -quiet -suppress 2685,2718 -coverage -lib "$QUESTA_WORK/work" tb_top_opt +TEST="$t" +SEED=1 \
      -l transcript -do "onfinish stop; run -all; coverage save cov.ucdb; quit -code [exec cat sim.status]" > sim.log 2>&1
  ) || rc=$?
  local sec=$(( $(date +%s) - ts ))
  local ce
  ce=$(sed -nE 's/^# (PASS|FAIL) [^ ]+ checks=([0-9]+) errors=([0-9]+).*/\2,\3/p' "$rdir/sim.log" | tail -1)
  [ -n "$ce" ] || ce=","
  if [ "$rc" -eq 0 ] && grep -qE "^# PASS $t( |$)" "$rdir/sim.log" && ! grep -qE "^# (\*\* (Error|Fatal)|FAIL)" "$rdir/sim.log"; then
    echo "$t,1,$ce,PASS,$sec" > "$rdir/result.csv"
  else
    echo "$t,1,$ce,FAIL,$sec" > "$rdir/result.csv"
    echo "FAIL $t rc=$rc" >&2
  fi
}
export -f run_one_rtl_test
export OUT_DIR QUESTA_WORK

t0=$(date +%s)
# Schedule heavy H7/H4/H3 tests first (LJF) for maximum throughput
{
  grep -E '^(H7|H4|H3)\.' "$PUB_DIR/suites/all.txt" || true
  grep -vE '^\s*(#|$)' "$PUB_DIR/suites/all.txt" | grep -vE '^(H7|H4|H3)\.' || true
} | awk '{print $1}' | xargs -P "$JOBS" -I {} bash -c 'run_one_rtl_test "$@"' _ {}

SUMMARY="$OUT_DIR/g3_questa_128_summary.csv"
echo "test,seed,checks,errors,result,seconds" > "$SUMMARY"
npass=0
nfail=0
total_checks=0
for t in $(grep -vE '^\s*(#|$)' "$PUB_DIR/suites/all.txt" | awk '{print $1}'); do
  line=$(cat "$OUT_DIR/questa_runs/run_${t}_1/result.csv")
  echo "$line" >> "$SUMMARY"
  res=$(echo "$line" | cut -d, -f5)
  chk=$(echo "$line" | cut -d, -f3)
  total_checks=$((total_checks + ${chk:-0}))
  if [ "$res" = "PASS" ]; then
    npass=$((npass + 1))
  else
    nfail=$((nfail + 1))
  fi
done
wall=$(( $(date +%s) - t0 ))
echo "G3 Questa SUITE=all: PASS=$npass FAIL=$nfail checks=$total_checks wall=${wall}s" | tee "$OUT_DIR/g3_questa_summary.txt"

echo "=== [G3.2] Merging Questa Code Coverage (128 tests) ==="
vcover merge "$OUT_DIR/merged.ucdb" "$OUT_DIR/questa_runs"/run_*/cov.ucdb > /dev/null
vcover report -details -codeAll "$OUT_DIR/merged.ucdb" > "$OUT_DIR/cov_details.txt"
vcover report -summary -code bfs -du='*' "$OUT_DIR/merged.ucdb" > "$OUT_DIR/cov_summary.txt"
TB_DUS="tb_top tb_checker apb_if uart_if tb_pkg apb_master_pkg reg_model_pkg uart_ext_tx_pkg uart_ext_rx_pkg scoreboard_pkg coverage_pkg tests_pkg"
awk -v skip="$TB_DUS" 'BEGIN{n=split(skip,a," "); for(i=1;i<=n;i++) no[a[i]]=1; printf "%-24s %10s %10s %10s\n","module","statement","branch","fsm_state"}
     /^=== Design Unit: /{m=$NF; sub(/^[^.]*\./,"",m); p=!(m in no)}
     p && /^ *Statements /{st[m]=$NF} p && /^ *Branches /{br[m]=$NF} p && /^ *FSM States /{fs[m]=$NF}
     END{for (k in st) printf "%-24s %10s %10s %10s\n", k, st[k], br[k], (k in fs)?fs[k]:"-"}' "$OUT_DIR/cov_summary.txt" | sort | tee "$OUT_DIR/cov_rtl_modules.txt"

rm -rf "$OUT_DIR/questa_runs" "$QUESTA_WORK" "$OUT_DIR/merged.ucdb"
[ "$npass" -eq 128 ] && [ "$nfail" -eq 0 ]
