#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCAN_DIR="$ROOT/scan_dff_full_flow"
RTL_DIR="$SCAN_DIR/rtl"
OUT_DIR="$SCAN_DIR/g1_g3_dv"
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

echo "=== [G2.1] tb_tx_uart ==="
iverilog -g2012 -s tb_tx_uart -o sim_tx.vvp \
  "$RTL_DIR/tx_uart.v" "$RTL_DIR/tx_controller.v" "$RTL_DIR/tx_baud_gen.v" "$RTL_DIR/tx_tick_cnt.v" "$RTL_DIR/tx_bit_cnt.v" \
  "$ROOT/tb/tb_tx_uart.v"
vvp sim_tx.vvp | tee g2_tb_tx_uart.log

echo "=== [G2.2] tb_rx_uart ==="
iverilog -g2012 -s tb_rx_uart -o sim_rx.vvp \
  "$RTL_DIR/rx_uart.v" "$RTL_DIR/rx_controller.v" "$RTL_DIR/rx_baud_gen.v" "$RTL_DIR/bit_cnt.v" "$RTL_DIR/tick_cnt.v" \
  "$ROOT/tb/tb_rx_uart.v"
vvp sim_rx.vvp | tee g2_tb_rx_uart.log

echo "=== [G2.3] tb_apb_uart ==="
iverilog -g2012 -s tb_apb_uart -o sim_apb.vvp \
  "${APBUART_SRCS[@]}" \
  "$ROOT/tb/models/uart_rx_virtual.v" "$ROOT/tb/models/uart_tx_virtual.v" \
  "$ROOT/tb/tb_apb_uart.v"
vvp sim_apb.vvp | tee g2_tb_apb_uart.log

echo "=== [G2.4] tb_spi2apb ==="
iverilog -g2012 -s tb_spi2apb -o sim_spi2apb.vvp \
  "${APBUART_SRCS[@]}" "$RTL_DIR/spi2apb.v" "$RTL_DIR/top_uart.v" \
  "$ROOT/tb/tb_spi2apb.v"
vvp sim_spi2apb.vvp | tee g2_tb_spi2apb.log

echo "=== [G2.5] tb_tt_tapeout ==="
iverilog -g2012 -s tb_tt_tapeout -o sim_tt.vvp \
  "${ALL_TT_SRCS[@]}" \
  "$ROOT/tb/tb_tt_tapeout.v"
vvp sim_tt.vvp | tee g2_tb_tt_tapeout.log

echo "=== [G2.6] tb_max_baud ==="
iverilog -g2012 -s tb_max_baud -o sim_max_baud.vvp \
  "${ALL_TT_SRCS[@]}" \
  "$ROOT/tb/tb_max_baud.v"
vvp sim_max_baud.vvp | tee g2_tb_max_baud.log

rm -f "$OUT_DIR"/*.vvp "$OUT_DIR"/*.vcd
echo "=== ALL 6 ICARUS SUITES PASSED ==="
