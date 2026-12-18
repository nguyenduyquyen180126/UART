#!/usr/bin/env bash
set -uo pipefail

export PATH="/Cadence/PEGASUS241/bin:$PATH"
export PEGASUS_DRC="/PDK/sky130_fd_sc_hd/Sky130_DRC"
export PEGASUS_LVS="/PDK/sky130_fd_sc_hd/Sky130_LVS"

cd "$(dirname "$0")/.."
mkdir -p reports/final/pegasus_drc reports/final/pegasus_lvs

echo "=== [Step 10a] Pegasus 24.11 Physical DRC on Merged GDS ==="
rm -rf reports/final/pegasus_drc/*
pegasus -drc \
    -top_cell tt_um_hust_apb_uart \
    -gds outputs/final/tt_um_hust_apb_uart.gds \
    -run_dir reports/final/pegasus_drc \
    -dp 4 \
    -log reports/final/pegasus_drc.log \
    -no_ui_data \
    /PDK/sky130_fd_sc_hd/Sky130_DRC/sky130_rev_0.0_2.8.drc.pvl
DRC_RC=$?
echo "Pegasus DRC exit code: ${DRC_RC}"
find reports/final/pegasus_drc -maxdepth 2 -name "*.sum" -exec head -n 60 {} + || true

echo "=== [Step 10b] Pegasus 24.11 Physical LVS on Merged GDS ==="
rm -rf reports/final/pegasus_lvs/*
pegasus -lvs \
    -top_cell tt_um_hust_apb_uart \
    -gds outputs/final/tt_um_hust_apb_uart.gds \
    -source_top_cell tt_um_hust_apb_uart \
    -source_verilog outputs/final/tt_um_hust_apb_uart_lvs.v \
    -source_cdl /PDK/sky130_fd_sc_hd/cdl/sky130_fd_sc_hd.cdl \
    -run_dir reports/final/pegasus_lvs \
    -dp 4 \
    -log reports/final/pegasus_lvs.log \
    -no_ui_data \
    scripts/pegasus_lvs_extra.pvl
LVS_RC=$?
echo "Pegasus LVS exit code: ${LVS_RC}"
find reports/final/pegasus_lvs -maxdepth 2 -name "*.cls" -exec grep -B 2 -A 18 "Comparison Results\|CELL MATCH SUMMARY\|Overall Comparison" {} + || true

echo "=== STEP 10 COMPLETE (DRC_RC=${DRC_RC}, LVS_RC=${LVS_RC}) ==="
