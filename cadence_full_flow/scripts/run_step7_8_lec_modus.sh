#!/usr/bin/env bash
set -euo pipefail

export PATH="/Cadence/MODUS231/bin:/Cadence/CONFRML241/bin:/Cadence/XCELIUM2409/tools/bin:$PATH"
cd "$(dirname "$0")/.."
mkdir -p reports/final outputs/final/modus_work sim

echo "=== [Step 7] Conformal LEC Final: RTL vs Post-P&R Signoff Netlist ==="
lec -XL -NOGui -NoColor -LOGfile reports/final/lec_final.log -Dofile scripts/run_lec_final.do > reports/final/lec_final_stdout.log 2>&1
grep -E "Compared points|Golden|Revised|Equivalent|Non-equivalent" reports/final/lec_final.log | tail -n 12

echo "=== [Step 8a] Modus 23.12 Final Post-Layout ATPG ==="
rm -rf outputs/final/modus_work/tbdata outputs/final/modus_work/testresults
modus -batch -no_gui -files scripts/run_modus_atpg_final.tcl -log reports/final/modus_final.log | tail -n 25

echo "=== Fault Coverage Summary ==="
grep -A 15 "Global Statistics" outputs/final/modus_work/testresults/logs/log_create_logic_tests_FULLSCAN_final_atpg

echo "=== [Step 8b] Xcelium Simulation of Final Modus Serial Vectors ==="
SKY130_FILES="/PDK/sky130_fd_sc_hd/verilog/primitives.v -v /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v"
MODUS_VDIR="outputs/final/modus_work/testresults/verilog"
ls -lh "${MODUS_VDIR}"
MAINSIM=$(ls "${MODUS_VDIR}"/VER.*.mainsim.v | head -n 1)
TF_ARGS=""
idx=1
for tf in "${MODUS_VDIR}"/VER.*.data.*.verilog; do
    TF_ARGS="${TF_ARGS} +TESTFILE${idx}=${tf}"
    idx=$((idx + 1))
done

xrun -clean -64bit +access+rwc +define+FUNCTIONAL +define+UNIT_DELAY=#0.01 -nospecify \
    ${TF_ARGS} +HEARTBEAT +FAILSET \
    +xmtimescale+1ns/1ps +xmoverride_timescale +xmseq_udp_delay+2ps \
    -xmlibdirname sim/xcelium_modus_final \
    -l reports/final/xrun_modus_final.log \
    ${SKY130_FILES} \
    outputs/final/tt_um_hust_apb_uart_final.v \
    "${MAINSIM}" | tail -n 25

echo "=== STEP 7 & 8 COMPLETE ==="
