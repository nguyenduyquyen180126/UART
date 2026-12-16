#!/usr/bin/env bash
set -euo pipefail

export PATH="/Cadence/SSV231/bin:$PATH"
cd "$(dirname "$0")/.."
mkdir -p reports/final

echo "=== [Step 9a] Tempus 23.14 Standard 3-Corner Signoff STA + SI ==="
rm -f reports/final/tempus_si.log*
tempus -stylus -batch -cpus 4 -files scripts/run_tempus_si.tcl -log reports/final/tempus_si.log < /dev/null | tail -n 20

echo "=== [Step 9b] Tempus 23.14 CCS-Noise SI Glitch & Crosstalk ==="
rm -f reports/final/tempus_ccsnoise.log*
tempus -stylus -batch -cpus 4 -files scripts/run_tempus_ccsnoise.tcl -log reports/final/tempus_ccsnoise.log < /dev/null | tail -n 20

echo "=== TEMPUS SUMMARY ==="
cat reports/final/tempus_sta_summary_setup.rpt reports/final/tempus_sta_summary_hold.rpt
echo "--- VIOLATORS ---"
cat reports/final/tempus_sta_violators.rpt
echo "--- GLITCH FAILURES ---"
head -n 35 reports/final/tempus_si_glitch_failures.rpt*
echo "--- GLITCH TOP NOISE ---"
head -n 45 reports/final/tempus_si_glitch_all.rpt*
echo "--- GLITCH HISTOGRAM ---"
cat reports/final/tempus_si_glitch_hist.rpt*
echo "=== STEP 9 COMPLETE ==="
