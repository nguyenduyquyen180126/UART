# HUST APB UART (Full-Scan DFT Edition)

Tiny Tapeout 1x1 wrapper for the SPI-to-APB UART design with full-scan Design For Testability (DFT) inserted across all 158 flip-flops (`sdfrtp`, `sdfstp`, `sdfxtp`, `sedfxtp`). `clk` is the sole system clock (`25 MHz`); SPI and UART inputs are synchronized into `clk`.

## Pin mapping

- `ui_in[0]`: UART RX
- `ui_in[1]`: UART CTS_N
- `ui_in[2]`: SPI CS_N
- `ui_in[3]`: SPI SCLK
- `ui_in[4]`: SPI MOSI
- `ui_in[5]`: DFT Scan Enable (`scan_en`, effective scan shift = `test_mode & scan_en`)
- `ui_in[6]`: DFT Scan Data Input (`scan_in`)
- `ui_in[7]`: DFT Test Mode (`test_mode`; must be `0` for normal UART operation)
- `uo_out[0]`: UART TX
- `uo_out[1]`: UART RTS_N
- `uo_out[2]`: SPI MISO
- `uo_out[3]`: UART TX_DONE
- `uo_out[4]`: UART RX_DONE
- `uo_out[5]`: UART PARITY_ERR
- `uo_out[6]`: UART IRQ
- `uo_out[7]`: DFT Scan Data Output (`scan_out`, gated to `0` when `test_mode == 0`)
- `uio_*`: unused, all outputs disabled
