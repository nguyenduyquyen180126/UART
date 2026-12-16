#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
mkdir -p reports/final

/Cadence/SSV231/bin/voltus -stylus -batch -cpus 4 -no_gui \
    -files scripts/run_voltus_ir.tcl \
    -log reports/final/voltus_ir.log < /dev/null
