# Báo cáo PPA & Nghiệm thu Full-Flow ASIC G1–G9 — Bản Full-Scan DFT (`tt_um_hust_apb_uart`, Sky130A)

> **Phiên bản**: `V2-Scan R4 Final` (`158/158` Scan-DFF + Physical 2-opt TSP Scan Chain)
> **Công nghệ & Die**: SkyWater `sky130A` (`sky130_fd_sc_hd`, `open_pdks 792ef67`), Tiny Tapeout `1×1` (`161.000 × 111.520 µm²`, core `16,493.3 µm²`)
> **Tần số & Baudrate mục tiêu**: `clk = 25 MHz` (`40 ns`), max baud = **`1,562,500 bps`** (`BAUD = 16'h0001`, Spec `za.html` E5 ceiling), max Fmax sau P&R = **`134.67 MHz`** (`max_ss_100C_1v60` R2R)

---

## 1. Kiến trúc DFT & Tối ưu không chạm RTL lõi
- **Không sửa 14 file RTL lõi V2** ([rtl/](../rtl/)): phân tích cho thấy `1,562,500 bps` @ `25 MHz` đã đạt giới hạn Spec `za.html` (`div_int >= 1`, `E5`), số FF (`158` ở chip / `118` ở `apb_uart`) đã ở mức tối thiểu kiến trúc, và `checker.sv` khóa chính xác chu kỳ APB/UART.
- **Tích hợp Scan-Chain ở cấp Gate & Physical trong** [tt_um_hust_apb_uart.v](../rtl/tt_um_hust_apb_uart.v), [scan_netlist_insert.py](../scripts/scan_netlist_insert.py), [stitch_scan_chain_odb.py](../scripts/stitch_scan_chain_odb.py) và [dft_scan_librelane_flow.py](../scripts/dft_scan_librelane_flow.py):
  - Map **100% FF (158/158)** sang single-output Scan-DFF Sky130A HD: `58× sdfrtp_1`, `13× sdfstp_1`, `51× sdfxtp_1`, `36× sedfxtp_1`; chặn hoàn toàn họ `bp/bb` (`sdfrbp*`, `sdfsbp*`, `sdfxbp*`, `sedfxbp*`, `sdfbb*`).
  - Chân Tiny Tapeout DFT: `ui_in[5]=scan_en`, `ui_in[6]=scan_in`, `ui_in[7]=test_mode`, `uo_out[7]=scan_out`.
  - Gating an toàn: `eff_scan_en = ui_in[7] & ui_in[5]` qua `_dft_sce_gate_` (kết hợp buffer tree của OpenROAD), và `uo_out[7] = ui_in[7] ? scan_out_raw : 1'b0` qua `_dft_so_gate_`. Khi `test_mode=0`, `uo_out[7]` luôn là `0` và mọi Flip-Flop giữ nguyên đường chức năng `D/DE`.
  - Bước `Odb.StitchScanChain` chạy sau `GlobalPlacement` sắp xếp **158** Scan-DFF theo đường **2-opt TSP** từ `ui_in[6]` tới `uo_out[7]`, giảm **`43.4%`** Manhattan HPWL scan chain (`2,713.75 µm -> 1,536.22 µm` ở R4).

---

## 2. Quá trình tối ưu PPA qua các vòng P&R (`V2 Non-Scan` vs `R1 → R4`)

| Hạng mục / Phiên bản | `V2 Non-Scan R5` | `V2-Scan R1` | `V2-Scan R2` | `V2-Scan R3` | `V2-Scan R4 (Final)` | Chênh R4 vs V2 |
|---|---|---|---|---|---|---|
| **Chiến lược chính** | Non-scan baseline | Density `68%`, `slew 45/55`, `clkbuf 4/2`, `CTS cap 0.04` | Density `60%`, `slew 30/35`, `clkbuf 4/2/1`, `CTS cap 0.055` | Density `60%`, `slew 43/50`, `clkbuf 4/2/1`, `CTS cap 0.055` | Density `60%`, `slew 35/55`, `clkbuf 4/2/1`, `CTS cap 0.055` | Tách pre/post-GRT slew chống phình buffer |
| **Scan-DFF / Tổng FF** | `0 / 158` | `158 / 158` | `158 / 158` | `158 / 158` | **`158 / 158`** | **Full-Scan 100%** |
| **Stdcell Area (µm²)** | `9,145.02` | `10,689.0` | `10,149.7` | `10,450.0` | **`10,341.20`** | `+1,196.18` (`+1,004.7` nội tại mux FF, chỉ `+191.5` overhead ngoài FF!) |
| **Core Utilization (%)** | `55.45%` | `64.81%` | `61.54%` | `63.36%` | **`62.70%`** | `+7.25%` |
| **Stdcell Count** | `1,228` | `1,297` | `1,211` | `1,274` | **`1,253`** | `+25` |
| **Timing Repair Buffers** | `191` (`977.19 µm²`) | `261` (`1,422.61 µm²`) | `174` (`1,019.73 µm²`) | `237` (`1,297.49 µm²`) | **`215` (`1,196.15 µm²`)** | `-226.46 µm²` so với R1 |
| **Wirelength (µm) / Vias** | `21,429` / `6,729` | `26,637` / `8,249` | `26,422` / `7,811` | `26,959` / `8,052` | **`26,798` / `7,917`** | Routing 0 DRC, 0 Antenna |
| **Clock Power `nom_tt` (µW)** | `130.00` | `150.77` | `127.32` | `126.01` | **`126.48`** | **`-3.52 µW` (thấp hơn Non-Scan!)** |
| **Total Power `nom_tt` (µW)** | `378.87` | `702.30` (unconstrained) | `662.38` | `674.70` | **`670.44` (`393 µW` Mission-Mode)** | **`+9 µW` (+2.3%) Mission-Mode vs V2 STA (`384 µW`)** |
| **Worst Corner Power (µW)** | `444.16` | `825.17` | `779.53` | `793.25` | **`788.53`** | `-36.64 µW` vs R1 |
| **Setup WS `max_ss` (ns)** | `+20.4547` | `+20.2438` | `+21.2564` | `+21.4274` | **`+21.5749`** | **`+1.1202 ns` (tốt hơn V2)** |
| **Setup R2R `max_ss` (ns / MHz)** | `+32.3784` (`131.2 MHz`) | `+32.8064` (`139.0 MHz`) | `+32.6361` (`135.8 MHz`) | `+32.7763` (`138.4 MHz`) | **`+32.5742` (`134.67 MHz`)** | **`+3.5 MHz` (nhanh hơn V2!)** |
| **Hold WS `min_ff` (ns)** | `+0.0577` | `+0.0558` | `+0.0560` | `+0.0598` | **`+0.0540`** | **9/9 PVT `0` hold vio** |
| **Max Slew / Cap Vio (9 PVT)** | `0 / 0` | `0 / 0` | `45 / 0` | `7 / 0` | **`0 / 0`** | **9/9 PVT sạch 100%** |
| **Magic / KLayout DRC / LVS** | `0 / 0 / 0` | `0 / 0 / 0` | `0 / 0 / 0` | `0 / 0 / 0` | **`0 / 0 / 0`** | **Signoff sạch 100%** |

> **Giải thích chênh lệch Power unconstrained vs Mission-Mode**: Trong OpenSTA mặc định không gán `set_case_analysis 0` cho `ui_in[5..7]`, công cụ giả định các chân `scan_en`/`test_mode`/`scan_in` đảo mức ngẫu nhiên mỗi chu kỳ (`0.1`), làm kích hoạt công suất giả qua nhánh `_dft_sce_gate_` và 158 đường `.SCE`/`.SCD`. Khi khóa chế độ hoạt động thực tế `set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]`, tổng công suất Mission-Mode của `R4` tại `nom_tt_025C_1v80` đo bằng OpenSTA đạt **`393 µW`** (`Sequential 207 µW + Combinational 57.0 µW + Clock 129 µW`), chỉ cao hơn `+9 µW` (`+2.3%`) so với đo tương đương trên V2 non-scan (`384 µW`), riêng phần logic tổ hợp thậm chí thấp hơn (`57.0 µW` vs `62.5 µW`).
>
> **Ghi chú thử nghiệm `SYNTH_ABC_DFF: true`**: Trước P&R (`g5_dft_scan/ab_opt_study/`), `abc -dff` giảm được `-102.6 µm²` (`9,620.48 -> 9,517.88 µm²`), nhưng khi thử trong LibreLane, `dretime` xóa sạch 13 `sdfstp_1` async-set FF và phá vỡ ánh xạ FF theo tên cho Formal EQY nên đã loại bỏ ở R2–R4.

---

## 3. Bảng tổng hợp kiểm chứng End-to-End (`G1–G9`)

| Gate | Hạng mục kiểm chứng | Kết quả đo thực tế | File bằng chứng |
|---|---|---|---|
| **G1** | Verilator `-Wall` (3 top) + Static RTL check | **0 warnings, 0 violations** | [g1_verilator_lint.log](../g1_g3_dv/g1_verilator_lint.log), [g1_static_check.log](../g1_g3_dv/g1_static_check.log) |
| **G2** | Icarus Verilog **6/6** suites (`tb_tx_uart` 141 TC, `tb_rx_uart` 139 TC, `tb_apb_uart` 833 chk, `tb_spi2apb` 132 chk, `tb_tt_tapeout` 728 chk, `tb_max_baud` 137 chk) | **6/6 PASS (1,562,500 bps @ 25 MHz)** | [g2_tb_max_baud.log](../g1_g3_dv/g2_tb_max_baud.log), [g2_tb_tt_tapeout.log](../g1_g3_dv/g2_tb_tt_tapeout.log) |
| **G3** | Questa `SUITE=all` (`tb_top.sv` 128 testcases) | **128/128 PASS** (`13,090,480` checks, `0` errors) | [g3_questa_summary.txt](../g1_g3_dv/g3_questa_summary.txt), [g3_questa_128_summary.csv](../g1_g3_dv/g3_questa_128_summary.csv) |
| **G4** | Yosys Scan-DFF synthesis (`apb_uart` `7,676.11 µm²`, `top_uart` `10,656.47 µm²`, `tt_um` `8,443.10 µm²`) + Questa Functional GLS | `apb_uart`: **20/20 PASS** (`563,273` chk); `tt_um`: `tb_tt_tapeout` **728/728**, `tb_max_baud` **137/137**, `tb_scan_chain` **85/85** | [gls_20_results.txt](../g4_synth_gls/questa_gls/gls_20_results.txt), [tb_scan_chain_func_gls.log](../g4_synth_gls/questa_gls/tb_scan_chain_func_gls.log) |
| **G5** | Audit `158/158` Scan-DFF, không `bp/bb`, chuỗi `ui_in[6]->...->uo_out[7]`, 2 sơ đồ SVG | **158/158 PASS**, `0` non-scan | [audit_tt_um_scan_prepnr.log](../g5_dft_scan/audit_tt_um_scan_prepnr.log), [tx_bit_cnt_scan.svg](../g5_dft_scan/tx_bit_cnt_scan.svg), [tx_baud_gen_scan.svg](../g5_dft_scan/tx_baud_gen_scan.svg) |
| **G6** | OpenSTA 3 corners (`ss/tt/ff`) + EQY (`apb_uart` & `tt_um` @ `test_mode=0`) + SBY BMC 80 frames (`spi2apb`) | Setup WNS `0.000`; EQY **DONE PASS**; SBY **80/80 PASS** | [eqy_tt_um_prepnr.log](../g6_sta_lec/eqy_tt_um_prepnr.log), [sby.log](../g6_sta_lec/spi_miter/sby.log) |
| **G7** | LibreLane `ScanDffClassic` P&R (`R4 -> runs/wokwi`) + **9/9** PVT STA + DRC/LVS/Antenna | **0/0/0/0/0** mọi corner & physical check, IR-drop `38.1/40.8 µV` | [r1_to_r4_ppa_comparison.csv](../g7_pnr/r1_to_r4_ppa_comparison.csv), [summary.rpt](../tinytapeout_scan/runs/wokwi/57-openroad-stapostpnr/summary.rpt) |
| **G8 (Chip)** | Post-P&R Scan Audit (`158/158`) + Post-P&R EQY + **9/9** Full-Timing SDF GLS (`nom_tt`, `max_ss`, `min_ff`; `0` `tcheck_set OFF` ở `tb_scan_chain`) | EQY **PASS (`25s`)**; `tb_tt_tapeout` **3× 728/728**, `tb_max_baud` **3× 137/137**, `tb_scan_chain` **3× 85/85**, **0 Sync Timing Errors** | [eqy_tt_pnr.log](../g8_post_pnr/eqy_tt_pnr.log), [post_pnr_scan_struct.log](../g8_post_pnr/post_pnr_scan_struct.log), [questa_sdf/](../g8_post_pnr/questa_sdf/) |
| **G8 (IP Ext)** | Standalone `apb_uart` (`118/118` Scan-DFFs tied, `9,047.43 µm²`, `62.25%` util, `160.9 MHz`) + EQY + **60/60** SDF GLS | EQY **PASS (`35s`)**; **60/60 PASS** (`1,689,819` chk, `0` errors) | [eqy_apb_pnr.log](../apb_uart_standalone/eqy_apb_pnr.log), [summary_60.csv](../apb_uart_standalone/gls_sdf_20x3/summary_60.csv) |
| **G9** | `tt_tool.py --check-docs` & `--create-tt-submission` + TT Precheck + KLayout GDS + Golden integrity | **17/17 ✅**; `161×111.52 µm²`, `0 met5`; **22/22 Golden SHA-256 MATCH** | [precheck_results.md](../g9_signoff/precheck_results.md), [klayout_audit.log](../g9_signoff/klayout_audit.log), [run_manifest.json](../tinytapeout_scan/run_manifest.json) |
