# Kế hoạch Tổng thể Thực hành Thủ công Full-Flow ASIC (G4 → G9) — Bản Chốt

> **Dự án:** `tt_um_hust_apb_uart` (SkyWater Sky130A HD · Tiny Tapeout `1×1` · `25 MHz` · nhánh `ppa-opt-v2`)  
> **Tài liệu chuẩn đối chiếu:** [`Slide-UART-APB-PPA-Opt-V2-2026-11-26.html`](file:///home/vietanh/Downloads/code/UART/UART/doc/specs/Slide-UART-APB-PPA-Opt-V2-2026-11-26.html) · [`PPA_OPT_V2_FULL_FLOW_2026-11-25.md`](file:///home/vietanh/Downloads/code/UART/UART/doc/reports/PPA_OPT_V2_FULL_FLOW_2026-11-25.md)  
> **Trạng thái Thực hành & Bộ Cẩm nang Từng Cổng:**
> - **G4 (`20/20 PASS`):** [`G4_HANDS_ON_PLAYBOOK.md`](./G4_HANDS_ON_PLAYBOOK.md) ✅ *(Đã hoàn thành tại `build/my_flow_v2/g4_synth_gls/`)*
> - **G5 (DFT Mini-Lab):** [`G5_HANDS_ON_PLAYBOOK.md`](./G5_HANDS_ON_PLAYBOOK.md) 📘 *(Sẵn sàng thực hành)*
> - **G6 (STA 3 Corner + EQY + SBY):** [`G6_HANDS_ON_PLAYBOOK.md`](./G6_HANDS_ON_PLAYBOOK.md) 📘 *(Sẵn sàng thực hành)*
> - **G7 (LibreLane 1×1 + `openroad -gui` + KLayout):** [`G7_HANDS_ON_PLAYBOOK.md`](./G7_HANDS_ON_PLAYBOOK.md) 📘 *(Sẵn sàng thực hành)*
> - **G8 (Post-P&R EQY + Questa SDF GUI):** [`G8_HANDS_ON_PLAYBOOK.md`](./G8_HANDS_ON_PLAYBOOK.md) 📘 *(Sẵn sàng thực hành)*
> - **G9 (TT Submission + Precheck 17/17 + SHA-256):** [`G9_HANDS_ON_PLAYBOOK.md`](./G9_HANDS_ON_PLAYBOOK.md) 📘 *(Sẵn sàng thực hành)*

---

## 1. Bảng Chốt 9 Quyết định Thiết kế Lộ trình (Sau 2 Vòng `/ask`)

| Hạng mục | Quyết định đã chốt |
|---|---|
| **Mô hình GUI + CLI** | **Hybrid GUI tối đa**: Mở GUI mọi khâu có GUI (**Questa 2025.2**, **OpenROAD GUI**, **KLayout**, **Magic**, **GTKWave**, **SVG Viewer**); khâu bản chất CLI (**Yosys**, **OpenSTA**, **EQY/SBY**, **LibreLane**, **Precheck**) gõ lệnh ngắn nạp trực tiếp file sẵn có rồi đẩy output sang GUI quan sát. |
| **Thao tác Questa GUI (G4 & G8)** | Mở cửa sổ **Questa GUI (`vsim`)**, gõ 3 lệnh gọn (`vlib`, `vlog`, `vsim`) vào cửa sổ **Transcript** để nạp đủ file/cờ không sai sót (có ghi chú vị trí menu GUI tương ứng), rồi dùng **100% chuột trên GUI** cho Wave, Objects, Schematic/Dataflow, Breakpoint & Debug. |
| **Thao tác OpenROAD GUI (G7)** | Mở 4 mốc `.odb` (`Floorplan → Placement → CTS → Detailed Route`) lên **`openroad -gui`**, vừa bật/tắt lớp hiển thị bằng chuột vừa gõ **5–6 lệnh Tcl truy vấn** ngay trong Tcl Console của GUI (`report_checks`, `report_power`, highlight critical path, kiểm tra slew/fanout). |
| **Độ sâu & Thông thạo** | **Flow chuẩn V2 + Mini-lab cố tình tạo lỗi rồi tự debug** ở từng cổng để hiểu bản chất thay vì chạy vẹt cho xanh. |
| **Cô lập bản mới (Zero-Overwrite)** | Toàn bộ sản phẩm tự chạy nằm gọn trong **`build/my_flow_v2/`** (gồm bản sao độc lập `build/my_flow_v2/tinytapeout_practice/` cho G7–G9). **Tuyệt đối không sửa/ghi đè** `rtl/`, `tinytapeout_g7/runs/wokwi/`, `tinytapeout_g7/tt_submission/`, `netlist_synth.v`, `build/g4_g6_v2/` hay `run_manifest.json`. |
| **Người khởi tạo sandbox** | Bạn **tự gõ khối lệnh Bước 0** (trong phiếu G4) để tự tay nắm rõ vị trí từng file nguồn & PDK. |
| **Phạm vi thực hành (In Scope)** | **G4** (Synth & GLS 20/20) → **G5** (DFT nguyên lý & Mini-lab Scan-DFF Sky130) → **G6** (Pre-layout STA 3 corner + EQY + GTKWave CEX + SBY Miter) → **G7** (LibreLane 1×1 + `openroad -gui` 4 mốc `.odb` + KLayout + Mini-lab `clkdlybuf`/Slew) → **G8** (Post-P&R EQY + Questa SDF GUI zoom `ps` 6/6 gồm `1.5625 Mbps`) → **G9** (TT Docs + Submission + Precheck 17/17 + KLayout + SHA-256). |
| **Ngoài phạm vi (Out of Scope)** | Chèn Scan Chain thật vào luồng G7 silicon chính, và **nhánh P&R + 60 bài SDF riêng cho lõi `apb_uart`** (để làm phần mở rộng tùy chọn sau khi hoàn tất G9). |
| **Cơ chế đồng hành** | Làm lần lượt từng cổng (**G4 → G6 → G7 → G8 → G9**). Xong mỗi bước bạn báo kết quả/dán log (hoặc gửi ảnh chụp màn hình GUI nếu cần) → mình đọc trực tiếp file bạn tạo trong `build/my_flow_v2/` để nghiệm thu & giải thích trước khi sang bước kế tiếp. |

---

## 2. Kiến trúc Sandbox Độc lập (`build/my_flow_v2/`) & Quy tắc Nguyên vẹn

```text
/home/vietanh/Downloads/code/UART/UART/
├── rtl/                        [CHỈ ĐỌC — 15 file RTL V2 gốc]
├── constraints.sdc, sta.tcl    [CHỈ ĐỌC — Ràng buộc & script STA gốc]
├── formal/                     [CHỈ ĐỌC — Mẫu EQY gốc]
├── tinytapeout_g7/             [ĐÓNG BĂNG — Giữ nguyên 100% Golden V2-R5 & SHA-256]
└── build/
    └── my_flow_v2/             [SANDBOX CỦA BẠN — Toàn bộ file tự chạy nằm ở đây]
        ├── g4_synth_gls/       ← Netlist Yosys tự sinh (apb_uart & top_uart), SVG, work Questa 20/20
        ├── g5_dft_lab/         ← Mini-lab DFT Scan-DFF Sky130 (scan_dff_map.v, tx_bit_cnt_scan.svg)
        ├── g6_sta_lec/         ← Log STA ss/tt/ff (từ G4), formal_pdk.v, EQY work, SBY Miter work
        ├── g7_pnr/             ← Log harden G7 & mini-lab lab_bad so sánh config PD
        ├── tinytapeout_practice/ ← Bản sao độc lập của tinytapeout_g7/ (src/ copy bằng cp -L, tt/ copy riêng 11MB)
        ├── g8_post_pnr/        ← Post-P&R EQY (từ G6 formal_pdk + G7 nl.v) & Questa SDF GLS (từ G7 .sdf)
        └── g9_signoff/         ← Log Precheck 17/17 (trên G7/G8 verified GDS) & kiểm toán SHA-256
```

> [!IMPORTANT]
> **Lưu ý kỹ thuật tránh bẫy symlink:** Trong `tinytapeout_g7/src/`, 14 tệp `.v` là symlink tương đối (`../../rtl/*.v`). Khi sao chép sang `build/my_flow_v2/tinytapeout_practice/src/` (sâu hơn 2 cấp thư mục), phải dùng **`cp -L`** để chép thành bản sao nội dung thật — vừa tránh lỗi đứt symlink, vừa đảm bảo thao tác thử nghiệm trong sandbox không bao giờ đụng ngược vào `rtl/`.

---

## 3. Bản đồ Toàn bộ Full-Flow G4 → G9 (File Nạp Sẵn · GUI/CLI · Mini-Lab · Tiêu chí PASS)

```mermaid
flowchart TB
    P0["BƯỚC 0: Vào Nix shell LibreLane + export PDK/Questa + tạo build/my_flow_v2/"]

    subgraph G4["CỔNG G4 · Logic Synthesis & Functional GLS"]
        G4A["Yosys CLI<br/>Nạp: rtl/*.v + Sky130 tt.lib<br/>Xuất: top_uart_sky130.v & apb_uart_sky130.v + SVG"]
        G4B["SVG Viewer + Questa GUI (vsim)<br/>Nạp: primitives.v + sky130_fd_sc_hd.v + apb_uart_sky130.v + files.f<br/>+define+FUNCTIONAL, soi Wave dfrtp_1 vs dfxtp_1, chạy 20/20"]
        G4A --> G4B
    end

    subgraph G5["CỔNG G5 · DFT & Scan-DFF Mini-Lab (Nhánh học PPA)"]
        G5A["Yosys techmap + SVG Viewer<br/>Nạp: apb_uart_sky130.v (từ G4) + scan_dff_map.v<br/>Đo chi phí sdfrtp_1 (+9.5%) & soi tx_bit_cnt_scan.svg<br/>(KHÔNG đưa vào luồng silicon G7 chính)"]
    end

    subgraph G6["CỔNG G6 · Pre-Layout STA 3 Corner & Formal LEC"]
        G6A["OpenSTA CLI<br/>Nạp: top_uart_sky130.v (G4) + constraints.sdc + ss/tt/ff .lib<br/>Cảnh báo Hold FF +0.104 ns → chuyển yêu cầu Hold Margin sang G7"]
        G6B["EQY & SBY CLI + GTKWave GUI<br/>Nạp: apb_uart_sky130.v (G4) + formal_pdk.v (tái dùng ở G8!)<br/>Mini-lab: bỏ iopadmap → soi trace.vcd trên GTKWave"]
        G6A --> G6B
    end

    subgraph G7["CỔNG G7 · Physical Design (Tile 1×1 → GDSII)"]
        G7A["tt_tool.py (tt_venv) + LibreLane (Nix python) trong tinytapeout_practice/<br/>Nạp: 15 file *.v (diff khớp 100% G4–G6) + config.json (V2-R5)<br/>Chạy 76 bước → final/nl/*.nl.v, final/sdf/*.sdf, final/spef/*.spef, final/gds/*.gds"]
        G7B["OpenROAD GUI (openroad -gui) + KLayout GUI<br/>Mở 4 mốc .odb + read_spef + Tcl console<br/>Mini-lab: bad_run bỏ RSZ_CORNERS / clkdlybuf* so sánh"]
        G7A --> G7B
    end

    subgraph G8["CỔNG G8 · Post-P&R Formal EQY & Full-Timing SDF GLS"]
        G8A["Post-P&R EQY CLI<br/>Nạp: src/*.v ↔ nl.v (G7) + formal_pdk.v (G6)<br/>splitnets + iopadmap -bits → 127/127 PASS"]
        G8B["Questa GUI (vsim) — KHÔNG +define+FUNCTIONAL<br/>Nạp: nl.v (G7) + 3 góc .sdf (G7) + my_cdc_insts.txt + tb_tt/tb_max_baud<br/>Mini-lab: soi $setup CDC rồi tcheck_set OFF 5 FF → 6/6 PASS"]
        G8A --> G8B
    end

    subgraph G9["CỔNG G9 · Tapeout Packaging, Precheck & Source Lock"]
        G9A["tt_tool.py (tt_venv) + precheck.py (PDK_ROOT=$SKY130_VER)<br/>Nhận GDS (G7) sau xác nhận PASS (G8) → tt_submission/ → Precheck 17/17"]
        G9B["KLayout GUI (Final Sign-Off) + Audit 22/22 SHA-256<br/>Đo die 161×111.52 µm², 0 met5, kiểm chứng Golden nguyên vẹn"]
        G9A --> G9B
    end

    P0 --> G4
    G4 -->|"apb_uart_sky130.v (nhánh thử nghiệm)"| G5
    G4 -->|"top_uart & apb_uart_sky130.v (netlist sạch)"| G6
    G5 -.->|"Quay lại luồng chính V2"| G6
    G6 -->|"RTL đã duyệt + cảnh báo Hold +0.104ns + formal_pdk.v"| G7
    G7 -->|"final/nl/*.nl.v + final/sdf/*/*.sdf"| G8
    G7 -->|"runs/wokwi/final/* (.gds, .lef, .spef)"| G9
    G8 -->|"Sign-off PASS (EQY + 6/6 SDF)"| G9
```

### Bảng Chi tiết File Nạp Sẵn, Công cụ GUI/CLI & Tiêu chí Nghiệm thu Từng Cổng

| Cổng | File sẵn có cần nạp (KHÔNG cần tự gõ lại) | Công cụ thao tác (GUI / CLI) | Mini-Lab "Phá lỗi → Debug" để nhớ sâu | Tiêu chí PASS (Đối chiếu Slide V2) |
|---|---|---|---|---|
| **G4** | • [`rtl/*.v`](file:///home/vietanh/Downloads/code/UART/UART/rtl)<br>• `sky130_fd_sc_hd__tt_025C_1v80.lib`<br>• `primitives.v`, `sky130_fd_sc_hd.v`<br>• [`public-tests/files.f`](file:///home/vietanh/Downloads/code/UART/UART/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests/files.f) | • **CLI:** `yosys` (chạy từng lệnh rõ ràng)<br>• **GUI 1:** Trình duyệt/eog xem schematic `.svg` (`tx_baud_gen`)<br>• **GUI 2:** **Questa GUI (`vsim`)** — nạp qua Transcript, soi Wave + Objects + Dataflow | • **Lab 4A:** So `stat` trước/sau `-flatten` & soi schematic Sky130.<br>• **Lab 4B:** Trên Questa Wave đặt `dfrtp_1` cạnh `dfxtp_1` tại `t=0` để tận mắt thấy RED `xxx` tự sạch, 0 lan truyền `X`. | • `top_uart`: `11,123.17 µm²`, `158` FFs, `0` latch<br>• `apb_uart`: `6,114.61 µm²`, `118` FFs<br>• Questa GLS: **`20/20 PASS`**, `0` errors *(đã đạt ✅)* |
| **G5** | • `apb_uart_sky130.v` *(từ G4)*<br>• `rtl/tx_bit_cnt.v` & `sky130_fd_sc_hd__tt_025C_1v80.lib` | • **CLI:** `yosys` (`techmap` sang Scan-DFF)<br>• **GUI:** Trình duyệt/eog xem `tx_bit_cnt_scan.svg` | • **Lab 5A:** Map thử sang `sdfrtp_1`/`sdfstp_1`/`sdfxtp_1` đo chi phí PPA (`+9.5%`) & soi chân `.SCD`/`.SCE` trên SVG. | • Đo được `6,696.42 µm²` (`52%` seq), thấy rõ `.SCD`/`.SCE` & hiểu lý do không đưa vào G7 |
| **G6** | • `top_uart_sky130.v` & `apb_uart_sky130.v` *(từ G4)*<br>• [`constraints.sdc`](file:///home/vietanh/Downloads/code/UART/UART/constraints.sdc), [`sta.tcl`](file:///home/vietanh/Downloads/code/UART/UART/sta.tcl)<br>• 3 file `.lib` (`ss/tt/ff`)<br>• [`formal/apb_uart_sky130.eqy.in`](file:///home/vietanh/Downloads/code/UART/UART/formal/apb_uart_sky130.eqy.in)<br>• [`build/g4_g6_v2/spi_miter/*`](file:///home/vietanh/Downloads/code/UART/UART/build/g4_g6_v2/spi_miter) | • **CLI:** `sta`, `eqy`, `sby`<br>• **GUI:** **GTKWave** mở `trace.vcd` soi phản ví dụ cutpoint của EQY | • **Lab 6A:** Xóa tạm dòng `iopadmap -outpad $_BUF_ A:Y o:tx_done_status` để thấy EQY báo lỗi giả & mở `trace.vcd` trên GTKWave, rồi bật lại → PASS! | • STA 3 corner: `WNS=0, TNS=0`, `ss` R2R Arrival `5.744 ns` (`+33.472 ns` slack), `ff` Hold `+0.104 ns`<br>• EQY `apb_uart`: **PASS**<br>• SBY Miter `d=80`: **DONE PASS** |
| **G7** | • Bản sao `tinytapeout_practice/` (`info.yaml`, `src/config.json`, 15 file `src/*.v` khớp `diff` G4–G6, `tt/`)<br>• `PDK_ROOT=/home/vietanh/.ciel` | • **CLI:** `tt_venv/bin/python ./tt/tt_tool.py --create-user-config` & `--harden --no-docker` (gọi Nix `python -m librelane`)<br>• **GUI 1:** **`openroad -gui`** mở 4 mốc `.odb` + `read_spef` + Tcl Console<br>• **GUI 2:** **`klayout -l sky130A.lyp`** soi GDS | • **Lab 7A:** Chạy `bad_run` (`--force-run-dir .../lab_bad/runs/bad_run`) bỏ `EXTRA_EXCLUDED_CELLS` & tắt `RSZ_CORNERS` để tận mắt thấy `clkdlybuf4s50_1` & lỗi `max_slew`. | • Area `~9,145 µm²`, Util `~55.45%`, Power `~378.9 µW` (Clk `~130 µW`)<br>• **9/9 góc PVT:** `0` Setup/Hold/Cap/Slew/FO<br>• Magic/KLayout/Route DRC=`0`, Antenna=`0`, LVS=`Circuits match uniquely.` |
| **G8** | • `formal_pdk.v` *(từ G6)*<br>• `tt_um_hust_apb_uart.nl.v` & 3 `.sdf` *(từ G7)*<br>• `primitives.v`, `sky130_fd_sc_hd.v`<br>• [`tb/tb_tt_tapeout.v`](file:///home/vietanh/Downloads/code/UART/UART/tb/tb_tt_tapeout.v), [`tb/tb_max_baud.v`](file:///home/vietanh/Downloads/code/UART/UART/tb/tb_max_baud.v)<br>• Mẫu [`tt_um_hust_apb_uart_pnr.eqy`](file:///home/vietanh/Downloads/code/UART/UART/build/eqy_post_pnr_v2/tt_um_hust_apb_uart_pnr.eqy) | • **CLI:** `eqy` (Post-P&R LEC)<br>• **GUI:** **Questa GUI (`vsim`)** — KHÔNG `+define+FUNCTIONAL`, gắn `-sdftyp/-sdfmax/-sdfmin`, tự đọc `my_cdc_insts.txt`, zoom `ps` | • **Lab 8A:** Chạy `tb_tt_tapeout` góc `max_ss` **chưa tắt `tcheck_set`** trên 5 FF CDC tầng 1 → tận mắt thấy `$setup` lặp 440 ns tại `clk_pipe[0]`, rồi tắt phẫu thuật đúng 5 FF → PASS sạch! | • Post-P&R EQY: **`127/127` PASS**<br>• SDF 3 góc × `tb_tt_tapeout`: **`728/728`**, `0` sync timing err<br>• SDF 3 góc × `tb_max_baud`: **`137/137`** (`1.5625 Mbps`, `640 ns/bit`), `0` sync timing err |
| **G9** | • `runs/wokwi/final/*` *(từ G7, sau khi G8 PASS)*<br>• `tinytapeout_practice/tt/precheck/precheck.py` (`PDK_ROOT=$SKY130_VER`)<br>• [`tinytapeout_g7/run_manifest.json`](file:///home/vietanh/Downloads/code/UART/UART/tinytapeout_g7/run_manifest.json) | • **CLI:** `tt_venv/bin/python` chạy `tt_tool.py --check-docs`, `--create-tt-submission`, `precheck.py --tech sky130A`, audit `sha256sum`<br>• **GUI:** **KLayout GUI** (`sky130A.lyp`) đo die, soi pin & 0 `met5` | • **Lab 9A:** Tự kiểm toán `22/22` SHA-256 trên bản Golden & `diff` RTL để kiểm chứng tính nguyên vẹn tuyệt đối sau toàn bộ flow. | • `Documentation check passed`<br>• Precheck: **`17/17 ✅` (`Precheck passed!`)**<br>• KLayout GUI: `161×111.52 µm²`, `0 met5`, đủ pin TT<br>• Golden SHA-256: **`22/22` nguyên vẹn** |

---

## 4. Lộ trình Thực thi Theo Nhịp (Để Bạn Nắm Chắc Từng Cổng)

1. **Cổng G4 (Đã PASS 20/20 ✅):** [`G4_HANDS_ON_PLAYBOOK.md`](./G4_HANDS_ON_PLAYBOOK.md)
2. **Cổng G5 (Tiếp theo ngay bây giờ):** [`G5_HANDS_ON_PLAYBOOK.md`](./G5_HANDS_ON_PLAYBOOK.md) — Hiểu DFT/Scan Chain & thử map Sky130 Scan-DFF trong `$WORK/g5_dft_lab/`.
3. **Cổng G6:** [`G6_HANDS_ON_PLAYBOOK.md`](./G6_HANDS_ON_PLAYBOOK.md) — OpenSTA 3 corner + EQY + GTKWave CEX + SBY Miter.
4. **Cổng G7:** [`G7_HANDS_ON_PLAYBOOK.md`](./G7_HANDS_ON_PLAYBOOK.md) — LibreLane 1×1 + `openroad -gui` 4 mốc `.odb` & Tcl + KLayout + Mini-lab `clkdlybuf`/Slew.
5. **Cổng G8:** [`G8_HANDS_ON_PLAYBOOK.md`](./G8_HANDS_ON_PLAYBOOK.md) — Post-P&R EQY + Questa SDF GUI zoom `ps` (Mini-lab `$setup` CDC + 6/6 SDF PASS).
6. **Cổng G9:** [`G9_HANDS_ON_PLAYBOOK.md`](./G9_HANDS_ON_PLAYBOOK.md) — TT Submission + Precheck 17/17 + KLayout Sign-Off + Audit 22/22 SHA-256.
