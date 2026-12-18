#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
V3_DIR="$ROOT/opensource_v3_full_flow"
RTL_DIR="$V3_DIR/rtl"
OUT_DIR="$V3_DIR/g1_g3_dv"
mkdir -p "$OUT_DIR"

export PATH="$HOME/miniconda3/bin:$PATH"

APBUART_SRCS=(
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

ALL_TT_SRCS=(
  "${APBUART_SRCS[@]}"
  "$RTL_DIR/spi2apb.v"
  "$RTL_DIR/top_uart.v"
  "$RTL_DIR/tt_um_hust_apb_uart.v"
)

cd "$OUT_DIR"

echo "=== [G2] Compiling & running 6 Icarus Verilog suites in parallel ==="
iverilog -g2012 -s tb_tx_uart -o sim_tx.vvp \
  "$RTL_DIR/tx_uart.v" "$RTL_DIR/tx_controller.v" "$RTL_DIR/tx_baud_gen.v" "$RTL_DIR/tx_tick_cnt.v" "$RTL_DIR/tx_bit_cnt.v" \
  "$ROOT/tb/tb_tx_uart.v"
iverilog -g2012 -s tb_rx_uart -o sim_rx.vvp \
  "$RTL_DIR/rx_uart.v" "$RTL_DIR/rx_controller.v" "$RTL_DIR/rx_baud_gen.v" "$RTL_DIR/bit_cnt.v" "$RTL_DIR/tick_cnt.v" \
  "$V3_DIR/tb/tb_rx_uart.v"
iverilog -g2012 -s tb_apb_uart -o sim_apb.vvp \
  "${APBUART_SRCS[@]}" \
  "$ROOT/tb/models/uart_rx_virtual.v" "$ROOT/tb/models/uart_tx_virtual.v" \
  "$ROOT/tb/tb_apb_uart.v"
iverilog -g2012 -s tb_spi2apb -o sim_spi2apb.vvp \
  "${APBUART_SRCS[@]}" "$RTL_DIR/spi2apb.v" "$RTL_DIR/top_uart.v" \
  "$ROOT/tb/tb_spi2apb.v"
iverilog -g2012 -s tb_tt_tapeout -o sim_tt.vvp \
  "${ALL_TT_SRCS[@]}" \
  "$ROOT/tb/tb_tt_tapeout.v"
iverilog -g2012 -s tb_max_baud -o sim_max_baud.vvp \
  "${ALL_TT_SRCS[@]}" \
  "$ROOT/tb/tb_max_baud.v"

vvp sim_tx.vvp       > g2_tb_tx_uart.log 2>&1 & p1=$!
vvp sim_rx.vvp       > g2_tb_rx_uart.log 2>&1 & p2=$!
vvp sim_apb.vvp      > g2_tb_apb_uart.log 2>&1 & p3=$!
vvp sim_spi2apb.vvp  > g2_tb_spi2apb.log 2>&1 & p4=$!
vvp sim_tt.vvp       > g2_tb_tt_tapeout.log 2>&1 & p5=$!
vvp sim_max_baud.vvp > g2_tb_max_baud.log 2>&1 & p6=$!

wait $p1 $p2 $p3 $p4 $p5 $p6

for f in g2_tb_tx_uart.log g2_tb_rx_uart.log g2_tb_apb_uart.log g2_tb_spi2apb.log g2_tb_tt_tapeout.log g2_tb_max_baud.log; do
  echo "--- $f ---"
  tail -n 6 "$f"
  if grep -qE "\[FAIL\]|FAIL=[1-9]|FAILED TESTCASES\s*:\s*[1-9]|VERDICT: FAILURES" "$f"; then
    echo "ERROR detected in $f" >&2
    exit 1
  fi
done

rm -f "$OUT_DIR"/*.vvp "$OUT_DIR"/*.vcd
echo "=== ALL 6 ICARUS SUITES PASSED ==="
