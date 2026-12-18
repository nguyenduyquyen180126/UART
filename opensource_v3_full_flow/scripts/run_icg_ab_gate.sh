#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
RTL_DIR="$V3_DIR/rtl"
AB_DIR="$V3_DIR/g5_dft_scan/icg_ab_gate"

SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
LIB_TT="$SKY130_HD/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
LIB_SS="$SKY130_HD/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"

rm -rf "$AB_DIR"
mkdir -p "$AB_DIR/questa" "$AB_DIR/cts_probe"

TT_RTL=(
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
  "$RTL_DIR/spi2apb.v"
  "$RTL_DIR/top_uart.v"
  "$RTL_DIR/tt_um_hust_apb_uart.v"
)

echo "=== [AB.1] Variant A (No-ICG Full-Scan) ==="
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
  write_verilog -noattr -noexpr -nohex -nodec -defparam $AB_DIR/tt_noicg_pre.v
" > "$AB_DIR/yosys_noicg_pre.log" 2>&1
python3 "$V3_DIR/scripts/scan_netlist_insert.py" --input "$AB_DIR/tt_noicg_pre.v" --output "$AB_DIR/tt_noicg_raw.v" --mode chain
yosys -p "
  read_liberty -lib $LIB_TT;
  read_verilog -sv $AB_DIR/tt_noicg_raw.v;
  hierarchy -check -top tt_um_hust_apb_uart;
  opt_clean -purge;
  check -assert;
  stat -liberty $LIB_TT;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $AB_DIR/tt_noicg_scan.v
" > "$AB_DIR/yosys_noicg.log" 2>&1
grep -E "Number of cells:|Chip area" "$AB_DIR/yosys_noicg.log"

echo "=== [AB.2] Variant B (Yosys clockgate sdlclkp_1 + Full-Scan) ==="
yosys -p "
  read_verilog ${TT_RTL[*]};
  synth -top tt_um_hust_apb_uart -flatten;
  check -assert;
  clockgate -min_net_size 3 -pos sky130_fd_sc_hd__sdlclkp_1 GATE:CLK:GCLK -tie_lo SCE;
  dfflibmap -liberty $LIB_TT -dont_use sky130_fd_sc_hd__dfrbp* -dont_use sky130_fd_sc_hd__dfsbp* -dont_use sky130_fd_sc_hd__dfxbp* -dont_use sky130_fd_sc_hd__edfxbp*;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO;
  splitnets;
  opt_clean -purge;
  insbuf -buf sky130_fd_sc_hd__buf_1 A X;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $AB_DIR/tt_icg_pre.v
" > "$AB_DIR/yosys_icg_pre.log" 2>&1
python3 "$V3_DIR/scripts/scan_netlist_insert.py" --input "$AB_DIR/tt_icg_pre.v" --output "$AB_DIR/tt_icg_raw.v" --mode chain
yosys -p "
  read_liberty -lib $LIB_TT;
  read_verilog -sv $AB_DIR/tt_icg_raw.v;
  hierarchy -check -top tt_um_hust_apb_uart;
  opt_clean -purge;
  check -assert;
  stat -liberty $LIB_TT;
  write_verilog -noattr -noexpr -nohex -nodec -defparam $AB_DIR/tt_icg_scan.v
" > "$AB_DIR/yosys_icg.log" 2>&1
grep -E "Number of cells:|Chip area|sdlclkp|sedfxtp|sdfxtp|sdfrtp|sdfstp" "$AB_DIR/yosys_icg.log"

echo "=== [AB.3] Structural Scan + ICG Audit ==="
python3 "$V3_DIR/scripts/verify_scan_chain_struct.py" --netlist "$AB_DIR/tt_icg_scan.v" --expected-ffs 158 --mode chain | tee "$AB_DIR/audit_icg.log"

echo "=== [AB.4] OpenSTA Check on Variant B (ICG) ==="
cat > "$AB_DIR/sta_icg.tcl" << EOF
read_liberty "$LIB_SS"
read_verilog "$AB_DIR/tt_icg_scan.v"
link_design tt_um_hust_apb_uart
read_sdc "$V3_DIR/sdc/tt_um_v3_prepnr.sdc"
check_setup -verbose
report_checks -path_delay max -digits 3
report_checks -path_delay min -digits 3
report_checks -to [get_ports {uo_out[1]}] -digits 3
report_wns -digits 3
report_power -digits 6
exit
EOF
sta -no_init -no_splash -exit "$AB_DIR/sta_icg.tcl" > "$AB_DIR/sta_icg_ss.log" 2>&1
grep -E "^(wns|tns|Total|---|.*rts_n_q|.*uo_out\[1\])" "$AB_DIR/sta_icg_ss.log" | head -n 30 || true

echo "=== [AB.5] Questa Functional GLS on Variant B (ICG) ==="
vlib "$AB_DIR/questa/work"
vlog -quiet -work "$AB_DIR/questa/work" +define+FUNCTIONAL "+define+UNIT_DELAY=#1" \
  "$SKY130_HD/verilog/primitives.v" \
  "$SKY130_HD/verilog/sky130_fd_sc_hd.v" \
  "$AB_DIR/tt_icg_scan.v" \
  "$ROOT/tb/tb_tt_tapeout.v" \
  "$ROOT/tb/tb_max_baud.v" \
  "$V3_DIR/tb/tb_scan_chain.v"

for tb in tb_tt_tapeout tb_max_baud tb_scan_chain; do
  vopt +acc -suppress 2685,2718 -work "$AB_DIR/questa/work" "$tb" -o "${tb}_opt" > "$AB_DIR/questa/vopt_${tb}.log" 2>&1
  vsim -c -quiet -lib "$AB_DIR/questa/work" "${tb}_opt" -do "run -all; quit -f" > "$AB_DIR/questa/${tb}.log" 2>&1
  echo "--- Questa $tb (ICG) ---"
  grep -E "SUMMARY|PASS|FAIL|Error|Fatal" "$AB_DIR/questa/${tb}.log" | tail -n 5
done

echo "=== [AB.6] Formal EQY Test on Variant B (ICG + sdlclkp) ==="
cat > "$AB_DIR/eqy_func_top.v" << "EOF"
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
matches = [
    l.strip()
    .replace("u_rx_uart.reset_release_pending", "u_rx_uart.rts_n_q")
    .replace("gold-match ", "gold-match dut.")
    for l in src.splitlines()
    if l.strip().startswith("gold-match ")
]
eqy_txt = f"""[gold]
read_verilog -formal $RTL_DIR/*.v $AB_DIR/eqy_func_top.v
prep -top eqy_func_top -flatten
splitnets
iopadmap -bits -outpad \$_BUF_ A:Y o:uo_out

[gate]
read_verilog -formal -sv $V3_DIR/g6_sta_lec/formal_pdk.v $AB_DIR/tt_icg_scan.v $AB_DIR/eqy_func_top.v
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
timeout 120
"""
open("$AB_DIR/tt_icg_async2sync.eqy", "w").write(eqy_txt)
PY

if eqy -f "$AB_DIR/tt_icg_async2sync.eqy" > "$AB_DIR/eqy_icg_async2sync.log" 2>&1; then
  echo "EQY ICG async2sync: PASS"
else
  echo "EQY ICG async2sync: FAIL (checking tail)"
  tail -n 20 "$AB_DIR/eqy_icg_async2sync.log"
fi

echo "=== ICG A/B GATE CHECK COMPLETE ==="
