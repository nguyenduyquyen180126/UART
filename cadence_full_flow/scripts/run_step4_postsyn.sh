#!/usr/bin/env bash
set -euo pipefail

export PATH="/Cadence/MODUS231/bin:/Cadence/CONFRML241/bin:/Cadence/GENUS211/bin:/Cadence/INNOVUS211/bin:/Cadence/SSV231/bin:/Cadence/PEGASUS241/bin:/Cadence/XCELIUM2409/tools/bin:$PATH"

cd "$(dirname "$0")/.."
mkdir -p reports sim outputs/syn/modus_work

echo "=== [Step 4a] Conformal LEC: RTL vs Post-Synth Netlist ==="
lec -XL -NOGui -NoColor -LOGfile reports/lec_syn.log -Dofile scripts/run_lec_syn.do > reports/lec_syn_stdout.log 2>&1
grep -E "Compared points|Golden|Revised|Equivalent|Non-equivalent" reports/lec_syn.log | tail -n 12

echo "=== [Step 4b] Xcelium Functional GLS (+define+FUNCTIONAL -nospecify) ==="
SKY130_FILES="/PDK/sky130_fd_sc_hd/verilog/primitives.v -v /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v"
SYN_NET="outputs/syn/tt_um_hust_apb_uart_syn.v"

for tb in tt_tapeout max_baud scan_chain; do
    echo "--- Running tb_${tb} (Functional GLS) ---"
    xrun -clean -64bit -sv -top "tb_${tb}" -access +rwc \
        +define+FUNCTIONAL +define+UNIT_DELAY=#0.01 -nospecify \
        -timescale 1ns/1ps -override_timescale -seq_udp_delay 2ps \
        -xmlibdirname "sim/xcelium_${tb}_syn_func" \
        -l "reports/xrun_syn_func_${tb}.log" \
        ${SKY130_FILES} "${SYN_NET}" "tb/tb_${tb}.v" | tail -n 15
done

echo "=== [Step 4c] Xcelium SDF GLS (Post-Synth ss_100C_1v60.sdf) ==="
xmsdfc -compile outputs/syn/tt_um_hust_apb_uart_syn.sdf -output outputs/syn/tt_um_hust_apb_uart_syn.sdf.X -l reports/xmsdfc_syn.log
for tb in tt_tapeout max_baud scan_chain; do
    echo "--- Running tb_${tb} (SDF GLS) ---"
    cat > "sim/sdf_${tb}.cmd" <<EOF
COMPILED_SDF_FILE = "outputs/syn/tt_um_hust_apb_uart_syn.sdf.X"
SCOPE = tb_${tb}.dut
MTM_CONTROL = "MAXIMUM"
SCALE_FACTORS = "1.0:1.0:1.0"
EOF
    xrun -clean -64bit -sv -top "tb_${tb}" -access +rwc \
        -timescale 1ns/1ps -override_timescale -seq_udp_delay 2ps \
        -sdf_cmd_file "sim/sdf_${tb}.cmd" \
        -xmlibdirname "sim/xcelium_${tb}_syn_sdf" \
        -l "reports/xrun_syn_sdf_${tb}.log" \
        ${SKY130_FILES} "${SYN_NET}" "tb/tb_${tb}.v" | tail -n 15
done

echo "=== [Step 4d] Modus ATPG Pre-Layout Check + Serial Vector Sim ==="
modus -batch -no_gui -files scripts/run_modus_atpg_syn.tcl -log reports/modus_syn.log

echo "--- Simulating Modus Serial Vectors in Xcelium ---"
MODUS_VDIR="outputs/syn/modus_work/testresults/verilog"
ls -la "${MODUS_VDIR}"
MAINSIM=$(ls "${MODUS_VDIR}"/VER.*.mainsim.v | head -n 1)
TF_ARGS=""
idx=1
for tf in "${MODUS_VDIR}"/VER.*.data.*.verilog; do
    TF_ARGS="${TF_ARGS} +TESTFILE${idx}=${tf}"
    idx=$((idx + 1))
done
xrun -clean -64bit +access+rwc +define+FUNCTIONAL +define+UNIT_DELAY=#0.01 -nospecify \
    ${TF_ARGS} \
    +HEARTBEAT +FAILSET \
    +xmtimescale+1ns/1ps +xmoverride_timescale +xmseq_udp_delay+2ps \
    -xmlibdirname "sim/xcelium_modus_syn" \
    -l reports/xrun_modus_syn.log \
    ${SKY130_FILES} \
    outputs/syn/modus_atpg/tt_um_hust_apb_uart.test_netlist.v \
    "${MAINSIM}"

echo "=== STEP 4 COMPLETE ==="
