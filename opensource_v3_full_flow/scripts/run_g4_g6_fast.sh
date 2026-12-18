#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
RTL_DIR="$V3_DIR/rtl"
G4_DIR="$V3_DIR/g4_synth_gls"
G5_DIR="$V3_DIR/g5_dft_scan"
G6_DIR="$V3_DIR/g6_sta_lec"
PUB_DIR="$ROOT/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests"

SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
LIB_TT="$SKY130_HD/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
LIB_SS="$SKY130_HD/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
LIB_FF="$SKY130_HD/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"
JOBS="${JOBS:-$(nproc)}"

mkdir -p "$G4_DIR/questa_gls" "$G5_DIR" "$G6_DIR/spi_miter"

APBUART_RTL=(
  "$RTL_DIR/apb_regs.v"
  "$RTL_DIR/apb_uart.v"
  "$RTL_DIR/bit_cnt.v"
  "$RTL_DIR/rx_baud_gen.v"
  "$RTL_DIR/rx_controller.v"
  "$RTL_DIR/rx_uart.v"
  "$RTL_DIR/tick_cnt.v"
  "$RTL_DIR/tx_baud_gen.v"
  "$RTL_DIR/tx_bit_cnt.v"
  "$RTL_DIR/tx_controller.v"
  "$RTL_DIR/tx_tick_cnt.v"
  "$RTL_DIR/tx_uart.v"
)

TOPUART_RTL=(
  "${APBUART_RTL[@]}"
  "$RTL_DIR/spi2apb.v"
  "$RTL_DIR/top_uart.v"
)

TT_RTL=(
  "${TOPUART_RTL[@]}"
  "$RTL_DIR/tt_um_hust_apb_uart.v"
)

echo "=== [G4.1] Synthesize apb_uart with 100% Scan-DFFs (118/118, tied SCD/SCE=0) ==="
yosys -p "
  read_liberty -lib $LIB_TT;
  read_verilog ${APBUART_RTL[*]};
  synth -top apb_uart -flatten;
  check -assert;
  dfflibmap -liberty $LIB_TT -dont_use sky130_fd_sc_hd__dfrbp* -dont_use sky130_fd_sc_hd__dfsbp* -dont_use sky130_fd_sc_hd__dfxbp* -dont_use sky130_fd_sc_hd__edfxbp*;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  techmap -map $G4_DIR/scan_dff_map_tied.v;
  hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO;
  opt_clean -purge;
  check -assert;
  stat -liberty $LIB_TT;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $G4_DIR/apb_uart_scan_sky130.v
" | tee "$G4_DIR/yosys_apb_uart_scan.log"

python3 "$V3_DIR/scripts/verify_scan_chain_struct.py" \
  --netlist "$G4_DIR/apb_uart_scan_sky130.v" --expected-ffs 118 --mode tied | tee "$G5_DIR/audit_apb_uart_scan.log"

echo "=== [G4.2] Synthesize top_uart with 100% Scan-DFFs (158/158, tied SCD/SCE=0) ==="
yosys -p "
  read_liberty -lib $LIB_TT;
  read_verilog ${TOPUART_RTL[*]};
  synth -top top_uart -flatten;
  check -assert;
  dfflibmap -liberty $LIB_TT -dont_use sky130_fd_sc_hd__dfrbp* -dont_use sky130_fd_sc_hd__dfsbp* -dont_use sky130_fd_sc_hd__dfxbp* -dont_use sky130_fd_sc_hd__edfxbp*;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  techmap -map $G4_DIR/scan_dff_map_tied.v;
  hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO;
  insbuf -buf sky130_fd_sc_hd__buf_1 A X;
  opt_clean -purge;
  check -assert;
  stat -liberty $LIB_TT;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $G4_DIR/top_uart_scan_sky130.v
" | tee "$G4_DIR/yosys_top_uart_scan.log"

echo "=== [G4.3] Synthesize tt_um_hust_apb_uart with 100% Scan-DFFs & Stitched Chain (158/158) ==="
yosys -p "
  read_verilog ${TT_RTL[*]};
  synth -top tt_um_hust_apb_uart -flatten;
  check -assert;
  dfflibmap -liberty $LIB_TT -dont_use sky130_fd_sc_hd__dfrbp* -dont_use sky130_fd_sc_hd__dfsbp* -dont_use sky130_fd_sc_hd__dfxbp* -dont_use sky130_fd_sc_hd__edfxbp*;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO;
  splitnets;
  opt_clean -purge;
  insbuf -buf sky130_fd_sc_hd__buf_1 A X;
  stat -liberty $LIB_TT;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $G4_DIR/tt_um_pre_scan_sky130.v
" | tee "$G4_DIR/yosys_tt_um_pre_scan.log"

python3 "$V3_DIR/scripts/scan_netlist_insert.py" \
  --input "$G4_DIR/tt_um_pre_scan_sky130.v" \
  --output "$G4_DIR/tt_um_scan_raw.v" \
  --mode chain

yosys -p "
  read_liberty -lib $LIB_TT;
  read_verilog -sv $G4_DIR/tt_um_scan_raw.v;
  hierarchy -check -top tt_um_hust_apb_uart;
  opt_clean -purge;
  check -assert;
  stat -liberty $LIB_TT;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $G4_DIR/tt_um_scan_sky130.v
" | tee "$G4_DIR/yosys_tt_um_scan.log"

python3 "$V3_DIR/scripts/verify_scan_chain_struct.py" \
  --netlist "$G4_DIR/tt_um_scan_sky130.v" --expected-ffs 158 --mode chain | tee "$G5_DIR/audit_tt_um_scan_prepnr.log"

echo "=== [G5] Export SVG Schematics (tx_bit_cnt, tx_baud_gen, rx_uart rts_n_q) ==="
yosys -q -p "
  read_verilog $RTL_DIR/tx_bit_cnt.v;
  synth -top tx_bit_cnt;
  dfflibmap -liberty $LIB_TT;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  techmap -map $G4_DIR/scan_dff_map_tied.v;
  opt_clean;
  show -format svg -prefix $G5_DIR/tx_bit_cnt_scan tx_bit_cnt
"
yosys -q -p "
  read_verilog $RTL_DIR/tx_baud_gen.v;
  synth -top tx_baud_gen;
  dfflibmap -liberty $LIB_TT;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  techmap -map $G4_DIR/scan_dff_map_tied.v;
  opt_clean;
  show -format svg -prefix $G5_DIR/tx_baud_gen_scan tx_baud_gen
"
yosys -q -p "
  read_verilog $RTL_DIR/rx_uart.v $RTL_DIR/rx_controller.v $RTL_DIR/rx_baud_gen.v $RTL_DIR/bit_cnt.v $RTL_DIR/tick_cnt.v;
  synth -top rx_uart;
  dfflibmap -liberty $LIB_TT;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  techmap -map $G4_DIR/scan_dff_map_tied.v;
  opt_clean;
  show -format svg -prefix $G5_DIR/rx_uart_rts_n rx_uart
"

echo "=== [G4.4] Export Post-Synth SS SDF for apb_uart & Run Questa Functional + SS SDF Smoke (20+H4.31) ==="
grep -v "clkinv_2" "$V3_DIR/sdc/apb_uart_pnr.sdc" > "$G4_DIR/apb_uart_pre_sdf.sdc"
echo "set_input_transition 0.15 [get_ports pclk]" >> "$G4_DIR/apb_uart_pre_sdf.sdc"
cat > "$G4_DIR/gen_apb_sdf.tcl" << EOF
read_liberty "$LIB_SS"
read_verilog "$G4_DIR/apb_uart_scan_sky130.v"
link_design apb_uart
read_sdc "$G4_DIR/apb_uart_pre_sdf.sdc"
report_checks -to [get_ports {rts_n}] -digits 4
write_sdf -divider . "$G4_DIR/apb_uart_scan_ss.sdf"
exit
EOF
sta -no_init -no_splash -exit "$G4_DIR/gen_apb_sdf.tcl" | tee "$G4_DIR/gen_apb_sdf.log"
! grep -E "INTERCONNECT pclk .*\((0\.[0-9]*[1-9]|[1-9])" "$G4_DIR/apb_uart_scan_ss.sdf"

python3 - "$G4_DIR/apb_uart_scan_sky130.v" "$G4_DIR/cdc_sync1_apb.txt" << 'PY'
import re, sys
txt = open(sys.argv[1]).read()
pat = re.compile(r'sky130_fd_sc_hd__(?:sdf|sedf|dfr|dfs|dfx|edf)\w+\s+(\S+)\s*\((.*?)\)\s*;', re.S)
target_q = re.compile(r'^\\u_(?:rx|tx)_uart\..*(?:rx_sync1|cts_n_sync1)\s*$')
hits = []
for inst, body in pat.findall(txt):
    qm = re.search(r'\.Q\(\s*(.*?)\s*\)', body)
    if qm and target_q.match(qm.group(1)):
        hits.append(inst)
open(sys.argv[2], "w").write("\n".join(hits) + ("\n" if hits else ""))
print("\n".join(hits))
PY
[ "$(wc -l < "$G4_DIR/cdc_sync1_apb.txt")" -eq 2 ]
readarray -t APB_CDC_IDS < "$G4_DIR/cdc_sync1_apb.txt"

GLS_DIR="$G4_DIR/questa_gls"
rm -rf "$GLS_DIR/work" "$GLS_DIR"/run_*
vlib "$GLS_DIR/work"
vlog -quiet -work "$GLS_DIR/work" +define+FUNCTIONAL "+define+UNIT_DELAY=#1" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$G4_DIR/apb_uart_scan_sky130.v"
(
  cd "$PUB_DIR"
  vlog -sv -mfcu -quiet -work "$GLS_DIR/work" -f files.f
)
vopt +acc -suppress 2685,2718,2732 -work "$GLS_DIR/work" tb_top -o tb_top_func_opt > "$GLS_DIR/vopt_apb.log" 2>&1

run_apb_func_one() {
  local t="$1"
  local rdir="$GLS_DIR/run_func_$t"
  mkdir -p "$rdir"
  echo 2 > "$rdir/sim.status"
  (
    cd "$rdir"
    vsim -c -quiet -suppress 2685,2718,2732 -lib "$GLS_DIR/work" tb_top_func_opt \
      +TEST="$t" +SEED=1 -l transcript \
      -do "onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1
  ) || true
  local line
  line=$(grep -E "PASS $t|FAIL $t" "$rdir/sim.log" | tail -n 1 | sed 's/^# //')
  echo "$t $line" > "$rdir/res.txt"
}
export -f run_apb_func_one
export GLS_DIR
cat "$PUB_DIR/suites/public.txt" | xargs -P "$JOBS" -I {} bash -c 'run_apb_func_one "$@"' _ {}
: > "$GLS_DIR/gls_20_results.txt"
for t in $(cat "$PUB_DIR/suites/public.txt"); do
  cat "$GLS_DIR/run_func_$t/res.txt" | tee -a "$GLS_DIR/gls_20_results.txt"
done
pass_cnt=$(grep -c " PASS " "$GLS_DIR/gls_20_results.txt")
echo "G4 Questa apb_uart Functional GLS: $pass_cnt/20 PASS"
[ "$pass_cnt" -eq 20 ]

echo "=== [G4.4b] Smoke check Post-Synth SS SDF on H4.31 (rts_n < 1.0 ns) ==="
rm -rf "$GLS_DIR/work_sdf" "$GLS_DIR"/run_sdf_smoke_*
vlib "$GLS_DIR/work_sdf"
vlog -quiet -work "$GLS_DIR/work_sdf" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$G4_DIR/apb_uart_scan_sky130.v"
(
  cd "$PUB_DIR"
  vlog -sv -mfcu -quiet -work "$GLS_DIR/work_sdf" -f files_hidden.f
)
vopt +acc -suppress 2685,2718,2732 -work "$GLS_DIR/work_sdf" tb_top -sdfmax "/tb_top/dut=$G4_DIR/apb_uart_scan_ss.sdf" -o tb_top_sdf_opt > "$GLS_DIR/vopt_apb_sdf.log" 2>&1
tcheck_apb=""
for id in "${APB_CDC_IDS[@]}"; do
  tcheck_apb+="tcheck_set /tb_top/dut/$id OFF; "
done
mkdir -p "$GLS_DIR/run_sdf_smoke_H4.31"
echo 2 > "$GLS_DIR/run_sdf_smoke_H4.31/sim.status"
(
  cd "$GLS_DIR/run_sdf_smoke_H4.31"
  vsim -c -quiet -t 1ps -suppress 2685,2718,2732 -lib "$GLS_DIR/work_sdf" tb_top_sdf_opt +TEST=H4.31 +SEED=1 -l transcript \
    -do "${tcheck_apb}onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1
)
cat "$GLS_DIR/run_sdf_smoke_H4.31/sim.log" | grep -E "PASS|FAIL|Error|Fatal" | tail -n 10
sync_err=$(grep -cE '^# \*\* (Error|Fatal):' "$GLS_DIR/run_sdf_smoke_H4.31/sim.log" || true)
[ "$sync_err" -eq 0 ] && grep -qE "^# PASS H4\.31( |$)" "$GLS_DIR/run_sdf_smoke_H4.31/sim.log"

echo "=== [G4.5] Questa Functional GLS: tt_um_scan_sky130.v (tb_tt_tapeout, tb_max_baud, tb_scan_chain) ==="
rm -rf "$GLS_DIR/work_tt"
vlib "$GLS_DIR/work_tt"
vlog -quiet -work "$GLS_DIR/work_tt" +define+FUNCTIONAL "+define+UNIT_DELAY=#1" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$G4_DIR/tt_um_scan_sky130.v" \
  "$ROOT/tb/tb_tt_tapeout.v" \
  "$ROOT/tb/tb_max_baud.v" \
  "$V3_DIR/tb/tb_scan_chain.v"

for tb in tb_tt_tapeout tb_max_baud tb_scan_chain; do
  vopt +acc -suppress 2685,2718 -work "$GLS_DIR/work_tt" "$tb" -o "${tb}_opt" > "$GLS_DIR/vopt_${tb}.log" 2>&1
  vsim -c -quiet -lib "$GLS_DIR/work_tt" "${tb}_opt" -do "run -all; quit -f" > "$GLS_DIR/${tb}_func_gls.log" 2>&1
  grep -E "SUMMARY|PASS|FAIL|Error|Fatal" "$GLS_DIR/${tb}_func_gls.log" | tail -n 5
  if grep -qE "FAIL=[1-9]|\[FAIL\]|Fatal|\*\* Error:" "$GLS_DIR/${tb}_func_gls.log" || ! grep -qE "SUMMARY|PASS" "$GLS_DIR/${tb}_func_gls.log"; then
    cat "$GLS_DIR/${tb}_func_gls.log"
    exit 1
  fi
done
rm -rf "$GLS_DIR/work" "$GLS_DIR/work_tt" "$GLS_DIR"/run_func_* "$GLS_DIR"/run_sdf_smoke_*

echo "=== [G6.1] Pre-Layout OpenSTA 3 Corners (top_uart_scan & tt_um_scan) ==="
cp "$ROOT/constraints.sdc" "$G6_DIR/constraints_top.sdc"
cd "$G6_DIR"
for corner in ss tt ff; do
  case "$corner" in
    ss) export LIB_FILE="$LIB_SS" ;;
    tt) export LIB_FILE="$LIB_TT" ;;
    ff) export LIB_FILE="$LIB_FF" ;;
  esac
  export TOP_MODULE="top_uart"
  export NETLIST_FILE="$G4_DIR/top_uart_scan_sky130.v"
  export SDC_FILE="$G6_DIR/constraints_top.sdc"
  sta -no_init -no_splash -exit "$G6_DIR/sta_common.tcl" > "$G6_DIR/sta_top_${corner}.log" 2>&1

  export TOP_MODULE="tt_um_hust_apb_uart"
  export NETLIST_FILE="$G4_DIR/tt_um_scan_sky130.v"
  export SDC_FILE="$V3_DIR/sdc/tt_um_v3_prepnr.sdc"
  sta -no_init -no_splash -exit "$G6_DIR/sta_common.tcl" > "$G6_DIR/sta_tt_${corner}.log" 2>&1

  echo "STA top_uart $corner:" && grep -E "^(wns|tns|worst slack)" "$G6_DIR/sta_top_${corner}.log"
  echo "STA tt_um    $corner:" && grep -E "^(wns|tns|worst slack)" "$G6_DIR/sta_tt_${corner}.log"
done

echo "=== [G6.2] Formal EQY: apb_uart RTL <-> apb_uart_scan_sky130.v ==="
python3 - << PY
src = open("$ROOT/formal/apb_uart_sky130.eqy.in").read()
src = src.replace("@ROOT@/rtl/*.v", "${APBUART_RTL[*]}")
src = src.replace("@NETLIST@", "$G4_DIR/apb_uart_scan_sky130.v")
src = src.replace("@CELL_MODELS@", "$G6_DIR/formal_pdk.v")
src = src.replace("o:tx_done_status", "o:tx_done_status o:rx_done_status o:parity_err_status o:rts_n")
src = src.replace("gold-match u_rx_uart.reset_release_pending", "gold-match u_rx_uart.rts_n_q")
open("$G6_DIR/apb_uart_scan.eqy", "w").write(src)
PY
eqy -j "$JOBS" -f "$G6_DIR/apb_uart_scan.eqy" | tee "$G6_DIR/eqy_apb_uart.log"

echo "=== [G6.3] Formal EQY: tt_um_hust_apb_uart Functional Mode (test_mode=0, scan_en=0) ==="
cat > "$G6_DIR/eqy_func_top.v" << "EOF"
module eqy_func_top (
    input  wire [4:0] ui_func,
    input  wire       scan_in_unused,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    tt_um_hust_apb_uart dut (
        .ui_in  ({1'b0, scan_in_unused, 1'b0, ui_func}),
        .uo_out (uo_out),
        .uio_in (uio_in),
        .uio_out(uio_out),
        .uio_oe (uio_oe),
        .ena    (ena),
        .clk    (clk),
        .rst_n  (rst_n)
    );
endmodule
EOF

python3 - << PY
src = open("$ROOT/build/eqy_post_pnr_v2/tt_um_hust_apb_uart_pnr.eqy").read()
drop = {
    "gold-match parity_err_status",
    "gold-match rx_done_status",
    "gold-match uart_top.pwrite",
    "gold-match uart_top.u_apb_uart.u_rx_uart.reset_release_pending",
}
matches = [
    l.strip().replace("gold-match ", "gold-match dut.")
    for l in src.splitlines()
    if l.strip().startswith("gold-match ") and l.strip() not in drop
]
eqy_txt = f"""[gold]
read_verilog -formal $RTL_DIR/*.v $G6_DIR/eqy_func_top.v
prep -top eqy_func_top -flatten
splitnets
iopadmap -bits -outpad \$_BUF_ A:Y o:uo_out

[gate]
read_verilog -formal -sv $G6_DIR/formal_pdk.v $G4_DIR/tt_um_scan_sky130.v $G6_DIR/eqy_func_top.v
hierarchy -check -top eqy_func_top
prep -top eqy_func_top -flatten
splitnets
iopadmap -bits -outpad \$_BUF_ A:Y o:uo_out

[match eqy_func_top]
nodefault
""" + "\n".join(matches) + """

[script]
async2sync

[strategy simple]
use sat
depth 10

[strategy pdr]
apply *
use sby
engine abc pdr
timeout 180
"""
open("$G6_DIR/tt_um_scan_prepnr.eqy", "w").write(eqy_txt)
PY
eqy -j "$JOBS" -f "$G6_DIR/tt_um_scan_prepnr.eqy" | tee "$G6_DIR/eqy_tt_um_prepnr.log"

echo "=== [G6.4] SBY Sequential Miter (spi2apb V1 <-> V3 rtl/spi2apb.v) ==="
cp "$ROOT/build/g4_g6_v2/spi_miter/"{spi2apb_v1.v,miter.sv,spi2apb_v1_v2.sby} "$G6_DIR/spi_miter/"
cp "$RTL_DIR/spi2apb.v" "$G6_DIR/spi_miter/spi2apb_v2.v"
sed -i "s|build/g4_g6_v2/spi_miter/|$G6_DIR/spi_miter/|g" "$G6_DIR/spi_miter/spi2apb_v1_v2.sby"
sby -f "$G6_DIR/spi_miter/spi2apb_v1_v2.sby" -d "$G6_DIR/spi_miter/sby_work" | tee "$G6_DIR/spi_miter/sby.log"

echo "=== G4-G6 FAST GATE COMPLETE ==="
