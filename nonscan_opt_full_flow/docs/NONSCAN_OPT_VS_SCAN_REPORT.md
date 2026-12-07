# Báo cáo Đối chứng Apples-to-Apples: Non-Scan (`V2-R5` / `V2-Opt`) vs Full-Scan (`R4`)

## 1. Kết quả rà soát khác biệt cấu hình (`resolved.json`)
Cùng sử dụng **LibreLane `3.1.0.dev4`**, **`sky130A` (`open_pdks 792ef67`)**, và **cùng 14 module RTL lõi (`rtl/*.v`)**, giữa bản Non-Scan gốc (`tinytapeout_g7`, V2-R5) và bản Full-Scan (`tinytapeout_scan`, R4) tồn tại **4 khác biệt cấu hình P&R/CTS/Resizer**:

| Thông số cấu hình | Non-Scan Baseline (`V2-R5`) | Non-Scan Config-Matched (`V2-Opt R2`) | Full-Scan (`R4 Final`) |
| :--- | :--- | :--- | :--- |
| `CTS_CLK_BUFFERS` | `clkbuf_4`, `clkbuf_2` | **`clkbuf_4`, `clkbuf_2`, `clkbuf_1`** | `clkbuf_4`, `clkbuf_2`, `clkbuf_1` |
| `CTS_MAX_CAP` | `0.04` | **`0.055`** | `0.055` |
| `DESIGN_REPAIR_MAX_SLEW_PCT` | `45` | **`35`** | `35` |
| `GRT_DESIGN_REPAIR_MAX_SLEW_PCT` | `55` | **`60`** (sửa `-38.9ps` ở R1 `55`) | `55` |
| `GRT_RESIZER_HOLD_SLACK_MARGIN` | `0.05` | **`0.04`** | `0.04` |
| `SYNTH_ABC_DFF` | `false` (default) | `false` | `false` |

## 2. Bảng PPA 3 bên & Đo đồng nhất OpenSTA `2.7.0` (`nom_tt`, `nom.spef` + `final.sdc`)

| Hạng mục (`Tiny Tapeout 1×1`, `25 MHz`) | Non-Scan `V2-R5` | **Non-Scan `V2-Opt R2`** | Full-Scan `R4 Final` | Chênh lệch (`Scan R4` vs `V2-Opt R2`) |
| :--- | :---: | :---: | :---: | :--- |
| **Scan-DFF Coverage** | `0 / 158 (0%)` | `0 / 158 (0%)` | `158 / 158 (100%)` | Full Shift & Capture qua GPIO |
| **Stdcell Area (µm²) / Util** | `9,145.02 (55.45%)` | **`9,034.92 (54.78%)`** | `10,341.20 (62.70%)` | **`+1,306.28 µm² (+14.5%)`** |
| **Stdcells / Wire (µm) / Vias** | `1,228 / 21,429 / 6,729` | **`1,207 / 21,376 / 6,620`** | `1,253 / 26,798 / 7,917` | `+46 cell / +5,422 µm / +1,297 via` |
| **CTS Clock Cells / Area** | `63 clkbuf_4` (`472.95 µm²`) | **`37 buf4 + 26 buf1`** (`375.36 µm²`) | `55 buf + 9 inv` (`420.40 µm²`) | `V2-R5` bị ép `26 clkbuf_4` dummy |
| **Clock Power (`nom_tt`)** | `130.00 µW` | **`111.97 µW`** | `126.48 µW` | **`+14.51 µW (+13.0%)`** đúng vật lý |
| **Mission Power (`OpenSTA nom_tt`)** | `378.87 µW` | **`360.08 µW`** | `387.24 µW` (`670.44` unconstr) | **`+27.16 µW (+7.54%)`** |
| **Worst Power (`max_ff 1.95V`)** | `444.16 µW` | **`421.91 µW`** | `788.53 µW` (unconstr) | — |
| **IO Setup `max_ss` (`rst_n → uo_out[1]`)** | `+20.4547 ns` | `+20.7431 ns` | `+21.5749 ns` | IO combinational reset fanout (`4` vs `6` buf) |
| **R2R Setup `max_ss` / Fmax** | `+32.3784 ns` (`131.20 MHz`) | **`+32.7896 ns` (`138.69 MHz`)** | `+32.5742 ns` (`134.67 MHz`) | **`-4.02 MHz`** (đúng vật lý) |
| **Hold `min_ff` / 9-PVT Slew, Cap, FO** | `+0.0577 ns` / `0/0/0` | **`+0.0567 ns` / `0/0/0`** | `+0.0540 ns` / `0/0/0` | Đạt sạch 9/9 PVT corners |
| **DRC / LVS / Antenna / Precheck** | `0 / 0 / 0 / 17/17` | **`0 / 0 / 0 / 17/17`** | `0 / 0 / 0 / 17/17` | Clean cả 3 bản |
| **EQY & Questa SDF 3 góc** | `PASS · 3×728 + 3×137` | **`PASS (26s) · 3×728 + 3×137`** | `PASS · 3×(728+137+85)` | `0` Sync timing err · `1.5625 Mbps` |
