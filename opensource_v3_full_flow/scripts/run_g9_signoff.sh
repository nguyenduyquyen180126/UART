#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
TT_DIR="$V3_DIR/tinytapeout_v3"
G9_DIR="$V3_DIR/g9_signoff"
SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export PATH="$PATH:$ROOT/build/tt_venv/bin"

mkdir -p "$G9_DIR"
cd "$TT_DIR"

echo "=== [G9.1] tt_tool.py --check-docs & --create-tt-submission ==="
"$ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --check-docs | tee "$G9_DIR/check_docs.log"
"$ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --pdk sky130A --create-tt-submission | tee "$G9_DIR/create_submission.log"
ls -lh "$TT_DIR/tt_submission/" "$TT_DIR/tt_submission/stats/" | tee "$G9_DIR/submission_files.txt"

echo "=== [G9.2] Tiny Tapeout Precheck (17/17 checks, PDK_ROOT=$SKY130_VER) ==="
(
  cd "$TT_DIR/tt/precheck"
  PDK_ROOT="$SKY130_VER" "$ROOT/build/tt_venv/bin/python" precheck.py \
    --gds "$TT_DIR/tt_submission/tt_um_hust_apb_uart.gds" \
    --tech sky130A | tee "$G9_DIR/precheck_v3.log"
  cp "$TT_DIR/tt/precheck/reports/results.md" "$G9_DIR/precheck_results.md"
)

echo "=== [G9.3] KLayout Batch GDS Verification (Die 161x111.52 um2, 0 met5) ==="
cat > "$G9_DIR/klayout_audit.py" << PY
import pya
ly = pya.Layout()
ly.read("$TT_DIR/tt_submission/tt_um_hust_apb_uart.gds")
top = ly.top_cell()
bbox = top.dbbox()
print(f"Top cell: {top.name}")
print(f"Die bbox: {bbox.left:.3f} {bbox.bottom:.3f} -> {bbox.right:.3f} {bbox.top:.3f} (W={bbox.width():.3f} um, H={bbox.height():.3f} um)")
for l_num, d_num, label in [(72, 20, "met5.drawing"), (72, 16, "met5.pin"), (72, 5, "met5.label")]:
    li = ly.find_layer(l_num, d_num)
    cnt = top.shapes(li).size() if li is not None else 0
    print(f"Layer {label} ({l_num}/{d_num}): shapes={cnt}")
PY
klayout -b -r "$G9_DIR/klayout_audit.py" | tee "$G9_DIR/klayout_audit.log"

echo "=== [G9.4] Create V3 SHA-256 Manifest & Verify 14/14 Core RTL Match $ROOT/rtl ==="
python3 - << PY
import json, hashlib, glob, os
root = "$ROOT"
files = sorted(
    [f for f in glob.glob("$TT_DIR/src/*.v")]
    + ["$TT_DIR/info.yaml", "$TT_DIR/src/config.json", "$TT_DIR/src/user_config.json", "$TT_DIR/src/config_merged.json"]
    + glob.glob("$TT_DIR/tt_submission/tt_um_hust_apb_uart.*")
)
sha_map = {}
for p in files:
    if os.path.isfile(p):
        rel = os.path.relpath(p, root)
        sha_map[rel] = hashlib.sha256(open(p, "rb").read()).hexdigest()

manifest = {
    "project": "tt_um_hust_apb_uart (V3 Open-Source Full-Scan Edition)",
    "pdk": "sky130A",
    "open_pdks_revision": "792ef67037d74c8c51811eab3ce23cf793491296",
    "artifact_sha256": sha_map,
}
open("$TT_DIR/run_manifest.json", "w").write(json.dumps(manifest, indent=2) + "\n")
open("$G9_DIR/v3_run_manifest.json", "w").write(json.dumps(manifest, indent=2) + "\n")

core_files = [
    "apb_regs.v", "apb_uart.v", "bit_cnt.v", "rx_baud_gen.v", "rx_controller.v",
    "rx_uart.v", "spi2apb.v", "tick_cnt.v", "top_uart.v", "tx_baud_gen.v",
    "tx_bit_cnt.v", "tx_controller.v", "tx_tick_cnt.v", "tx_uart.v",
]
for cf in core_files:
    h_orig = hashlib.sha256(open(os.path.join(root, "rtl", cf), "rb").read()).hexdigest()
    h_v3   = hashlib.sha256(open(os.path.join("$TT_DIR/src", cf), "rb").read()).hexdigest()
    assert h_orig == h_v3, f"Core RTL mismatch: {cf}"
print(f"Core RTL SHA-256 Audit: {len(core_files)}/{len(core_files)} MATCH $ROOT/rtl!")
PY

echo "=== [G9.5] Verify zero edits to original rtl/, scan_dff_full_flow/, nonscan_opt_full_flow/, tinytapeout_g7/ ==="
git -C "$ROOT" diff --exit-code -- rtl/ scan_dff_full_flow/ nonscan_opt_full_flow/ tinytapeout_g7/
echo "=== G9 SIGN-OFF COMPLETE ==="
