#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCAN_DIR="$ROOT/scan_dff_full_flow"
TT_DIR="$SCAN_DIR/tinytapeout_scan"
G9_DIR="$SCAN_DIR/g9_signoff"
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
    --tech sky130A | tee "$G9_DIR/precheck_scan.log"
  cp "$TT_DIR/tt/precheck/reports/results.md" "$G9_DIR/precheck_results.md"
)

echo "=== [G9.3] KLayout Batch GDS Verification (Die 161x111.52 um2, 0 met5, Pinout) ==="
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

echo "=== [G9.4] Create Scan-DFF SHA-256 Manifest & Audit Golden 22/22 Intact ==="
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
    "project": "tt_um_hust_apb_uart (Full-Scan DFT Edition)",
    "pdk": "sky130A",
    "open_pdks_revision": "792ef67037d74c8c51811eab3ce23cf793491296",
    "dft_mode": "158/158 Scan-DFF + Physical TSP Scan Chain (ui_in[5..7], uo_out[7])",
    "artifact_sha256": sha_map,
}
open("$TT_DIR/run_manifest.json", "w").write(json.dumps(manifest, indent=2) + "\n")
open("$G9_DIR/scan_run_manifest.json", "w").write(json.dumps(manifest, indent=2) + "\n")

# Audit Golden tinytapeout_g7/run_manifest.json (22/22)
golden = json.load(open(os.path.join(root, "tinytapeout_g7/run_manifest.json")))
d = golden["rtl_and_config_sha256"]
bad = 0
for p, expected in d.items():
    got = hashlib.sha256(open(os.path.join(root, p), "rb").read()).hexdigest()
    if got != expected:
        print("GOLDEN MISMATCH:", p)
        bad += 1
print(f"Golden SHA-256 Audit: {len(d) - bad}/{len(d)} files MATCH!")
assert bad == 0, "Golden SHA-256 modified!"
PY

echo "=== [G9.5] Check git diff on Golden rtl/ and tinytapeout_g7/ ==="
git -C "$ROOT" diff --exit-code -- rtl/ tinytapeout_g7/
echo "=== G9 SIGN-OFF COMPLETE ==="
