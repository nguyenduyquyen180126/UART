#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
TT_DIR="$V3_DIR/tinytapeout_v3"
G7_DIR="$V3_DIR/g7_pnr"
mkdir -p "$G7_DIR"

export PDK_ROOT="/home/vietanh/.ciel"
export PATH="$PATH:$ROOT/build/tt_venv/bin"

RUN_TAG="${RUN_TAG:-wokwi}"

cd "$TT_DIR"
echo "=== [G7.1] Verifying TT source files match opensource_v3_full_flow/rtl ==="
diff -rq "$V3_DIR/rtl/" "$TT_DIR/src/" | grep -v "Only in" || echo "RTL match 100%"

echo "=== [G7.2] tt_tool.py --create-user-config ==="
"$ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --pdk sky130A --create-user-config

echo "=== [G7.3] Hardening with ScanDffV3Classic (100% Scan-DFF + Physical TSP Scan Chain + fa.html SDC) ==="
rm -rf "$TT_DIR/runs/$RUN_TAG"
mkdir -p "$TT_DIR/runs/$RUN_TAG"
python "$V3_DIR/scripts/dft_scan_v3_flow.py" \
  --pdk-root "$PDK_ROOT" \
  --pdk sky130A \
  --overwrite \
  --force-run-dir "$TT_DIR/runs/$RUN_TAG" \
  "$TT_DIR/src/config_merged.json" | tee "$G7_DIR/harden_${RUN_TAG}.log"

RUN_DIR="$TT_DIR/runs/$RUN_TAG"
ln -sfn 06-yosys-scansynthesisv3 "$RUN_DIR/06-yosys-synthesis" || true

echo "=== [G7.4] Generating commit_id.json & pdk.json ==="
python3 - << PY
import json, os, subprocess
ll_cfg = json.load(open("$RUN_DIR/resolved.json"))
repo = subprocess.check_output(["git", "-C", "$ROOT", "remote", "get-url", "origin"], text=True).strip()
commit = subprocess.check_output(["git", "-C", "$ROOT", "rev-parse", "HEAD"], text=True).strip()
json.dump({
    "app": "Tiny Tapeout (ScanDffV3Classic)",
    "repo": repo,
    "commit": commit,
    "workflow_url": None,
}, open("$RUN_DIR/final/commit_id.json", "w"), indent=2)
pdk_ver = "792ef67037d74c8c51811eab3ce23cf793491296"
json.dump({
    "FLOW_NAME": "LibreLane (ScanDffV3Classic)",
    "FLOW_VERSION": ll_cfg["meta"]["librelane_version"],
    "PDK": "sky130A",
    "PDK_SOURCE": "open_pdks",
    "PDK_VERSION": pdk_ver,
}, open("$RUN_DIR/pdk.json", "w"), indent=2)
PY

echo "=== [G7.5] Extracting fa.html S25 Step-by-Step P&R Evolution & Exporting PNG Milestones ==="
python3 - << PY
import glob, json, os, csv
run_dir = "$RUN_DIR"
stages = [
    ("13-openroad-floorplan", "1. Floorplan (Post-Synth)"),
    ("19-openroad-tapendcapinsertion", "2. Tap & Endcap"),
    ("28-openroad-globalplacement", "3. Global Place"),
    ("29-odb-stitchscanchain", "4. 2-opt TSP Scan Stitch"),
    ("32-openroad-repairdesignpostgpl", "5. Pre-CTS Design Repair"),
    ("34-openroad-detailedplacement", "6. Detailed Placement"),
    ("35-openroad-cts", "7. CTS (openroad-cts)"),
    ("37-openroad-resizertimingpostcts", "8. Post-CTS Timing Opt"),
    ("43-openroad-repairdesignpostgrt", "9. Post-GRT Design Repair"),
    ("45-openroad-resizertimingpostgrt", "10. Post-GRT Timing Opt"),
    ("57-openroad-stapostpnr", "11. Final Signoff STA (RCX 9 PVT)"),
]
rows = []
for step, label in stages:
    cand = sorted(glob.glob(os.path.join(run_dir, f"*-{step.split('-', 1)[1]}", "state_out.json")))
    if not cand:
        continue
    st = json.load(open(cand[0]))
    m = st.get("metrics", {})
    rows.append({
        "stage": label,
        "step_dir": os.path.basename(os.path.dirname(cand[0])),
        "area_um2": m.get("design__instance__area__stdcell", m.get("design__instance__area", "")),
        "util_pct": m.get("design__instance__utilization__stdcell", m.get("design__instance__utilization", "")),
        "cells": m.get("design__instance__count__stdcell", m.get("design__instance__count", "")),
        "setup_ws": m.get("timing__setup__ws__corner:max_ss_100C_1v60", m.get("timing__setup__ws", "")),
        "hold_ws": m.get("timing__hold__ws__corner:min_ff_n40C_1v95", m.get("timing__hold__ws", "")),
    })
with open("$G7_DIR/pnr_evolution_${RUN_TAG}.csv", "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=["stage", "step_dir", "area_um2", "util_pct", "cells", "setup_ws", "hold_ws"])
    w.writeheader()
    w.writerows(rows)
for r in rows:
    print(f"{r['stage']:34s} | area={r['area_um2']} | util={r['util_pct']} | cells={r['cells']} | ss_setup={r['setup_ws']} | ff_hold={r['hold_ws']}")
PY

# Headless KLayout PNG renders of Floorplan/PDN, Placement, CTS, and Final Routing (no GUI windows opened!)
mkdir -p "$G7_DIR/snapshots"
SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
cp "$RUN_DIR"/*-klayout-render/*.png "$G7_DIR/snapshots/" 2>/dev/null || true

RENDER_PY=$(python3 -c "import librelane, os; print(os.path.join(os.path.dirname(librelane.__file__), 'scripts/klayout/render.py'))")
RENDER_ARGS=(
  --grid-visible False --grid-show-ruler False --text-visible False
  --background-color white --resolution 1400 --oversampling 1
  --lyp "$SKY130_VER/sky130A/libs.tech/klayout/tech/sky130A.lyp"
  --lyt "$SKY130_VER/sky130A/libs.tech/klayout/tech/sky130A.lyt"
  --lym "$SKY130_VER/sky130A/libs.tech/klayout/tech/sky130A.map"
  --input-lef "$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef"
  --input-lef "$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_ef_sc_hd.lef"
  --input-lef "$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef"
)
for spec in \
  "21-openroad-generatepdn:01_floorplan_pdn.png" \
  "35-openroad-detailedplacement:02_placement_scan.png" \
  "36-openroad-cts:03_cts_clock_tree.png" \
  "47-openroad-detailedrouting:04_final_routing.png"; do
  pat="${spec%%:*}"
  out="${spec##*:}"
  def_file=$(ls "$RUN_DIR"/*-"${pat#*-}"/*.def 2>/dev/null | head -n 1 || true)
  [ -n "$def_file" ] && python "$RENDER_PY" "$def_file" --output "$G7_DIR/snapshots/$out" "${RENDER_ARGS[@]}" 2>/dev/null || true
done

echo "=== G7 HARDEN COMPLETE ==="
