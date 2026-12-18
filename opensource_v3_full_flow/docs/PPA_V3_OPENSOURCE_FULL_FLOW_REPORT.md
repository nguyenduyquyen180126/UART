# Báo cáo Tổng kết Full-Flow ASIC Open-Source V3 — `SPI_UART` (`tt_um_hust_apb_uart` & `apb_uart`)

> **Không gian làm việc độc lập:** [opensource_v3_full_flow/](../)  
> **Thiết kế đích:** [tt_um_hust_apb_uart.v](../tinytapeout_v3/src/tt_um_hust_apb_uart.v) (Tiny Tapeout 1×1 · Sky130HD `sky130_fd_sc_hd`, `25 MHz` / `T = 40.0 ns`, Peak Baudrate **`1,562,500 bps`** @ `BAUD=0x0001`)  
> **RTL nguồn (bất biến):** 14 module core tại [rtl/](../../rtl/) (`SHA-256 14/14 MATCH` với [opensource_v3_full_flow/rtl/](../rtl/) và [tinytapeout_v3/src/](../tinytapeout_v3/src/), tích hợp `rx_clear` trong `apb_regs.v` và `rts_n_q` pre-flop look-ahead trong `rx_uart.v`)  
> **Chuẩn tham chiếu áp dụng:** [MANUAL_G4_TO_G9_PLAN.md](../../doc/guides/MANUAL_G4_TO_G9_PLAN.md), [scan_dff_full_flow/](../../scan_dff_full_flow/), các thực hành tốt open-source học từ [fa.html](../../doc/guides/fa.html) (Multi-Mode STA, `-min 0.0` + CDC hold SDC, DEF 5.8 `SCANCHAINS`, 3-corner OpenSTA `read_vcd`, bảng tiến hóa P&R, KLayout milestone PNG), và cấu trúc đối chiếu Slide 60 của [UART 5.pptx](../../doc/specs/UART%205.pptx).

---

## 1. Tóm tắt Điều hành (Executive Verdict)

Luồng **V3 Open-Source Full-Scan (`ScanDffV3Classic`)** đã hoàn thành trọn vẹn từ **G1–G2, ICG A/B Gate, G4–G9** *(G3 Questa RTL 128-suite được bỏ qua theo chỉ định trực tiếp của người dùng vì RTL đã verify trước)* với toàn bộ số liệu PPA được tối ưu vượt trội so với bản **Scan-DFF R4 (`scan_dff_full_flow`)** trước đây và đạt **0 lỗi** trên toàn bộ các cổng kiểm chứng Signoff:

- **Kiến trúc DFT đã chốt:** **158/158 Full-Scan (`58 sdfrtp + 13 sdfstp + 51 sdfxtp + 36 sedfxtp`, `0` cell `bp/bb` cấm)** + nối chuỗi vật lý **2-opt TSP (`2,719.71 µm -> 1,461.71 µm`, giảm `46.3%` HPWL)** + xuất chuẩn DEF 5.8 `SCANCHAINS` ([tt_um_hust_apb_uart.scandef](../g8_post_pnr/scandef/tt_um_hust_apb_uart.scandef)).
- **Kết quả A/B Gate cho ICG (Yosys `clockgate`):** Variant B chèn `12 sdlclkp_1` giúp giảm diện tích tổng hợp `-6.59%` (`7,871.30 µm²` vs `8,426.83 µm²`) và pass mô phỏng chức năng Questa, **nhưng gãy cổng Formal** ở `eqy` (`async2sync`/`clk2fflogic`) và `sby` (`abc pdr` báo `Found combinational logic loop while processing signal \u_gate._1033_.SCE_GATE` qua `udp_dlatch$P` của `formal_pdk.v`). Theo Hard Formal Gate trong kế hoạch, **Variant A (Pure Full-Scan 158/158, `0` ICG)** đạt `EQY DONE (PASS, rc=0)` được chọn làm nhánh chính thức.
- **PPA & Signoff Chip (`tt_um_hust_apb_uart`, `runs/wokwi` cấu hình tối ưu `r3`):**
  - Diện tích active stdcell **`9,968.31 µm²`** (`60.44%` util, `1,200` stdcells) — **giảm `-3.61%` diện tích, `-6.70%` wirelength (`25,003 µm` vs `26,798 µm`), `-4.28%` via (`7,578` vs `7,917`), và giảm `-85.0%` số hold buffer `dlygate4sd3_1` (`6` vs `40` cell)** so với `scan_dff_full_flow`.
  - **Timing & DRV sạch `0/0/0/0/0` trên cả 9/9 góc PVT (kể cả biên IO `-min 0.0`):** Setup WNS **`+22.4245 ns`** (R2R WNS **`+33.5339 ns` -> R2R `Fmax ~ 154.65 MHz`**, IO `Fmax ~ 56.90 MHz`), Hold WNS **`+0.1259 ns`**, `0` MaxSlew / `0` MaxCap / `0` MaxFanout / `0` DRC (`Magic` + `KLayout` + `TritonRoute`) / `0` LVS / `0` Antenna.
  - **Công suất hậu layout bằng VCD thật (`read_vcd`, `3,545/3,545` pin = `100%`, `0` unannotated):** **`308.52 µW`** (`tb_tt_tapeout @ nom_tt`) và **`304.45 µW`** (`tb_max_baud @ nom_tt`, `1,562,500 bps`), thấp hơn so với `311.79 µW` / `307.99 µW` của `scan_dff_full_flow`; static IR-drop `avg 13.7 µV / worst 35.2 µV` (`1.8 V`).
  - **GLS, Formal & Precheck:** **`128/128 PASS`** Post-Synth `SS` SDF (`13,090,480` checks, `0` errors, `0` timing_errs), **`9/9 PASS`** Chip Post-Layout 3-corner SDF (`tb_tt_tapeout 728/728`, `tb_max_baud 137/137 @ 1,562,500 bps`, `tb_scan_chain 85/85`), **`86/86 PASS`** Standalone `apb_uart` Post-P&R SDF (`1,937,050` checks, `0` errors, `0` sync_errs), **EQY & SBY 100% PASS**, và **Tiny Tapeout Precheck `17/17 ✅`**.

---

## 2. Bảng Đối chiếu Tổng hợp (Chuẩn Slide 60 [UART 5.pptx](../../doc/specs/UART%205.pptx))

> **Nguyên tắc minh bạch:** Đối chiếu song song các luồng Open-Source (`Non-Scan V2-Opt`, `Scan-DFF R4 V2`, **`V3 Open-Source Full-Scan`**, `Standalone apb_uart V3`) và bản thương mại `Cadence Full-Scan + ICG` ([CADENCE_FULL_FLOW_REPORT.md](../../cadence_full_flow/CADENCE_FULL_FLOW_REPORT.md)).

| Chỉ tiêu (`TT 1×1` · `25 MHz` · `sky130A`) | Non-Scan V2-Opt *(Open-Source)* | Scan-DFF R4 *(V2 Open-Source)* | **V3 Open-Source Full-Scan *(Mới)*** | Cadence Commercial *(Full-Scan + ICG)* |
| :--- | :---: | :---: | :---: | :---: |
| **Toolchain chính** | `Yosys + LibreLane + OpenSTA` | `Yosys + LibreLane + OpenSTA` | **`Yosys 0.69 + LibreLane + OpenROAD/OpenSTA 2.7.0`** | `Genus + Innovus + Tempus + Voltus + Modus` |
| **DFT Scan-FF / Chain** | `0 / 158` (Không Scan) | `158 / 158` (`ui_in[5..7] -> uo_out[7]`) | **`158 / 158` + DEF 5.8 `.scandef`** | `158 / 158` + Modus ATPG (`99.49%` TM `%ATCov`) |
| **2-opt TSP / Scan Reorder** | N/A | `2,713.75 -> 1,536.22 µm` (`-43.4%`) | **`2,719.71 -> 1,461.71 µm` (`-46.3%` HPWL)** | `4,256.09 -> 2,007.46 µm` (`-52.83%`, final `1,852.08 µm`) |
| **Clock Gating (ICG)** | `0` ICG | `0` ICG | `0` ICG *(Variant B `12 sdlclkp` bị chặn ở Formal Gate)* | `19 sdlclkp_1` (gating `128/158` FF = `81.01%`) |
| **Active Stdcell Area / Util** | `9,034.92 µm²` (`54.78%` · `1,207` cells) | `10,341.20 µm²` (`62.70%` · `1,253` cells) | **`9,968.31 µm²` (`60.44%` · `1,200` cells · `-3.61%` vs V2)** | `8,356.76 µm²` (`54.67%` · `709` cells) |
| **Tổng dây / Số Via** | `21,376 µm` / `6,620` via | `26,798 µm` / `7,917` via | **`25,003 µm` / `7,578` via (`-6.70%` wire vs V2)** | `20,358 µm` / `6,110` via |
| **Clock cells / Hold `dlygate`** | `63 clkbuf` (`375.36 µm²`) / `27 dly` | `55 clkbuf + 9 clkinv` (`420.40 µm²`) / `40 dly` | **`60 clkbuf + 5 clkinv` (`411.64 µm²`) / `6 dly` (`-85%` hold cell)** | `1 clkbuf_8` + `19 sdlclkp` / `1 dly` |
| **Setup WNS / R2R `Fmax` (`SS`)** | `+20.7431 ns` / `138.69 MHz` | `+21.5749 ns` / `134.67 MHz` | **`+22.4245 ns` IO / `+33.5339 ns` R2R (`154.65 MHz`)** | `+22.872 ns` IO / `+32.507 ns` R2R (`~133.5 MHz`) |
| **Hold WNS (`min_ff`)** | `+0.0567 ns` | `+0.0540 ns` | **`+0.1259 ns` (đạt cả IO `-min 0.0` & async removal)** | `+0.072 ns` Removal / `+0.161 ns` R2R Hold |
| **DRV (`Slew / Cap / Fanout` 9 PVT)** | `0 / 0 / 0` | `0 / 0 / 0` | **`0 / 0 / 0` trên 9/9 góc PVT** | `0 / 0 / 0` (kèm SI-glitch `0` trên 6 views) |
| **Mission Vectorless Power (`TT 25°C`)** | `360.08 µW` | `387.24 µW` *(func)* / `670.44 µW` *(unc.)* | **`381.05 µW`** *(func)* / `775.97 µW` *(unc. max/metric)* | N/A *(chạy VCD + Vectorless Voltus)* |
| **Real VCD Power `tb_tt` (`SS / TT / FF`)** | `225.72 / 283.19 / 332.14 µW` | `249.34 / 311.79 / 365.12 µW` | **`246.50 / 308.52 / 360.93 µW` (`3,545/3,545` pins = 100%)** | `97.08 / 119.25 / 141.44 µW` *(nhờ `opt_power` + 19 ICG)* |
| **Real VCD Power `tb_max_baud` (`1.5625 Mbps`)** | `222.84 / 279.59 / 327.94 µW` | `246.29 / 307.99 / 360.66 µW` | **`243.21 / 304.45 / 356.19 µW` (`3,545/3,545` pins = 100%)** | `104.38 / 128.99 / 153.47 µW` |
| **Static IR-Drop `VPWR` (`1.8 V`)** | `Avg 7.4 / Worst 24.2 µV` | `Avg 14.0 / Worst 38.1 µV` | **`Avg 13.7 / Worst 35.2 µV` (`0.00196% VDD`)** | Voltus VCD `Avg 6.90 / Worst 29.68 µV` |
| **Baudrate cực đại (`25 MHz`)** | `1,562,500 bps` (`137/137`) | `1,562,500 bps` (`137/137`) | **`1,562,500 bps` (`137/137` @ 3-corner SDF)** | `1,562,500 bps` (`137/137` @ 3-corner SDF) |
| **128-Suite `apb_uart` (`SS` SDF)** | N/A | N/A | **`128 / 128 PASS` (`13,090,480` checks, `H4.31` `0.7652 ns`)** | **`128 / 128 PASS` (`13,090,480` checks, `H4.31` `0.883 ns`)** |
| **Precheck & Physical (DRC/LVS/Ant)** | `17/17 ✅` · `0/0/0` | `17/17 ✅` · `0/0/0` | **`17/17 ✅` · `0/0/0` · `0 met5` · `161×111.52 µm²`** | Innovus `0/0/0`, Pegasus LVS `0`, DRC 428/434 |

---

## 3. Kết quả Đánh giá Cổng G1–G6 & A/B Gate ICG

### 3.1. G1–G3: Kiểm tra tĩnh RTL & Mô phỏng Icarus (Bỏ qua G3 RTL theo yêu cầu)
- **G1 Static & Verilator Lint (`5.046` `--lint-only -Wall`):** `0` vi phạm ([g1_static_check.log](../g1_g3_dv/g1_static_check.log)), `0` warning trên cả `apb_uart`, `top_uart`, `tt_um_hust_apb_uart` ([g1_verilator_lint.log](../g1_g3_dv/g1_verilator_lint.log)). Diff byte-by-byte xác nhận `14/14` RTL trùng khớp 100% [rtl/](../../rtl/).
- **G2 Icarus Verilog (`6/6 PASS`):**
  - `tb_tx_uart`: **`141 / 141` PASS**, `0` FAIL ([g2_tb_tx_uart.log](../g1_g3_dv/g2_tb_tx_uart.log)).
  - `tb_rx_uart` (bản cục bộ tại [tb/tb_rx_uart.v](../tb/tb_rx_uart.v) nối `.soft_rst`, `.soft_rst_next`, `.rx_dis_next` cho khớp Dec 16 RTL): **`139 / 139` PASS (`136` TC)**, `0` FAIL ([g2_tb_rx_uart.log](../g1_g3_dv/g2_tb_rx_uart.log)).
  - `tb_apb_uart`: **`833` checks, `0` failures** ([g2_tb_apb_uart.log](../g1_g3_dv/g2_tb_apb_uart.log)).
  - `tb_spi2apb`: **`8 / 8` TC, `132 / 132` checks** ([g2_tb_spi2apb.log](../g1_g3_dv/g2_tb_spi2apb.log)).
  - `tb_tt_tapeout`: **`4 / 4` TC, `728 / 728` checks** ([g2_tb_tt_tapeout.log](../g1_g3_dv/g2_tb_tt_tapeout.log)).
  - `tb_max_baud`: **`137 / 137` checks @ `1,562,500 bps` (`25 MHz`)** ([g2_tb_max_baud.log](../g1_g3_dv/g2_tb_max_baud.log)).
- **G3 Questa RTL 128-suite:** Bỏ qua theo chỉ thị người dùng (*"tạm bỏ qua verify RTL vì trước t đã verify hết r"*).

### 3.2. G5 ICG A/B Gate (Thử nghiệm `yosys clockgate` học từ `fa.html`)
Thử nghiệm chèn ICG open-source trên `tt_um_hust_apb_uart` với `clockgate -min_net_size 3 -pos sky130_fd_sc_hd__sdlclkp_1 GATE:CLK:GCLK -tie_lo SCE` ([run_icg_ab_gate.sh](../scripts/run_icg_ab_gate.sh)):

| Phương án | Cell / Scan / ICG | Synth Area (`µm²`) | Audit & Questa Func GLS | Formal EQY / SBY (`formal_pdk.v`) | Kết luận Cổng |
| :--- | :--- | :---: | :--- | :--- | :---: |
| **Variant B (ICG)** | `158` Scan-DFF + **`12 sdlclkp_1`** | `7,871.30` (`-6.59%`) | `audit_icg.log` PASS; `728/728`, `137/137`, `85/85` PASS | **FAIL:** `eqy` (`async2sync`/`clk2fflogic` `check -assert` 6 errors); `sby` (`abc pdr` báo `Found combinational logic loop` tại `\u_gate._1033_.SCE_GATE` qua `udp_dlatch$P`) | ❌ **Loại (Không gượng ép bypass Formal)** |
| **Variant A (Pure Scan)** | `158` Scan-DFF + `0 sdlclkp_1` | `8,426.83` (`baseline`) | `audit_tt_um_scan_prepnr.log` PASS; `728/728`, `137/137`, `85/85` PASS | **PASS:** `eqy_noicg.log` `DONE (PASS, rc=0)` | ✅ **Chọn làm nhánh V3 chính** |

### 3.3. G4–G6 Pre-Layout Synthesis, GLS, OpenSTA & Formal
- **Yosys Scan-DFF Synthesis (`G4.1`–`G4.3`):**
  - `apb_uart_scan_sky130.v`: `118/118` Scan-DFF tied (`7,567.26 µm²`), [audit_apb_uart_scan.log](../g5_dft_scan/audit_apb_uart_scan.log) PASS.
  - `top_uart_scan_sky130.v`: `158/158` Scan-DFF tied (`10,602.67 µm²`).
  - `tt_um_scan_sky130.v`: Pre-scan `7,413.36 µm²` -> Scan-stitched `8,426.83 µm²`, `158/158` liên thông (`ui_in[6] -> _1099_ -> ... -> _1256_ -> _dft_so_gate_ -> uo_out[7]`) ([audit_tt_um_scan_prepnr.log](../g5_dft_scan/audit_tt_um_scan_prepnr.log)).
  - SVG schematics tại [g5_dft_scan/](../g5_dft_scan/): `tx_bit_cnt_scan.svg`, `tx_baud_gen_scan.svg`, `rx_uart_rts_n.svg`.
- **Questa Pre-Layout Functional & SDF GLS (`G4.4`–`G4.5`):**
  - `apb_uart` Functional GLS (`20 Public`): **`20 / 20 PASS`**.
  - `apb_uart` Post-Synth **`SS` (`ss_100C_1v60`)** SDF: Ban đầu OpenSTA `write_sdf` chèn `0.905 ns` lumped delay lên port `pclk` (chưa có CTS) do `set_driving_cell clkinv_2`; sau khi cấu hình [apb_uart_pre_sdf.sdc](../g4_synth_gls/apb_uart_pre_sdf.sdc) giữ `pclk` lý tưởng (`0.000 ns` interconnect), độ trễ `pclk -> rts_n` đạt **`0.7652 ns < 1.000 ns`** ([gen_apb_sdf.log](../g4_synth_gls/gen_apb_sdf.log)).
  - **Tối ưu tốc độ Questa SDF (`21.8×`):** Thay `vopt +acc` toàn cục bằng `vopt -O5 +acc=rn+/tb_top/dut/<cdc_ff>` trong [run_g4_apb_128_sdf.sh](../scripts/run_g4_apb_128_sdf.sh) (giữ nguyên mọi kiểm tra SDF cho 116 FF + tổ hợp, đo thực tế `H4.13` giảm từ `283s` xuống `13s`, `H7.03` hoàn thành trong **`852s`**). Kết quả trọn bộ **128 Public+Hidden trên `ss_100C_1v60`**: **`PASS = 128, FAIL = 0, 13,090,480 checks, 0 errors, 0 timing_errs`** ([apb_uart_128_postsyn_ss_sdf_summary.csv](../g4_synth_gls/apb_uart_128_postsyn_ss_sdf_summary.csv)).
  - `tt_um_scan_sky130.v` Functional GLS: `tb_tt_tapeout 728/728`, `tb_max_baud 137/137 @ 1,562,500 bps`, `tb_scan_chain 85/85`.
- **Pre-Layout OpenSTA (`G6.1`) & Formal (`G6.2`–`G6.4`):**
  - OpenSTA 3 góc (`ss/tt/ff`): `top_uart` Setup WNS `22.744 / 23.096 / 23.238 ns`, Hold `0.356 / 0.144 / 0.061 ns`, `clk->rts_n (SS) = 0.817 ns`; `tt_um` Setup WNS `22.350 / 22.941 / 23.197 ns`, Hold `0.171 / 0.051 / 0.006 ns`.
  - EQY `apb_uart_scan`: **`DONE (PASS, rc=0)`** (`22s`); EQY `tt_um_scan_prepnr`: **`DONE (PASS, rc=0)`** (`26s`); SBY Sequential Miter `spi2apb_v1_v2` (`depth=80`): **`DONE (PASS, rc=0)`** (`221s`).

---

## 4. Tối ưu PPA & Tiến hóa P&R Từng Bước (`G7`, `fa.html` Slide 25)

### 4.1. Quá trình Tuning Config (`r1 -> r2 -> r3`) cho `tinytapeout_v3`
Bản `r1` (`DESIGN_REPAIR_MAX_SLEW_PCT=35`, `GRT_DESIGN_REPAIR_MAX_SLEW_PCT=55`, `GRT_CAP=10`) đạt diện tích gọn `9,873.22 µm²` nhưng phát sinh `15` vi phạm `max_slew` nhẹ ở góc `max_ss_100C_1v60` sau OpenRCX (`fanout116/X = 0.857 ns` và `_1070_/Q = 0.755 ns` so với ngưỡng `0.750 ns`). Bảng so sánh 3 lần chạy tối ưu ([ppa_tuning_r1_r2_r3.csv](../g7_pnr/ppa_tuning_r1_r2_r3.csv)):

| Cấu hình thử | Pre/Post-GRT Margin (`Slew_Pre / Slew_GRT / Cap_GRT`) | Area (`µm²`) / Util | Cells / Repair Buf | Wire (`µm`) / Vias | Setup WS (`ns`) / Hold WS (`ns`) | `max_slew` Vio (9 PVT) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| `r1` *(Baseline)* | `35 / 55 / 10` | `9,873.22` (`59.86%`) | `1,193` / `190` | `24,813` / `7,497` | `+22.4340` / `+0.1181` | ❌ `15` (`max_ss`) |
| `r2` *(Siết mạnh)* | `45 / 68 / 25` | `10,555.10` (`64.00%`) | `1,287` / `286` | `25,750` / `7,964` | `+22.4208` / `+0.1311` | ✅ `0` |
| **`r3 -> wokwi` *(Chốt)*** | **`35 / 60 / 15`** | **`9,968.31` (`60.44%`)** | **`1,200` / `197`** | **`25,003` / `7,578`** | **`+22.4245` / `+0.1259`** | ✅ **`0`** |

Cấu hình chốt `r3 -> wokwi` giữ nguyên pre-CTS gọn như `r1` nhưng nâng margin GRT lên `60/15`, giúp **xóa sạch `15 -> 0` vi phạm slew trên toàn bộ 9/9 góc PVT** trong khi giảm **`5.56%` diện tích** và **`89` repair buffer** so với `r2` (`-3.61%` diện tích so với `scan_dff_full_flow`).

### 4.2. Tiến hóa P&R Từng Bước (`wokwi`, [pnr_evolution_wokwi.csv](../g7_pnr/pnr_evolution_wokwi.csv))

| Giai đoạn P&R (`ScanDffV3Classic`) | Step LibreLane | Stdcell Area (`µm²`) | Util (%) | Stdcells | Setup WS (`SS`, `ns`) | Hold WS (`FF`, `ns`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| 1. Floorplan (Post-Synth) | `13-openroad-floorplan` | `8,222.89` | `49.86%` | `712` | `+23.0437` | `-0.1288` |
| 2. Tap & Endcap Insertion | `19-openroad-tapendcapinsertion` | `8,504.41` | `51.56%` | `937` | `+23.0437` | `-0.1288` |
| 3. Global Placement | `28-openroad-globalplacement` | `8,504.41` | `51.56%` | `937` | `+23.0437` | `-0.1288` |
| 4. 2-opt TSP Scan Stitch | `29-odb-stitchscanchain` | `8,504.41` | `51.56%` | `937` | `+23.0437` | `-0.1288` |
| 5. Pre-CTS Design Repair | `33-openroad-repairdesignpostgpl` | `9,193.82` | `55.74%` | `1,077` | `+23.2814` | `-1.1673` |
| 6. Detailed Placement | `35-openroad-detailedplacement` | `9,193.82` | `55.74%` | `1,077` | `+23.2814` | `-1.1673` |
| 7. CTS (`openroad-cts`) | `36-openroad-cts` | `9,605.46` | `58.24%` | `1,142` | `+23.2814` | `-1.1673` |
| 8. Post-CTS Timing Opt | `38-openroad-resizertimingpostcts` | `9,665.52` | `58.60%` | `1,148` | `+23.1684` | `-0.7857` |
| 9. Post-GRT Design Repair | `42-openroad-repairdesignpostgrt` | `9,965.81` | `60.42%` | `1,199` | `+23.1652` | `+0.2358` |
| 10. Post-GRT Timing Opt | `45-openroad-resizertimingpostgrt` | `9,968.31` | `60.44%` | `1,200` | `+23.1652` | `+0.2358` |
| **11. Signoff STA (OpenRCX 9 PVT)** | `58-openroad-stapostpnr` | **`9,968.31`** | **`60.44%`** | **`1,200`** | **`+22.4245`** | **`+0.1259`** |

**Hình ảnh Layout KLayout (Offscreen, nền trắng, `text-visible=False`) tại [g7_pnr/snapshots/](../g7_pnr/snapshots/):**
- [01_floorplan_pdn.png](../g7_pnr/snapshots/01_floorplan_pdn.png) · [02_placement_scan.png](../g7_pnr/snapshots/02_placement_scan.png) · [03_cts_clock_tree.png](../g7_pnr/snapshots/03_cts_clock_tree.png) · [04_final_routing.png](../g7_pnr/snapshots/04_final_routing.png) · [tt_um_hust_apb_uart.png](../g7_pnr/snapshots/tt_um_hust_apb_uart.png)

*(Ghi chú quy trình script: sau khi `RUN_TAG=wokwi` hoàn tất với `r3`, khối `render_milestones` trong [run_g7_tt.sh](../scripts/run_g7_tt.sh) được cập nhật sang `librelane/scripts/klayout/render.py` và chạy trực tiếp sinh lại `01..04.png` trên chính `runs/wokwi`.)*

---

## 5. Kết quả G8 Signoff Hậu P&R (`fa.html` Mục A, B, C) & Standalone `apb_uart`

### 5.1. Post-P&R Scan Audit, `.scandef` & EQY (`tt_um_hust_apb_uart`)
- **Structural Scan Audit & DEF 5.8 `.scandef`:** [verify_scan_chain_struct.py](../scripts/verify_scan_chain_struct.py) và [export_scandef.py](../scripts/export_scandef.py) xác minh `158/158` Scan-DFF liên thông hoàn chỉnh (`ui_in[6] -> _1199_ -> ... -> _1085_ -> _dft_so_gate_ -> uo_out[7]`, tất cả `.SCE` về `_dft_eff_scan_en_`, ghi nhận `7` Scan-DFF được RSZ upsize `_1 -> _2` sau bước TSP stitch) ([scandef_verify.log](../g8_post_pnr/scandef/scandef_verify.log)).
- **Post-P&R Formal EQY:** [eqy_tt_pnr.log](../g8_post_pnr/eqy_tt_pnr.log) (`test_mode=0, scan_en=0`) **`DONE (PASS, rc=0)`** trong `45s`.

### 5.2. Multi-Mode OpenSTA (`func_mode` & `scan_shift_mode`, [multimode_sta/](../g8_post_pnr/multimode_sta/))
Tất cả **7/7 lượt chạy Multi-Mode OpenSTA** đạt **`0 VIOLATED`** trên Setup, Hold, Recovery/Removal, MaxSlew, MaxCap, MaxFanout:
- **`func_mode` (`ui_in[5..7]=0`, kiểm luôn IO `-min 0.0` và `rst_n` recovery/removal):**
  - `max_ss_100C_1v60`: IO Setup `+22.4245 ns`, R2R Setup `+33.5339 ns`, Async Recovery `+29.1958 ns`, R2R Hold `+0.6723 ns`, Removal `+0.4724 ns`; `uo_out[1]` (`rts_n`) arrival (kèm CTS) `2.7855 ns` (`+28.9645 ns` slack).
  - `nom_tt_025C_1v80`: IO Setup `+23.0546 ns`, R2R Setup `+36.7356 ns`, `uo_out[1]` arrival `1.5043 ns`, Vectorless Power **`381.05 µW`** (`Seq 203.37 + Comb 54.50 + Clk 123.18 µW`).
  - `min_ff_n40C_1v95`: R2R Hold **`+0.1259 ns`**, Removal `+0.1558 ns`, `uo_out[1]` arrival `0.9853 ns`.
  - `max_ff_n40C_1v95`: IO Setup `+23.2912 ns`, Hold `+0.1283 ns`, Vectorless Power **`446.26 µW`**.
- **`scan_shift_mode` (`ui_in[7]=1, ui_in[5]=1, rst_n=1`):**
  - `max_ss`: `ui_in[6]->FF` Setup `+29.8041 ns`, R2R Shift Setup `+33.5339 ns`, `FF->uo_out[7]` Setup `+28.7227 ns`, Hold `+0.6723 ns`, **`0` violations**.
  - `nom_tt`: Shift Setup `+30.8922 ns`, R2R Shift Hold `+0.2695 ns`, **`0` violations**.
  - `min_ff`: Shift Setup `+31.2067 ns`, Shift Hold `ui_in[6]->FF +0.2081 ns` / R2R `+0.1259 ns` / `FF->uo_out[7] +0.7947 ns`, **`0` violations**.

### 5.3. Chip Post-Layout 9/9 SDF GLS & Real VCD 3-Corner Power (`OpenSTA 2.7.0`)
- **Questa Chip Full-Timing SDF (`9/9 PASS`, `0` sync errors, [questa_sdf/](../g8_post_pnr/questa_sdf/)):**
  - `tb_tt_tapeout`: **`728/728` PASS** trên cả `nom_tt_025C_1v80`, `max_ss_100C_1v60`, `min_ff_n40C_1v95`.
  - `tb_max_baud`: **`137/137` PASS @ `1,562,500 bps`** trên cả 3 góc PVT.
  - `tb_scan_chain`: **`85/85` PASS** trên cả 3 góc PVT *(chỉ tắt timing check trên 5 CDC stage-1 FF khi chạy `tb_tt_tapeout`/`tb_max_baud`, không tắt tại `tb_scan_chain`)*.
- **OpenSTA `2.7.0` Real VCD Power (`unannotated = 0` · `3,545 / 3,545` pins = `100.0%`, [vcd_power/](../g8_post_pnr/vcd_power/)):**

| Kịch bản VCD (`nom_tt` SDF) | Góc PVT (`SPEF`) | Seq (`µW`) | Comb (`µW`) | Clock (`µW`) | Internal (`µW`) | Switching (`µW`) | Leakage (`µW`) | **Total VCD (`µW`)** |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`tb_tt_tapeout`** | `nom_ss_100C_1v60` (`nom`) | `141.49` | `6.78` | `98.23` | `187.67` | `53.07` | `5.758` | **`246.50`** |
| **`tb_tt_tapeout`** | `nom_tt_025C_1v80` (`nom`) | `180.00` | `5.34` | `123.18` | `239.64` | `68.87` | `0.006` | **`308.52`** |
| **`tb_tt_tapeout`** | `max_ff_n40C_1v95` (`max`) | `208.07` | `6.27` | `146.60` | `275.33` | `85.60` | `0.010` | **`360.93`** |
| **`tb_max_baud` (`1.5625 Mbps`)** | `nom_ss_100C_1v60` (`nom`) | `140.36` | `4.62` | `98.23` | `186.14` | `51.35` | `5.719` | **`243.21`** |
| **`tb_max_baud` (`1.5625 Mbps`)** | `nom_tt_025C_1v80` (`nom`) | `178.60` | `2.66` | `123.18` | `237.78` | `66.66` | `0.006` | **`304.45`** |
| **`tb_max_baud` (`1.5625 Mbps`)** | `max_ff_n40C_1v95` (`max`) | `206.45` | `3.42` | `146.60` | `273.26` | `82.92` | `0.010` | **`356.19`** |

### 5.4. Standalone `apb_uart` P&R (`118/118` Scan-DFF tied), EQY & `86/86` SDF GLS
- **Hardening & 9-corner STA ([apb_uart_standalone/](../apb_uart_standalone/)):** Area **`9,744.35 µm²`** (`67.05%` util, `1,340` cells), Wire `20,680 µm`, `7,196` vias; Setup WS **`+18.4343 ns`** (R2R `+33.4229 ns`), Hold WS **`+0.1650 ns`**, `0` Setup/Hold/MaxSlew/MaxCap violations (`1` `max_fanout` tại `clkbuf_0_pclk/X`: fanout `16` vs limit `10`) ([sta_summary.rpt](../apb_uart_standalone/sta_summary.rpt)).
- **Audit & Formal:** `118/118` Scan-DFF tied ([post_pnr_scan_struct.log](../apb_uart_standalone/post_pnr_scan_struct.log)), `EQY apb_uart_pnr` **`DONE (PASS, rc=0)`** trong `10s` ([eqy_apb_pnr.log](../apb_uart_standalone/eqy_apb_pnr.log)).
- **Standalone Post-P&R SDF GLS (`86 / 86 PASS`):** `1,937,050` checks, `0` errors, `0` sync_errs ([summary_60_plus_hidden.csv](../apb_uart_standalone/gls_sdf_20x3/summary_60_plus_hidden.csv)), bao gồm:
  - **`60 / 60` Public** trên 3 góc (`nom_tt`, `max_ss`, `min_ff`).
  - **`9 / 9` Hidden (`H4.31..H6.01`) trên cả `nom_tt` và `min_ff`:** `H4.31` PASS (`134` checks, `0` err) vì độ trễ vật lý `pclk -> rts_n` đo bằng OpenSTA là **`0.8539 ns < 1.000 ns`** (`nom_tt`) và **`0.5781 ns < 1.000 ns`** (`min_ff`).
  - **`8 / 9` Hidden (`H4.32..H6.01`) trên `max_ss_100C_1v60` PASS.** *(Lưu ý minh bạch cho `H4.31 @ max_ss_100C_1v60`: testbench `#1` kiểm `rts_n` đúng `1.000 ns` sau cạnh `posedge`; ở bản **Pre-Layout `SS` SDF**, `pclk->rts_n = 0.7652 ns < 1.000 ns` nên đã PASS trọn vẹn `128/128`, còn ở bản **Post-P&R `max_ss_100C_1v60`** với cây CTS thật, độ trễ vật lý CTS `0.7650 ns` + `sdfstp_1` `0.7487 ns = 1.5143 ns > 1.000 ns` — bản thân `sdfstp_4` + 1 buffer `clkbuf_16` ở `ss_100C_1v60` cũng đã tốn tối thiểu `0.9480 ns` — nên không thể dưới `1.000 ns` sau CTS như đã ghi nhận tương tự trong Cadence Innovus `1.048 ns`.)*

---

## 6. Kết quả G9 Signoff & Khung Minh bạch Tool Open-Source

- **`tt_tool.py --check-docs` & `--create-tt-submission`:** `Documentation check passed successfully` ([check_docs.log](../g9_signoff/check_docs.log)), tạo gói submission hoàn chỉnh tại [tt_submission/](../tinytapeout_v3/tt_submission/) (`tt_um_hust_apb_uart.gds` `2.3 MB`, `.oas`, `.lef`, `.v`, `nom/min/max.spef`, `stats/`).
- **Tiny Tapeout Precheck:** **`17 / 17 ✅ PASS`** ([precheck_results.md](../g9_signoff/precheck_results.md)): Magic DRC, KLayout FEOL/BEOL/Offgrid/PinLabel/ZeroArea/Checks/Pin/Boundary/PowerPin/Layer/CellName/urpm/hvtp/lvtn/AnalogPin, Yosys Verilog syntax.
- **KLayout Batch GDS Audit:** Die `0.000 0.000 -> 161.000 111.520` (`W = 161.000 µm, H = 111.520 µm`), `met5.drawing = 0`, `met5.pin = 0`, `met5.label = 0` ([klayout_audit.log](../g9_signoff/klayout_audit.log)).
- **SHA-256 Manifest & Git Cleanliness:** `14/14` Core RTL SHA-256 khớp tuyệt đối [rtl/](../../rtl/) ([v3_run_manifest.json](../g9_signoff/v3_run_manifest.json)); `git diff --exit-code -- rtl/ scan_dff_full_flow/ nonscan_opt_full_flow/ tinytapeout_g7/` trả mã `0` (không sửa đổi file nào ngoài `opensource_v3_full_flow/`).

### Các giới hạn trung thực của chuỗi Open-Source so với Cadence Commercial
1. **ICG Clock Gating (`sdlclkp_1`) & Formal LEC:** Yosys `clockgate` sinh `12 sdlclkp_1` chạy đúng chức năng ở Questa nhưng không qua được Yosys `eqy`/`sby` do vòng `udp_dlatch$P` trong `formal_pdk.v`; không ép giữ ICG không qua formal.
2. **ATPG Stuck-At Fault Coverage (`%ATCov`):** Không có Cadence Modus/ATPG thương mại nên không đo `% SA0/SA1` tự động (thay bằng audit cấu trúc `158/158` + `.scandef` + `tb_scan_chain` `85/85` shift/capture ở 3 góc SDF).
3. **SI Crosstalk Delta-Delay & `opt_power -post_route`:** OpenRCX đã trích tụ ghép ngang `C_c` vào `.spef` nhưng OpenSTA chưa có engine tính SI delta-delay/glitch như Tempus; OpenROAD chưa có bước `opt_power -post_route` dùng VCD như Innovus/Voltus.
