#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
G4_DIR="$V3_DIR/g4_synth_gls"
GLS_DIR="$G4_DIR/questa_gls"
PUB_DIR="$ROOT/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests"

SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"
JOBS="${JOBS:-14}"

readarray -t APB_CDC_IDS < "$G4_DIR/cdc_sync1_apb.txt"
tcheck_apb=""
vopt_acc_flags=()
for id in "${APB_CDC_IDS[@]}"; do
  tcheck_apb+="tcheck_set /tb_top/dut/$id OFF; "
  vopt_acc_flags+=("+acc=rn+/tb_top/dut/$id")
done
export tcheck_apb

if [ ! -d "$GLS_DIR/work_sdf" ]; then
  vlib "$GLS_DIR/work_sdf"
  vlog -quiet -work "$GLS_DIR/work_sdf" \
    "$SKY130_HD/verilog/primitives.v" \
    "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
    "$G4_DIR/apb_uart_scan_sky130.v"
  (
    cd "$PUB_DIR"
    vlog -sv -mfcu -quiet -work "$GLS_DIR/work_sdf" -f files_hidden.f
  )
  vopt -O5 "${vopt_acc_flags[@]}" -suppress 2685,2718,2732 -work "$GLS_DIR/work_sdf" tb_top -sdfmax "/tb_top/dut=$G4_DIR/apb_uart_scan_ss.sdf" -o tb_top_sdf_opt > "$GLS_DIR/vopt_apb_sdf.log" 2>&1
fi

if [ "${RESUME:-0}" != "1" ]; then
  rm -rf "$GLS_DIR/runs_128_sdf"
fi
mkdir -p "$GLS_DIR/runs_128_sdf"

run_one_sdf_128() {
  local t="$1"
  local rdir="$GLS_DIR/runs_128_sdf/run_${t}"
  if [ "${RESUME:-0}" = "1" ] && [ -f "$rdir/result.csv" ] && grep -qE "^${t},.*,0,PASS," "$rdir/result.csv"; then
    return 0
  fi
  rm -rf "$rdir"
  mkdir -p "$rdir"
  echo 2 > "$rdir/sim.status"
  local ts=$(date +%s)
  local rc=0
  (
    cd "$rdir"
    LC_ALL=C vsim -c -quiet -t 1ps -suppress 2685,2718,2732 -lib "$GLS_DIR/work_sdf" tb_top_sdf_opt \
      +TEST="$t" +SEED=1 -l transcript \
      -do "${tcheck_apb}onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1
  ) || rc=$?
  local sec=$(( $(date +%s) - ts ))
  local ce
  ce=$(sed -nE 's/^# (PASS|FAIL) [^ ]+ checks=([0-9]+) errors=([0-9]+).*/\2,\3/p' "$rdir/sim.log" | tail -1)
  [ -n "$ce" ] || ce=","
  local terr
  terr=$(grep -cE '^# \*\* (Error|Fatal):' "$rdir/sim.log" || true)
  if [ "$rc" -eq 0 ] && [ "$terr" -eq 0 ] && grep -qE "^# PASS $t( |$)" "$rdir/sim.log" && ! grep -qE "^# FAIL" "$rdir/sim.log"; then
    echo "$t,$ce,$terr,PASS,${sec}s" > "$rdir/result.csv"
  else
    echo "$t,$ce,$terr,FAIL,${sec}s" > "$rdir/result.csv"
    echo "FAIL SDF $t rc=$rc terr=$terr" >&2
  fi
}
export -f run_one_sdf_128
export GLS_DIR RESUME

t0=$(date +%s)
# Schedule slowest tests first (LJF based on measured runtime order)
{
  for heavy in H7.03 H4.36 H7.02 H3.01 H7.01 H4.01 H7.04 H4.02 H3.25 H3.24 H4.03 H3.23 H3.02 H4.05 H4.04; do
    echo "$heavy"
  done
  grep -vE '^\s*(#|$)' "$PUB_DIR/suites/all.txt" | awk '{print $1}' | grep -vxE 'H7\.03|H4\.36|H7\.02|H3\.01|H7\.01|H4\.01|H7\.04|H4\.02|H3\.25|H3\.24|H4\.03|H3\.23|H3\.02|H4\.05|H4\.04'
} | xargs -P "$JOBS" -I {} bash -c 'run_one_sdf_128 "$@"' _ {}

SUMMARY="$G4_DIR/apb_uart_128_postsyn_ss_sdf_summary.csv"
echo "test,checks,errors,timing_errs,status,seconds" > "$SUMMARY"
npass=0
nfail=0
tot_chk=0
for t in $(grep -vE '^\s*(#|$)' "$PUB_DIR/suites/all.txt" | awk '{print $1}'); do
  line=$(cat "$GLS_DIR/runs_128_sdf/run_${t}/result.csv")
  echo "$line" >> "$SUMMARY"
  st=$(echo "$line" | cut -d, -f5)
  chk=$(echo "$line" | cut -d, -f2)
  tot_chk=$((tot_chk + ${chk:-0}))
  if [ "$st" = "PASS" ]; then
    npass=$((npass + 1))
  else
    nfail=$((nfail + 1))
  fi
done
wall=$(( $(date +%s) - t0 ))
echo "G4 Post-Synth SS SDF 128-Suite: PASS=$npass FAIL=$nfail checks=$tot_chk wall=${wall}s" | tee "$G4_DIR/apb_uart_128_postsyn_ss_sdf_summary.txt"
[ "$npass" -eq 128 ] && [ "$nfail" -eq 0 ]
rm -rf "$GLS_DIR/work_sdf" "$GLS_DIR/runs_128_sdf"
