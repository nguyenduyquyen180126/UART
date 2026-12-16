#!/usr/bin/env bash
set -euo pipefail

export PATH="/Cadence/XCELIUM2409/tools/bin:$PATH"
cd "$(dirname "$0")/.."
mkdir -p sim reports/final/gls

SKY130_FILES="/PDK/sky130_fd_sc_hd/verilog/primitives.v -v /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v"
FINAL_NET="outputs/final/tt_um_hust_apb_uart_final.v"

echo "=== [Step 6a] Compile Final 3-Corner SDFs ==="
for corner in ss tt ff; do
    xmsdfc -compile "outputs/final/tt_um_hust_apb_uart_${corner}.sdf" \
        -output "outputs/final/tt_um_hust_apb_uart_${corner}.sdf.X" \
        -l "reports/final/gls/xmsdfc_${corner}.log"
done

echo "=== [Step 6b] Xcelium 3-Corner Final SDF GLS (9 runs) ==="
for corner in ss tt ff; do
    if [ "${corner}" = "ff" ]; then
        MTM="MINIMUM"
    else
        MTM="MAXIMUM"
    fi
    for tb in tt_tapeout max_baud scan_chain; do
        echo "--- Running corner=${corner} (${MTM}) tb=tb_${tb} ---"
        cat > "sim/sdf_final_${corner}_${tb}.cmd" <<EOF
COMPILED_SDF_FILE = "outputs/final/tt_um_hust_apb_uart_${corner}.sdf.X"
SCOPE = tb_${tb}.dut
MTM_CONTROL = "${MTM}"
SCALE_FACTORS = "1.0:1.0:1.0"
EOF
        xrun -clean -64bit -sv -top "tb_${tb}" -access +rwc \
            -timescale 1ns/1ps -override_timescale -seq_udp_delay 2ps \
            -sdf_cmd_file "sim/sdf_final_${corner}_${tb}.cmd" \
            -xmlibdirname "sim/xcelium_final_${corner}_${tb}" \
            -l "reports/final/gls/xrun_final_${corner}_${tb}.log" \
            ${SKY130_FILES} "${FINAL_NET}" "tb/tb_${tb}.v" | tail -n 12
    done
done

echo "=== [Step 6c] Final TT SDF VCD Dumps (tb_tt_tapeout & tb_max_baud) ==="
rm -f sim/final_tt_tapeout.vcd sim/final_max_baud.vcd
xrun -clean -64bit -sv -top tb_tt_tapeout -access +rwc \
    -timescale 1ns/1ps -override_timescale -seq_udp_delay 2ps \
    -sdf_cmd_file sim/sdf_final_tt_tt_tapeout.cmd \
    -input scripts/vcd_dump_final_tt.tcl \
    -xmlibdirname sim/xcelium_final_vcd_tt \
    -l reports/final/gls/xrun_final_vcd_tt.log \
    ${SKY130_FILES} "${FINAL_NET}" tb/tb_tt_tapeout.v | tail -n 12

xrun -clean -64bit -sv -top tb_max_baud -access +rwc \
    -timescale 1ns/1ps -override_timescale -seq_udp_delay 2ps \
    -sdf_cmd_file sim/sdf_final_tt_max_baud.cmd \
    -input scripts/vcd_dump_final_max_baud.tcl \
    -xmlibdirname sim/xcelium_final_vcd_max_baud \
    -l reports/final/gls/xrun_final_vcd_max_baud.log \
    ${SKY130_FILES} "${FINAL_NET}" tb/tb_max_baud.v | tail -n 12

ls -lh sim/final_*.vcd
echo "=== STEP 6 COMPLETE ==="
