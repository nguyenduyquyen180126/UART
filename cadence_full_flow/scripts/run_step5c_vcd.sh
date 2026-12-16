#!/usr/bin/env bash
set -euo pipefail

export PATH="/Cadence/XCELIUM2409/tools/bin:$PATH"
cd "$(dirname "$0")/.."
mkdir -p sim reports/pnr

echo "=== [Step 5c-1] Compile Pre-opt_power TT SDF ==="
xmsdfc -compile outputs/pnr/pre_optpower_tt.sdf \
    -output outputs/pnr/pre_optpower_tt.sdf.X \
    -l reports/pnr/xmsdfc_pre_optpower.log

cat > sim/sdf_pre_optpower_tt.cmd <<EOF
COMPILED_SDF_FILE = "outputs/pnr/pre_optpower_tt.sdf.X"
SCOPE = tb_tt_tapeout.dut
MTM_CONTROL = "MAXIMUM"
SCALE_FACTORS = "1.0:1.0:1.0"
EOF

echo "=== [Step 5c-1] Xcelium SDF GLS + VCD Dump (tb_tt_tapeout) ==="
rm -f sim/postroute_tt_tapeout.vcd
xrun -clean -64bit -sv -top tb_tt_tapeout -access +rwc \
    -timescale 1ns/1ps -override_timescale -seq_udp_delay 2ps \
    -sdf_cmd_file sim/sdf_pre_optpower_tt.cmd \
    -input scripts/vcd_dump_tt.tcl \
    -xmlibdirname sim/xcelium_pre_optpower_vcd \
    -l reports/pnr/xrun_pre_optpower_vcd.log \
    /PDK/sky130_fd_sc_hd/verilog/primitives.v \
    -v /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v \
    outputs/pnr/pre_optpower_layout.v \
    tb/tb_tt_tapeout.v | tail -n 20

ls -lh sim/postroute_tt_tapeout.vcd
