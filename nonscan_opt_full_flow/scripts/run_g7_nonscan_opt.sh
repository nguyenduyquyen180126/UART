#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OPT_DIR="$ROOT/nonscan_opt_full_flow"
TT_DIR="$OPT_DIR/tinytapeout_nonscan_opt"
G7_DIR="$OPT_DIR/g7_pnr"
mkdir -p "$G7_DIR"

export PDK_ROOT="/home/vietanh/.ciel"
export PATH="$PATH:$ROOT/build/tt_venv/bin"

RUN_TAG="${RUN_TAG:-wokwi}"

cd "$TT_DIR"
echo "=== [G7.1] Verifying Non-Scan source files match Golden RTL ==="
for f in "$ROOT"/rtl/*.v; do
  bn=$(basename "$f")
  [ "$bn" = "tt_um_hust_apb_uart.v" ] && continue
  diff -u "$f" "$TT_DIR/src/$bn"
done
diff -u "$ROOT/tinytapeout_g7/src/tt_um_hust_apb_uart.v" "$TT_DIR/src/tt_um_hust_apb_uart.v"
echo "Golden RTL & wrapper match 100%"

echo "=== [G7.2] tt_tool.py --create-user-config ==="
"$ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --pdk sky130A --create-user-config

echo "=== [G7.3] Hardening Non-Scan (Config-Matched 100% with Scan-R4) ==="
rm -rf "$TT_DIR/src/runs" "$TT_DIR/runs/$RUN_TAG"
mkdir -p "$TT_DIR/runs/$RUN_TAG"
python -m librelane \
  --pdk-root "$PDK_ROOT" \
  --pdk sky130A \
  --overwrite \
  --force-run-dir "$TT_DIR/runs/$RUN_TAG" \
  "$TT_DIR/src/config_merged.json" 2>&1 | tee "$G7_DIR/harden_${RUN_TAG}.log"

RUN_DIR="$TT_DIR/runs/$RUN_TAG"
echo "=== [G7.4] Generating commit_id.json & pdk.json ==="
python3 - << PY
import json, os, subprocess
ll_cfg = json.load(open("$RUN_DIR/resolved.json"))
repo = subprocess.check_output(["git", "-C", "$ROOT", "remote", "get-url", "origin"], text=True).strip()
commit = subprocess.check_output(["git", "-C", "$ROOT", "rev-parse", "HEAD"], text=True).strip()
json.dump({
    "app": "Tiny Tapeout (Non-Scan V2-Opt Config-Matched)",
    "repo": repo,
    "commit": commit,
    "workflow_url": None,
}, open("$RUN_DIR/final/commit_id.json", "w"), indent=2)
pdk_ver = "792ef67037d74c8c51811eab3ce23cf793491296"
json.dump({
    "FLOW_NAME": "LibreLane",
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
grep -E '"design__instance__area__stdcell"|"design__instance__utilization"|"design__instance__count__stdcell"|"route__wirelength"|"route__vias"|"power__total"|"magic__drc_error__count"|"klayout__drc_error__count"|"antenna__violating__nets"|"timing__setup__ws__corner:max_ss_100C_1v60"|"timing__setup_r2r__ws__corner:max_ss_100C_1v60"|"timing__hold__ws__corner:min_ff_n40C_1v95"' "$RUN_DIR/final/metrics.json"
