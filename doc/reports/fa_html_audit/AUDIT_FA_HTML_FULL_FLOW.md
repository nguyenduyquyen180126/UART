# Báo cáo Kiểm tra Toàn diện Full-Flow ASIC (`fa.html`) & Nghiệm thu Bổ sung Read-Only

> **Đối tượng kiểm tra:**
> 1. **Non-Scan V2-Opt (`V2-Opt R2`)**: [nonscan_opt_full_flow/](../../../nonscan_opt_full_flow) (+ Pre-PnR tại [build/g4_g6_v2/](../../../build/g4_g6_v2))
> 2. **Scan-DFF R4 (`V2-Scan R4 Final`)**: [scan_dff_full_flow/](../../../scan_dff_full_flow)
>
> **Tài liệu đối chiếu:**
> - Hướng dẫn Cadence RTL-to-GDSII (55 slide / S02B–S25): [doc/guides/fa.html](../../guides/fa.html)
> - Slide báo cáo đồ án (Slides 38–47): [doc/specs/UART.pptx](../../specs/UART.pptx)
>
> **Cam kết bất biến:** 100% kiểm tra và chạy bổ sung theo chế độ **read-only trên netlist/SPEF/SDF/CSV đã chốt** (`0` sửa đổi RTL, config, layout hay slide — đã xác minh bằng `SHA-256 9/9 MATCH`).

---

## 1. Kết luận Tổng quan (Executive Verdict)

1. **Trước khi chạy bổ sung:** Cả 2 luồng **Non-Scan V2-Opt** và **Scan-DFF R4** đã hoàn thành **đầy đủ toàn bộ các công đoạn cốt lõi từ RTL đến GDSII + Signoff + TT Precheck (17/17 PASS)** bằng chuỗi công cụ open-source tương đương (`Verilator + Yosys + LibreLane/OpenROAD + OpenSTA + OpenRCX + Questa + EQY/SBY + Magic + KLayout + Netgen`), đồng thời các số liệu chính trên Slides 38–47 của [UART.pptx](../../specs/UART.pptx) **khớp 100%** với file log/metrics thực tế.
2. **Những hạng mục còn thiếu so với [fa.html](../../guides/fa.html)** đã được phân tách rõ và xử lý dứt điểm các phần *read-only* được phê duyệt:
   - ✅ **Đã bổ sung hoàn tất (Mục A — S11 + S22):** Xuất 4 file VCD từ mô phỏng **Questa Post-Layout SDF** (`tb_tt_tapeout` 728 checks & `tb_max_baud` 137 checks @ 1.5625 Mbps, `0` lỗi đồng bộ) và chạy **OpenSTA 2.7.0 `read_vcd`** đạt **100% pin annotation** (`3,290/3,290` pins trên Non-Scan; `3,712/3,712` pins trên Scan-R4, `0` unannotated) trên đủ **3 góc PVT (`nom_ss`, `nom_tt`, `max_ff`)**.
   - ✅ **Đã bổ sung hoàn tất (Mục B — S06 + S12B):** Chạy **Post-PnR Multi-Mode OpenSTA** tách riêng `func_mode` (`ui_in[5..7]=0`, 5 corners), `scan_shift_mode` (`ui_in[7]=1, ui_in[5]=1`, 3 corners, `0` vi phạm), kiểm tra biên IO Hold (`input_delay -min 0.0` / `output_delay -min 0.0` tại `min_ff`), và xuất log đối chứng xác nhận **Mission-Mode vectorless power của Scan-R4 = `387.24 µW`** (`387.2373 µW`).
   - ✅ **Đã bổ sung hoàn tất (Mục C — S10 / S17):** Xuất file chuẩn DEF **`SCANCHAINS`** ([tt_um_hust_apb_uart.scandef](scandef/tt_um_hust_apb_uart.scandef)) từ thứ tự 2-opt TSP trong [scan_chain_order.csv](../../../scan_dff_full_flow/tinytapeout_scan/runs/wokwi/29-odb-stitchscanchain/scan_chain_order.csv) và xác minh liên thông `158/158` Scan-DFF trên netlist hậu P&R.
   - ℹ️ **Còn lại (thuộc Giới hạn Tool Open-Source / Tùy chọn không đổi layout):** Clock Gating ICG (S09D — không bật để giữ nguyên PPA/slide), ATPG Stuck-At Fault Coverage % (S10B — không có Modus/ATPG tool cài sẵn, người dùng chọn không chạy tự viết), Crosstalk SI delta-delay/glitch (S19B — OpenRCX đã trích tụ ghép ngang `C_c` vào `.spef`, OpenSTA chưa có engine SI delta-delay), Post-route VCD `opt_power` (S20B — OpenROAD không hỗ trợ), Hierarchical ghép nhiều Hard Macro con (S24 — khối phẳng ~1.2k cell nhưng đã xuất sẵn `.lef` + 9 góc ETM `.lib`).

---

## 2. Bảng Kiểm Đối chiếu Đầy đủ Từng Bước (`fa.html` S02B → S25)

Quy ước:
- ✅ **ĐỦ (Flow gốc)**: Đã có đầy đủ trong `nonscan_opt_full_flow/` hoặc `scan_dff_full_flow/`.
- ✅ **ĐỦ (Bổ sung Read-Only)**: Vừa được chạy kiểm chứng read-only và lưu bằng chứng trong [doc/reports/fa_html_audit/](.).
- ℹ️ **GIỚI HẠN TOOL / N/A**: Giới hạn công cụ open-source hoặc không áp dụng cho Tiny Tapeout 1×1 phẳng (giữ nguyên 0 đụng chạm).
- ⚠️ **CHƯA CHẠY (Không thuộc gói duyệt)**: Nêu rõ để ghi nhận trung thực.

| Slide `fa.html` | Công đoạn / Lệnh Cadence | Tương đương Open-Source thực chạy | Non-Scan V2-Opt | Scan-DFF R4 | Bằng chứng thực tế & Ghi chú |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **S02B–02C** | Bộ 6 file PDK (`.lib` SS/TT/FF, `.tlef`, `.lef`, QRC, `*.v`, `*.gds`) | `sky130A` (`open_pdks 792ef67`, `sky130_fd_sc_hd`) | ✅ **ĐỦ** | ✅ **ĐỦ** | Đủ 3 góc PVT `.lib` (9 góc RC×PVT), tech/cell `.lef`, OpenRCX rules, Verilog sim models, `.gds`. |
| **S03** | `read_libs`, đơn vị & cấm cell lỗi (`.avoid`) | LibreLane `resolved.json` + chặn `bp/bb` | ✅ **ĐỦ** | ✅ **ĐỦ** | Scan-R4 chặn rõ họ `sdfrbp*/sdfsbp*/sdfxbp*/sedfxbp*/sdfbb*` trong [scan_netlist_insert.py](../../../scan_dff_full_flow/scripts/scan_netlist_insert.py). |
| **S04** | `read_hdl`, `elaborate`, `check_design -unresolved` (0 latch) | Verilator lint (`01–04`) + Yosys synth checks (`07–08`) | ✅ **ĐỦ** | ✅ **ĐỦ** | `0` lint error, `0` latch, `0` unmapped, `synthesis__check_error__count = 0`; RTL lint trực tiếp tại [g1_verilator_lint.log](../../../scan_dff_full_flow/g1_g3_dv/g1_verilator_lint.log) = `0` warnings. *(494 warning trong LibreLane `metrics.json` là `%Warning-TIMESCALEMOD` của file blackbox `.bb.v` PDK).* |
| **S05–06** | SDC (`create_clock`, `transition`, `uncertainty`, `input/output_delay -max/-min`, `load`, `driving_cell`) | `10-openroad-checksdcfiles` + [final/sdc](../../../nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc) + kiểm tra biên `min 0.0` | ✅ **ĐỦ** *(Bổ sung `-min 0.0`)* | ✅ **ĐỦ** *(Bổ sung `-min 0.0`)* | `T=40ns`, `trans=0.15`, `unc=0.25`, `io_delay=8.0`, `load=0.0334pF`, `driving_cell`, OCV `0.95/1.05`, `max_tran=0.75/cap=0.2/fo=10`. Bổ sung kiểm tra biên `input_delay -min 0.0` tại Mục 5.2. |
| **S07–09C** | `syn_generic → syn_map → syn_opt`, `qor/timing/gates` | `06-yosys-synthesis` / `06-yosys-scansynthesis` (`AREA 0`) + `12-openroad-staprepnr` | ✅ **ĐỦ** | ✅ **ĐỦ** | Non-Scan: `748` cells, `7,342.04 µm²`, `158` FF (`58 dfrtp, 13 dfstp, 51 dfxtp, 36 edfxtp`). Scan-R4: `747` cells, `8,383.04 µm²`, `158/158` Scan-DFF (`58 sdfrtp, 13 sdfstp, 51 sdfxtp, 36 sedfxtp`). |
| **S09D** | Low-Power Clock Gating (`ICGX1`) | Không chèn ICG (`icg = 0` cell) | ℹ️ **N/A (Tùy chọn)** | ℹ️ **N/A (Tùy chọn)** | Giữ nguyên không bật để không thay đổi netlist/layout/PPA trên slide. |
| **S10** | Xuất `.v/.sdc/.sdf`, `remove_assigns`, DFT Scan & `.scandef` | `09-checker-netlistassignstatements` + `final/{nl,sdc,sdf}` + [tt_um_hust_apb_uart.scandef](scandef/tt_um_hust_apb_uart.scandef) | ✅ **ĐỦ** | ✅ **ĐỦ** *(Bổ sung `.scandef`)* | `0` assign; đủ `.nl.v/.pnl.v/.sdc` và 9 góc `.sdf`. Scan-R4 có thêm `.scandef` chuẩn DEF `SCANCHAINS` khớp 158/158 Scan-DFF. |
| **S10B** | Cadence Modus — **ATPG & Stuck-At Fault Coverage (%)** | Chưa chạy ATPG tool (đã có `tb_scan_chain.v` `85/85` shift+capture) | ℹ️ **N/A** *(Non-Scan)* | ⚠️ **CHƯA ĐO % SA0/SA1** | Máy không cài Modus/ATPG (`fault`/`atalanta`); đã chứng minh thông mạch & shift/capture 158/158 FF ở 3 góc SDF tại [tb_scan_chain_nom_tt_025C_1v80.log](../../../scan_dff_full_flow/g8_post_pnr/questa_sdf/tb_scan_chain_nom_tt_025C_1v80.log). |
| **S10C** | Cadence Conformal — **Formal LEC** (RTL vs Synth / Layout / Scan @ `SE=0`) | Yosys **EQY** + **SymbiYosys (SBY)** | ✅ **ĐỦ** | ✅ **ĐỦ** | Non-Scan: Pre-PnR EQY `apb_uart` + SBY ([build/g4_g6_v2/](../../../build/g4_g6_v2)), Post-PnR EQY PASS ([eqy_tt_pnr.log](../../../nonscan_opt_full_flow/g8_post_pnr/eqy_tt_pnr.log)). Scan-R4: Pre-PnR EQY + SBY + Post-PnR EQY (`test_mode=0`) PASS ([eqy_tt_pnr.log](../../../scan_dff_full_flow/g8_post_pnr/eqy_tt_pnr.log)) + standalone `apb_uart` PASS ([eqy_apb_pnr.log](../../../scan_dff_full_flow/apb_uart_standalone/eqy_apb_pnr.log)). |
| **S10D–11B** | **Mô phỏng 3 tầng** (RTL → Post-Synth GLS → Post-Layout SDF GLS) | Icarus + Questa RTL (128/128), Functional GLS, Post-Layout 3-corner SDF GLS | ✅ **ĐỦ** | ✅ **ĐỦ** | Non-Scan: `3×728 + 3×137`, `0` sync err ([questa_sdf/](../../../nonscan_opt_full_flow/g8_post_pnr/questa_sdf)). Scan-R4: `3×728 + 3×137 + 3×85` (`0` `tcheck_set OFF` ở `tb_scan_chain`), `0` sync err ([questa_sdf/](../../../scan_dff_full_flow/g8_post_pnr/questa_sdf)). |
| **S11 + S22** | **Dump VCD hậu layout & đo Power 3 góc SS/TT/FF bằng VCD thật** | Questa Post-Layout SDF VCD (`vcd add -r`) + OpenSTA `2.7.0` `read_vcd` | ✅ **ĐỦ** *(Bổ sung Mục A)* | ✅ **ĐỦ** *(Bổ sung Mục A)* | **100% pin annotation** (`3,290/3,290` & `3,712/3,712`, `0` unannotated) trên 2 kịch bản × 3 góc PVT ([vcd_power/](vcd_power/)). |
| **S12–12B** | Init & **MMMC** (Multi-Mode Multi-Corner: SS/TT/FF + RC) | `STA_CORNERS` 9 góc + Multi-Mode OpenSTA (`func_mode` & `scan_shift_mode`) | ✅ **ĐỦ** | ✅ **ĐỦ** *(Bổ sung Mục B)* | Đủ 9/9 corners + tách rõ `func_mode` (`ui_in[5..7]=0`) và `scan_shift_mode` (`ui_in[7]=1, ui_in[5]=1`) sạch `0` vi phạm ([multimode_sta/](multimode_sta/)). |
| **S13–14** | `create_floorplan` (Die/Core/Util) & `edit_pin` / `read_io_file` | `13-openroad-floorplan` + `25/26/27` IO Placement & TT template | ✅ **ĐỦ** | ✅ **ĐỦ** | Die `161.00 × 111.52 µm²` (`17,954.7 µm²`), Core `16,493.3 µm²`, target density `60%`, chân IO khớp chuẩn TT 1×1. |
| **S15–16B** | PDN (`connect_global_net`, Stripes/Followpins, Power Grid & IR-Drop) | `16-setpowerconnections`, `21-generatepdn`, `30/31-powergrid`, `58/59-irdropreport` | ✅ **ĐỦ** | ✅ **ĐỦ** | `met4` stripes + `met1` followpins + via stack (`0` PG vio); IR-drop `24.2 / 23.5 µV` (Non-Scan) và `38.1 / 40.8 µV` (Scan-R4). *(TT 1×1 macro chuẩn không cần Core Ring riêng).* |
| **S17–17B** | `place_opt_design` (Global Place, **Scan Reorder**, Legalization, Pre-CTS Opt) | `24/28-globalplacement`, `29-odb-stitchscanchain`, `31/32-stamidpnr`, `32/33-repairdesignpostgpl`, `34/35-detailedplacement` | ✅ **ĐỦ** | ✅ **ĐỦ** | Scan-R4 có `29-odb-stitchscanchain` 2-opt TSP giảm `43.4%` HPWL (`2,713.75 → 1,536.22 µm`, [odb-stitchscanchain.log](../../../scan_dff_full_flow/tinytapeout_scan/runs/wokwi/29-odb-stitchscanchain/odb-stitchscanchain.log)). |
| **S18–18B** | `ccopt_design` (CTS + Post-CTS Opt) | `35/36-openroad-cts` (`clkbuf_4/2/1`, `max_cap 0.055`), `37/38-resizertimingpostcts` | ✅ **ĐỦ** | ✅ **ĐỦ** | Non-Scan: `63` clkbuf (`375.36 µm²`, clk `111.97 µW`). Scan-R4: `55` clkbuf + `9` clkinv (`420.40 µm²`, clk `126.48 µW`). |
| **S19–19D** | NanoRoute (`route_design`, Timing, Antenna Repair, Congestion) | `39..49` Global/Detail Route, `diodesonports`, `repairantennas`, `checker-trdrc` | ✅ **ĐỦ** | ✅ **ĐỦ** | Non-Scan: `21,376 µm` / `6,620` vias / `1` diode / `0` DRC / `0` antenna. Scan-R4: `26,798 µm` / `7,917` vias / `2` diodes / `0` DRC / `0` antenna. |
| **S19B** | **SI / Crosstalk Delta-Delay** (`route_design_with_si_driven`) | OpenRCX đã trích `3,330` tụ ghép `C_c` vào `.spef`; OpenSTA chưa có engine SI delta-delay | ℹ️ **GIỚI HẠN TOOL** | ℹ️ **GIỚI HẠN TOOL** | Đã kiểm chứng sự có mặt của `*CAP` coupling lines trong [tt_um_hust_apb_uart.nom.spef](../../../nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/final/spef/nom/tt_um_hust_apb_uart.nom.spef). |
| **S20–20C** | Post-Route Opt (Setup, Hold, DRV, **OCV**, **CRPR**, **Recovery/Removal**) | `41..45` Post-GRT repair/resizer + `57/58-stapostpnr` | ✅ **ĐỦ** | ✅ **ĐỦ** | Đã bật **OCV ±5%** (`0.95/1.05`), **CRPR**, kiểm đủ **71/71 đường Recovery/Removal** ở `min_ff` (`+7.27 ns` / `+7.34 ns` MET), `0` Setup/Hold/Slew/Cap vio trên 9/9 góc (`27` vs `40` `dlygate4sd3_1`). |
| **S20B** | Post-Route VCD Power Opt (`opt_power -post_route`) | OpenROAD không hỗ trợ | ℹ️ **GIỚI HẠN TOOL** | ℹ️ **GIỚI HẠN TOOL** | Giới hạn công cụ open-source. |
| **S21 & S22B** | Tap/Endcap, Fillers, Connectivity, Signoff STA / DRC / LVS | `19-tapendcap`, `54/55-fillinsertion`, `50/51-disconnectedpins`, Magic/KLayout DRC, Netgen LVS, TT Precheck | ✅ **ĐỦ** | ✅ **ĐỦ** | `225` tap cells; `1,149` / `1,004` fillers; `0` critical disconnected pins; Magic DRC `0`, KLayout DRC `0`, Netgen LVS `0`, TT Precheck **17/17 ✅** ([nonscan precheck](../../../nonscan_opt_full_flow/g9_signoff/precheck_results.md), [scan precheck](../../../scan_dff_full_flow/g9_signoff/precheck_results.md)). |
| **S22 (RC)** | `extract_rc` → `.spef` | `56/57-openroad-rcx` | ✅ **ĐỦ** | ✅ **ĐỦ** | Đủ `.min.spef`, `.nom.spef`, `.max.spef` có điện trở dây + tụ đáy + tụ ghép ngang `C_c`. |
| **S23** | `write_stream -merge` (GDSII merged + handoff files) | `59/60-magic-streamout`, `60/61-klayout-streamout`, `tt_submission/`, `klayout_audit.py` | ✅ **ĐỦ** | ✅ **ĐỦ** | Đủ `.gds/.oas/.nl.v/.pnl.v/.def/.sdc/.spef/.sdf`; KLayout audit xác nhận Die `161.000×111.520 µm²`, `0` hình `met5` ([klayout_audit.log](../../../nonscan_opt_full_flow/g9_signoff/klayout_audit.log)). |
| **S24–24B** | `write_lef_abstract` & `write_timing_model` (ETM `.lib`) / Hierarchical Multi-Macro | `62/63-magic-writelef` + `final/lib/*/*.lib` (9 góc) | ✅ **ĐỦ (Macro)** / ℹ️ **N/A (Multi)** | ✅ **ĐỦ (Macro)** / ℹ️ **N/A (Multi)** | Đã xuất sẵn `.lef` abstract và **9 góc ETM `.lib`** để lắp ghép mức chip Tiny Tapeout; khối phẳng ~1.2k cell không cần tách macro con. |
| **S25** | Nhật ký tiến hóa Area/Timing qua từng pha P&R | Dữ liệu trong `runs/wokwi/[0-9][0-9]-*/state_out.json` | ✅ **ĐỦ** | ✅ **ĐỦ** | Tổng hợp đầy đủ ở Mục 4. |

---

## 3. Đối chiếu Chéo Số liệu [UART.pptx](../../specs/UART.pptx) (Slides 38–47) vs Log Thực tế

### 3.1. Các chỉ số khớp 100%
- **Non-Scan V2-Opt (Slides 39–43, 46–47):**
  - Synth: `7,342.04 µm²`, `748` cells, `158` FF (`58 dfrtp_1`, `13 dfstp_1`, `51 dfxtp_1`, `36 edfxtp_1`), `0` latch ([stat.json](../../../nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/06-yosys-synthesis/reports/stat.json)).
  - P&R: `9,034.92 µm²` (`54.78%`), `1,207` cells, `170` repair buffers (`900.864 µm²`), `21,376 µm` wire, `6,620` vias, `375.36 µm²` CTS (`63` `clkbuf`: `37 clkbuf_4` + `26 clkbuf_1` trong cây CTS; `58 clkbuf_1` + `37 clkbuf_4` toàn netlist), `111.97 µW` clock power, `360.08 µW` total power (`nom_tt`), `421.91 µW` (`max_ff`), IR-drop `24.2 µV` / `23.5 µV` ([metrics.json](../../../nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/final/metrics.json), [power.rpt](../../../nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/57-openroad-stapostpnr/nom_tt_025C_1v80/power.rpt)).
  - Timing 9 PVT: `max_ss` Setup IO `+20.7431 ns` / R2R `+32.7896 ns` (`138.69 MHz`), `min_ff` Hold `+0.0567 ns`, `0/0` Max Slew/Cap ([summary.rpt](../../../nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/57-openroad-stapostpnr/summary.rpt)).
  - Signoff: `0` DRC/LVS/Antenna, Precheck `17/17`, EQY PASS, Questa SDF `3×728 + 3×137`, `0` sync err.
- **Scan-DFF R4 Final (Slides 44–47):**
  - LibreLane Synth: `8,383.04 µm²`, `747` cells, `158/158` Scan-DFF (`58 sdfrtp_1`, `13 sdfstp_1`, `51 sdfxtp_1`, `36 sedfxtp_1`) ([stat.json](../../../scan_dff_full_flow/tinytapeout_scan/runs/wokwi/06-yosys-scansynthesis/reports/stat.json)).
  - 2-opt TSP: `2,713.75 µm → 1,536.22 µm` (`-43.4%`) ([odb-stitchscanchain.log](../../../scan_dff_full_flow/tinytapeout_scan/runs/wokwi/29-odb-stitchscanchain/odb-stitchscanchain.log)).
  - P&R: `10,341.20 µm²` (`62.70%`), `1,253` cells, `215` repair buffers (`1,196.15 µm²`), `40` `dlygate4sd3_1`, `26,798 µm` wire, `7,917` vias, `420.40 µm²` CTS (`55` buf + `9` inv), `126.48 µW` clock power, `670.44 µW` unconstrained `nom_tt`, `788.53 µW` (`max_ff`), IR-drop `38.1 / 40.8 µV` ([metrics.json](../../../scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/metrics.json), [summary.rpt](../../../scan_dff_full_flow/tinytapeout_scan/runs/wokwi/58-openroad-stapostpnr/summary.rpt)).
  - Timing 9 PVT: `max_ss` Setup IO `+21.5749 ns` / R2R `+32.5742 ns` (`134.67 MHz`), `min_ff` Hold `+0.0540 ns`, `0/0` Max Slew/Cap.
  - Signoff: `0` DRC/LVS/Antenna, Precheck `17/17`, EQY PASS, Questa SDF `3×(728+137+85)`, `0` sync err.

### 3.2. Năm (05) điểm chênh lệch / lưu ý nhỏ đã xác minh nguyên nhân
1. **Đã chốt dứt điểm chênh lệch Mission-Mode Power Scan-R4 (`387.24 µW` vs `393 µW`):**
   - Trong [scan_r4_func_nom_tt.log](multimode_sta/scan_r4_func_nom_tt.log) và [scan_r4_power_diag_nom_tt.log](multimode_sta/scan_r4_power_diag_nom_tt.log) chạy trực tiếp trên OpenSTA `2.7.0` (`final/nl` + `final/spef/nom` + `final/sdc` + `set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]`), công suất vectorless đo được là **`387.2373 µW`** (`Sequential 203.63 µW + Combinational 57.13 µW + Clock 126.48 µW`) — **khớp chính xác tuyệt đối với `387.24 µW` trên Slide 46–47 của [UART.pptx](../../specs/UART.pptx) và [NONSCAN_OPT_VS_SCAN_REPORT.md](../../../nonscan_opt_full_flow/docs/NONSCAN_OPT_VS_SCAN_REPORT.md#L24)**. *(Nếu chỉ khóa `ui_in[5,7]=0` để `ui_in[6]` tự do cũng ra `387.2913 µW`; còn con số `393 µW` / `384 µW` trong [PPA_SCAN_DFF_FULL_FLOW_REPORT.md](../../../scan_dff_full_flow/docs/PPA_SCAN_DFF_FULL_FLOW_REPORT.md#L31) xuất phát từ một lần đo khác trước đó không giữ cùng `final/sdc` nên không phải số đối chứng chính thức trên slide).*
2. **Slide 32–36 của [UART.pptx](../../specs/UART.pptx)** là số liệu pre-layout đời cũ của `top_uart` (`262 DFF`, `2,494 cells`, `Yosys 0.70`, `17,395.44 µm²`), trong khi Slide 38–47 phản ánh thiết kế V2 cuối cùng (`158 FF`, `tt_um` `7,342.04 µm²`).
3. **Diện tích Synth Scan-DFF:** `8,383.04 µm²` trên Slide 44 là kết quả `06-yosys-scansynthesis` bên trong LibreLane, còn `8,443.10 µm²` trong [PPA_SCAN_DFF_FULL_FLOW_REPORT.md](../../../scan_dff_full_flow/docs/PPA_SCAN_DFF_FULL_FLOW_REPORT.md#L52) là log chạy Yosys standalone ở bước G4 (`yosys_tt_um_scan.log`).
4. **`design__lint_warning__count: 494`** trong `metrics.json` của LibreLane 100% là `%Warning-TIMESCALEMOD` phát sinh từ file blackbox `.bb.v` của PDK `sky130`, không phải lỗi RTL (`g1_verilator_lint.log` = `0` warnings).
5. **Pre-PnR Non-Scan** được lưu chung tại [build/g4_g6_v2/](../../../build/g4_g6_v2) (do dùng chung 100% RTL V2 gốc đã đối chiếu `diff -u` trong [run_g7_nonscan_opt.sh](../../../nonscan_opt_full_flow/scripts/run_g7_nonscan_opt.sh)).

---

## 4. Nhật ký Tiến hóa Từng Pha P&R (Tương đương Slide 25 `fa.html`)

| Giai đoạn P&R (LibreLane) | Non-Scan V2-Opt: Area (µm²) / Util / Cells | Non-Scan: Setup / Hold WS (ns) | Scan-DFF R4: Area (µm²) / Util / Cells | Scan-R4: Setup / Hold WS (ns) |
| :--- | :---: | :---: | :---: | :---: |
| **1. Floorplan (Post-Synth)** | `7,342.04` / `44.52%` / `748` | `+21.602` / `-0.023` | `8,383.04` / `50.83%` / `747` | `+21.600` / `+0.003` |
| **2. Tap & Endcap Insertion** | `7,623.56` / `46.22%` / `973` | `+21.602` / `-0.023` | `8,664.56` / `52.53%` / `972` | `+21.600` / `+0.003` |
| **3. Global Place (+ 2-opt TSP)** | `7,623.56` / `46.22%` / `973` | `+21.602` / `-0.023` | `8,664.56` / `52.53%` / `972` | `+21.600` / `+0.003` |
| **4. Pre-CTS Repair (`postgpl`)** | `8,127.80` / `49.28%` / `1,069` | `+22.376` / `+0.036` | `9,340.21` / `56.63%` / `1,110` | `+22.394` / `+0.131` |
| **5. CTS (`openroad-cts`)** | `8,503.16` / `51.56%` / `1,132` | `+22.376` / `+0.036` | `9,760.61` / `59.18%` / `1,174` | `+22.394` / `+0.131` |
| **6. Post-CTS Timing Repair** | `8,773.41` / `53.19%` / `1,159` | `+22.399` / `+0.074` | `10,141.00` / `61.49%` / `1,212` | `+22.759` / `+0.117` |
| **7. Post-GRT Design & Timing Opt** | `9,034.92` / `54.78%` / `1,207` | `+22.386` / `+0.212` | `10,341.20` / `62.70%` / `1,253` | `+22.750` / `+0.226` |
| **8. Final Signoff STA (RCX 9 PVT)** | **`9,034.92` / `54.78%` / `1,207`** | **`+20.743` / `+0.0567`** | **`10,341.20` / `62.70%` / `1,253`** | **`+21.575` / `+0.0540`** |

---

## 5. Kết quả Bổ sung Read-Only Đã Thực thi (Mục A + B + C)

### 5.1. Mục A (`fa.html` S11 + S22): Công suất Hậu Layout bằng VCD Thật trên 3 Góc PVT

Chạy mô phỏng Questa Post-Layout SDF (`nom_tt_025C_1v80`, tắt 5 CDC stage-1 FF theo đúng flow G8) với `vcd add -r /<tb>/dut/*`, sau đó nạp vào OpenSTA `2.7.0` qua `read_vcd` ([run_vcd_power.sh](scripts/run_vcd_power.sh)).
- **Kết quả mô phỏng:** `4/4` lượt chạy PASS (`tb_tt_tapeout`: `728/728` checks; `tb_max_baud`: `137/137` checks @ `1,562,500 bps`; `0` sync errors).
- **Dung lượng VCD gốc (đã dọn khỏi `/tmp` sau khi đo):** Non-Scan `tb_tt_tapeout` `895.1 MB`, `tb_max_baud` `258.2 MB`; Scan-R4 `tb_tt_tapeout` `981.5 MB`, `tb_max_baud` `282.1 MB`.
- **Độ phủ Activity Annotation (`report_activity_annotation`):** **100.0% (`3,290/3,290` pins, `0` unannotated cho Non-Scan V2-Opt; `3,712/3,712` pins, `0` unannotated cho Scan-R4)** trên tất cả `12/12` lượt chạy.

| Bản thiết kế & Kịch bản | Góc PVT (SPEF) | Seq (µW) | Comb (µW) | Clock (µW) | Internal (µW) | Switching (µW) | Leakage (µW) | **VCD Total (µW)** | Vectorless gốc (µW) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Non-Scan V2-Opt** (`tb_tt_tapeout`) | `nom_ss_100C_1v60` (`nom`) | `129.88` | `6.60` | `89.24` | `171.13` | `49.09` | `5.503` | **`225.72`** | `286.70` |
| **Non-Scan V2-Opt** (`tb_tt_tapeout`) | `nom_tt_025C_1v80` (`nom`) | `166.00` | `5.22` | `111.97` | `219.52` | `63.66` | `0.006` | **`283.19`** | `360.08` |
| **Non-Scan V2-Opt** (`tb_tt_tapeout`) | `max_ff_n40C_1v95` (`max`) | `192.74` | `6.13` | `133.27` | `252.92` | `79.21` | `0.010` | **`332.14`** | `421.91` |
| **Non-Scan V2-Opt** (`tb_max_baud`) | `nom_ss_100C_1v60` (`nom`) | `128.87` | `4.73` | `89.24` | `169.86` | `47.47` | `5.512` | **`222.84`** | `286.70` |
| **Non-Scan V2-Opt** (`tb_max_baud`) | `nom_tt_025C_1v80` (`nom`) | `164.75` | `2.87` | `111.97` | `217.99` | `61.59` | `0.006` | **`279.59`** | `360.08` |
| **Non-Scan V2-Opt** (`tb_max_baud`) | `max_ff_n40C_1v95` (`max`) | `191.28` | `3.39` | `133.27` | `251.24` | `76.69` | `0.010` | **`327.94`** | `421.91` |
| **Scan-DFF R4** (`tb_tt_tapeout`) | `nom_ss_100C_1v60` (`nom`) | `141.69` | `6.72` | `100.93` | `188.98` | `54.39` | `5.965` | **`249.34`** | `532.36` *(unc.)* |
| **Scan-DFF R4** (`tb_tt_tapeout`) | `nom_tt_025C_1v80` (`nom`) | `180.28` | `5.04` | `126.48` | `241.26` | `70.53` | `0.006` | **`311.79`** | `387.24` *(func)* / `670.44` *(unc.)* |
| **Scan-DFF R4** (`tb_tt_tapeout`) | `max_ff_n40C_1v95` (`max`) | `208.38` | `5.94` | `150.79` | `277.28` | `87.82` | `0.011` | **`365.12`** | `453.85` *(func)* / `788.53` *(unc.)* |
| **Scan-DFF R4** (`tb_max_baud`) | `nom_ss_100C_1v60` (`nom`) | `140.36` | `5.00` | `100.93` | `187.64` | `52.72` | `5.935` | **`246.29`** | `532.36` *(unc.)* |
| **Scan-DFF R4** (`tb_max_baud`) | `nom_tt_025C_1v80` (`nom`) | `178.63` | `2.88` | `126.48` | `239.61` | `68.38` | `0.006` | **`307.99`** | `387.24` *(func)* / `670.44` *(unc.)* |
| **Scan-DFF R4** (`tb_max_baud`) | `max_ff_n40C_1v95` (`max`) | `206.45` | `3.42` | `150.79` | `275.45` | `85.21` | `0.011` | **`360.66`** | `453.85` *(func)* / `788.53` *(unc.)* |

**Nhận xét VCD Power:**
- Với hoạt động UART thực tế (`tb_tt_tapeout` @ `nom_tt`), công suất của Non-Scan V2-Opt là **`283.19 µW`** và Scan-DFF R4 là **`311.79 µW`** — phần chênh lệch công suất thực do 158 Scan-DFF + cây clock/routing chỉ là **`+28.60 µW` (`+10.10%`)**, phản ánh chính xác vật lý hơn hẳn con số vectorless mặc định (`360.08 µW` vs `387.24 µW` hay `670.44 µW`).
- Công suất ở `max_ff` (`1.95 V`) cao nhất do `P_dyn ∝ V_DD²` (tăng ~17% so với `nom_tt` `1.80 V`), còn leakage ở `nom_ss_100C` tăng vọt (`~5.5–6.0 µW`) do nhiệt độ 100 °C.

### 5.2. Mục B (`fa.html` S06 + S12B): Post-PnR Multi-Mode OpenSTA

Thực thi bằng [run_multimode_sta.sh](scripts/run_multimode_sta.sh) trên OpenSTA `2.7.0`, lưu đầy đủ tại [multimode_sta/](multimode_sta/):

1. **Scan-R4 `func_mode` (`set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]`):**
   - `max_ss_100C_1v60`: Setup IO `+31.1666 ns` (recovery) / `+21.5749 ns` (IO→out), Setup R2R `+32.5742 ns` (`134.67 MHz`), `0` WNS/TNS/DRV violations.
   - `min_ff_n40C_1v95`: Hold R2R `+0.0540 ns`, Async Removal `+7.3449 ns`, `0` violations.
   - `nom_tt_025C_1v80`: Vectorless power = **`387.2373 µW`** (`387.24 µW` trên slide).
2. **Scan-R4 `scan_shift_mode` (`set_case_analysis 1 [get_ports {ui_in[7] ui_in[5]}]`):**
   - `max_ss_100C_1v60`: **0 violations** trên toàn bộ đường quét (`ui_in[6] → _1266_`: `+31.9301 ns`; R2R shift: MET; `FF → uo_out[7]`: MET).
   - `min_ff_n40C_1v95`: **0 violations** (`ui_in[6] → _1266_` Hold `+7.4426 ns`, R2R Hold `+0.0540 ns`, `No paths found` trong danh sách `-violators`).
   - `nom_tt_025C_1v80`: **0 violations** (R2R Hold `_1195_ → _1196_` = `+0.2460 ns`, `ui_in[6] → _1266_` Setup = `+31.9136 ns`, Hold = `+7.2915 ns`).
3. **Kiểm tra biên IO Hold (`input_delay -min 0.0`, `output_delay -min 0.0` tại `min_ff_n40C_1v95`):**
   - **R2R Hold** vẫn đạt sạch 100%: **`+0.0567 ns`** (Non-Scan V2-Opt) và **`+0.0540 ns`** (Scan-R4).
   - **Reg → Output Hold** vẫn đạt sạch 100%: **`+0.5429 ns`** (Non-Scan) và **`+0.5538 ns`** (Scan-R4).
   - **Input → Reg:** Toàn bộ chân đồng bộ chức năng (`ena`, `uio_in[*]`) đều đạt Hold; các đường âm khi hạ `input_delay -min` từ `8.0 ns` xuống `0.0 ns` **chỉ rơi vào** `rst_n` (`-0.7266 ns` / `-0.6551 ns`) và **5 chân bất đồng bộ qua 2-FF CDC (`ui_in[0..4]`: `rx`, `cts_n`, `spi_cs_n`, `spi_sclk`, `spi_mosi`)** (cộng thêm 3 chân DFT tĩnh `ui_in[5..7]` trên Scan-R4). Điều này là bình thường vì `base.sdc` của Tiny Tapeout đặt chung `input_delay 8.0` mà không đặt `set_false_path` lên `rst_n` và 5 chân CDC bất đồng bộ như file `constraints_tt_scan.sdc` pre-PnR.

### 5.3. Mục C (`fa.html` S10 / S17): Xuất & Kiểm chứng `.scandef`
- Script [export_scandef.py](scripts/export_scandef.py) đã tạo [tt_um_hust_apb_uart.scandef](scandef/tt_um_hust_apb_uart.scandef) chuẩn DEF 5.8 `SCANCHAINS`.
- Kết quả xác minh tại [scandef_verify.log](scandef/scandef_verify.log):
  - `158/158` Scan-DFF khớp 100% cả tên instance và cell master giữa `scan_chain_order.csv` và `final/nl/tt_um_hust_apb_uart.nl.v`.
  - Liên thông đầu-cuối: `ui_in[6] → (bufs) → _1266_.SCD ... → _1158_.Q → _dft_so_gate_.B → uo_out[7]`.
  - Toàn bộ `158/158` chân `.SCE` đều truy ngược về `_dft_eff_scan_en_ = (ui_in[7] & ui_in[5])`.

---

## 6. Giải thích Kỹ thuật cho Các Mục Giới hạn Tool / N/A Khi Vấn đáp
1. **Không chèn ICG (S09D):** Được giữ tắt có chủ đích để giữ 100% tính ổn định của bộ thư viện cell, luồng Formal EQY và số liệu PPA đã chốt trên slide; ở `25 MHz` với `158` FF, toàn chip tiêu thụ thực tế chỉ `~283–312 µW` theo VCD thật.
2. **SI Crosstalk delta-delay (S19B):** OpenRCX đã trích xuất tụ ghép ngang `C_c` (`3,330` dòng tụ trong `.nom.spef`), nhưng OpenSTA không có bộ tính Miller delta-delay/glitch như Cadence Tempus SI; với chu kỳ `40 ns` (`25 MHz`) và Setup slack `>+20.7 ns`, rủi ro suy giảm timing do SI ở tầng dữ liệu thực tế rất thấp.
3. **Power Grid không có Core Ring riêng (S15):** Chuẩn Tiny Tapeout 1×1 là một hard-macro ghép vào vòng phân phối nguồn `met4`/`met5` của chip mẹ Caravel/TT, sử dụng `met4` vertical stripes + `met1` followpins + via stack với `0` power grid violations và IR-drop `< 41 µV` (`< 0.0025%` của `1.8 V`).
4. **Hierarchical Multi-Macro (S24):** Thiết kế chỉ gồm ~1,200 std-cell trên diện tích `161 × 111.52 µm²` nên triển khai phẳng cho QoR tốt nhất, nhưng vẫn xuất đủ abstract `.lef` và `9` góc ETM `.lib` để sẵn sàng đóng gói ở cấp toàn chip Tiny Tapeout.

---

## 7. Xác minh Tính Bất biến (Golden SHA-256)

So sánh [golden_sha256_before.txt](golden_sha256_before.txt) và [golden_sha256_after.txt](golden_sha256_after.txt) trên toàn bộ 9 file trọng yếu (`final/gds/*.gds`, `final/nl/*.nl.v`, `final/metrics.json`, `resolved.json` của cả 2 bản và `doc/specs/UART.pptx`):
- Kết quả `diff -u`: **0 byte khác biệt (`9/9` SHA-256 khớp tuyệt đối)**.
- `git status --short`: Không có bất kỳ chỉnh sửa nào trong `rtl/`, `tinytapeout_g7/`, `nonscan_opt_full_flow/`, `scan_dff_full_flow/` hay `UART.pptx`.
