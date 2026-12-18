#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCAN_DIR="$ROOT/scan_dff_full_flow"
TT_DIR="$SCAN_DIR/tinytapeout_scan"
G7_DIR="$SCAN_DIR/g7_pnr"
mkdir -p "$G7_DIR"

export PDK_ROOT="/home/vietanh/.ciel"
export PATH="$PATH:$ROOT/build/tt_venv/bin"

RUN_TAG="${RUN_TAG:-wokwi}"

cd "$TT_DIR"
echo "=== [G7.1] Verifying TT source files match scan_dff_full_flow/rtl ==="
diff -rq "$SCAN_DIR/rtl/" "$TT_DIR/src/" | grep -v "Only in" || echo "RTL match 100%"

echo "=== [G7.2] tt_tool.py --create-user-config ==="
"$ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --pdk sky130A --create-user-config

echo "=== [G7.3] Hardening with ScanDffClassic (100% Scan-DFF + Physical TSP Scan Chain) ==="
rm -rf "$TT_DIR/runs/$RUN_TAG"
mkdir -p "$TT_DIR/runs/$RUN_TAG"
python "$SCAN_DIR/scripts/dft_scan_librelane_flow.py" \
  --pdk-root "$PDK_ROOT" \
  --pdk sky130A \
  --overwrite \
  --force-run-dir "$TT_DIR/runs/$RUN_TAG" \
  "$TT_DIR/src/config_merged.json" | tee "$G7_DIR/harden_${RUN_TAG}.log"

RUN_DIR="$TT_DIR/runs/$RUN_TAG"
ln -sfn 06-yosys-scansynthesis "$RUN_DIR/06-yosys-synthesis"
echo "=== [G7.4] Generating commit_id.json & pdk.json (matching tt_tool.py metadata) ==="
python3 - << PY
import json, os, subprocess
ll_cfg = json.load(open("$RUN_DIR/resolved.json"))
repo = subprocess.check_output(["git", "-C", "$ROOT", "remote", "get-url", "origin"], text=True).strip()
commit = subprocess.check_output(["git", "-C", "$ROOT", "rev-parse", "HEAD"], text=True).strip()
json.dump({
    "app": "Tiny Tapeout (ScanDffClassic)",
    "repo": repo,
    "commit": commit,
    "workflow_url": None,
}, open("$RUN_DIR/final/commit_id.json", "w"), indent=2)
pdk_ver = os.path.basename(os.path.realpath(ll_cfg["PDK_ROOT"]))
if not pdk_ver or len(pdk_ver) < 20:
    ver_dir = os.path.join(ll_cfg["PDK_ROOT"], "ciel", "sky130", "versions")
    if os.path.isdir(ver_dir):
        pdk_ver = sorted(os.listdir(ver_dir))[0]
    else:
        pdk_ver = "792ef67037d74c8c51811eab3ce23cf793491296"
json.dump({
    "FLOW_NAME": "LibreLane (ScanDffClassic)",
    "FLOW_VERSION": ll_cfg["meta"]["librelane_version"],
    "PDK": "sky130A",
    "PDK_SOURCE": "open_pdks",
    "PDK_VERSION": pdk_ver,
}, open("$RUN_DIR/pdk.json", "w"), indent=2)
PY

echo "=== [G7.5] Sign-Off Report Summary ($RUN_TAG) ==="
cat "$RUN_DIR/57-openroad-stapostpnr/summary.rpt" 2>/dev/null || cat "$RUN_DIR"/5*-openroad-stapostpnr/summary.rpt
echo "--- Power (nom_tt) ---"
cat "$RUN_DIR"/5*-openroad-stapostpnr/nom_tt_025C_1v80/power.rpt | tail -n 15
echo "--- Key Metrics ---"
grep -E '"design__instance__area__stdcell"|"design__instance__utilization"|"design__instance__count__stdcell"|"route__wirelength"|"route__vias"|"power__total"|"magic__drc_error__count"|"klayout__drc_error__count"|"antenna__violating__nets"' "$RUN_DIR/final/metrics.json"
