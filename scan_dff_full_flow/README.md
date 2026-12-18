# `tt_um_hust_apb_uart` — Full-Scan DFT ASIC Flow (`G1–G9`, Sky130A)

Thư mục độc lập chứa toàn bộ RTL wrapper DFT, testbench scan-chain, script tổng hợp/chèn Scan-DFF, script P&R vật lý TSP Scan Chain trên **LibreLane `3.1.0.dev4` (`ScanDffClassic`)**, và toàn bộ bằng chứng kiểm chứng **Gate G1–G9** cho chip `tt_um_hust_apb_uart` trên tiến trình **Sky130A HD** (Tiny Tapeout `1×1` die `161.00 × 111.52 µm²`), **tách biệt hoàn toàn** với baseline non-scan gốc (`rtl/`, `tinytapeout_g7/`, `build/my_flow_v2/`).

## Kiến trúc Full-Scan DFT (158/158 Scan-DFFs)
- **Pinout DFT (theo `doc/specs/za.html`)**:
  - `ui_in[5]` = `scan_en`
  - `ui_in[6]` = `scan_in`
  - `ui_in[7]` = `test_mode`
  - `uo_out[7]` = `scan_out` (`ui_in[7] ? scan_out_raw : 1'b0`)
- **Chế độ an toàn & cách ly**:
  - `eff_scan_en = ui_in[7] & ui_in[5]` điều khiển toàn bộ `158` chân `.SCE` thông qua `_dft_sce_gate_` (`and2_2`) + fanout buffer tree của OpenROAD (`0` vi phạm fanout/slew/cap).
  - Ngõ ra `uo_out[7]` qua `_dft_so_gate_` (`and2_2`) khóa mức `0` tuyệt đối khi `test_mode = 0`, bảo toàn tương thích 100% với `tb_tt_tapeout.v`, `tb_max_baud.v`, EQY và phần cứng chức năng (`1,562,500 bps` @ `25 MHz`).
- **Tối ưu Cell & Vật lý**:
  - Ánh xạ **158/158** FF sang họ single-output Scan-DFF Sky130A HD (`58× sdfrtp_1`, `13× sdfstp_1`, `51× sdfxtp_1`, `36× sedfxtp_1`), chặn triệt để các biến thể dual-output `bp/bb` (`sdfrbp*`, `sdfsbp*`, `sdfxbp*`, `sedfxbp*`, `sdfbb*`) để tiết kiệm diện tích và công suất.
  - Bước OpenDB tùy biến `Odb.StitchScanChain` chạy ngay sau `GlobalPlacement` (trước `RepairDesignPostGPL` & `CTS`), tái sắp xếp toàn bộ `158` Scan-DFF theo hành trình **2-opt TSP** từ pin `ui_in[6]` qua 158 FF tới pin `uo_out[7]`, giảm **`43.4%`** Manhattan HPWL scan chain ở bản signoff R4 (`2,713.75 µm -> 1,536.22 µm`).

## Cấu trúc thư mục
- `rtl/` — Bản sao đọc-ghi độc lập của 14 file RTL V2 và wrapper `tt_um_hust_apb_uart.v` hỗ trợ cổng scan.
- `tb/` — Testbench `tb_scan_chain.v` (black-box 158-bit Shift-In/Out, Capture, Circular 158-cycle Readback + 1.5625 Mbps resume, `test_mode=0` isolation) và `run_icarus_g2.sh`.
- `scripts/` — Hệ script tự động `G1–G9`:
  - `run_g1_g3_dv.sh` (Verilator `-Wall`, 6 suite Icarus, Questa `128/128`)
  - `run_g4_g6.sh` (Yosys Scan-DFF synthesis `apb_uart`/`top_uart`/`tt_um`, G4 Questa GLS, G5 SVG, G6 3-corner OpenSTA + EQY + SBY 80-frame BMC)
  - `scan_netlist_insert.py`, `post_scan_yosys.py`, `stitch_scan_chain_odb.py`, `dft_scan_librelane_flow.py`, `verify_scan_chain_struct.py`
  - `run_g7_tt.sh` (`ScanDffClassic` P&R -> `runs/wokwi`)
  - `run_g8_tt.sh` (Post-P&R Structural, Formal EQY, 9/9 Chip Full-Timing SDF GLS)
  - `run_g8_apb_standalone.sh` (Standalone IP `apb_uart` 118/118 Scan-DFF P&R, EQY, 60/60 SDF GLS)
  - `run_g9_signoff.sh` (TT submission, TT Precheck `17/17`, KLayout GDS audit, SHA-256 lock + kiểm tra toàn vẹn Golden `22/22`)
- `tinytapeout_scan/` — Project Tiny Tapeout hoàn chỉnh (`src/`, `runs/r1..r3`, `runs/wokwi` Final R4, `tt_submission/`, `run_manifest.json`).
- `g1_g3_dv/`, `g4_synth_gls/`, `g5_dft_scan/`, `g6_sta_lec/`, `g7_pnr/`, `g8_post_pnr/`, `g9_signoff/`, `apb_uart_standalone/` — Log, netlist, SVG, CSV, và báo cáo từng gate.
- `docs/PPA_SCAN_DFF_FULL_FLOW_REPORT.md` — Báo cáo PPA đầy đủ V1 vs V2 Non-Scan vs V2-Scan (`R1–R4`).

## Lệnh tái lập nhanh (trong `UART/UART`)
```bash
# G1-G3 (RTL DV)
bash scan_dff_full_flow/scripts/run_g1_g3_dv.sh

# G4-G6 (Synthesis, G4 GLS, G5 Scan Audit & SVG, G6 STA/EQY/SBY)
nix develop /home/vietanh/tools/librelane-3.1.0.dev4 --command bash scan_dff_full_flow/scripts/run_g4_g6.sh

# G7 (LibreLane ScanDffClassic P&R -> tinytapeout_scan/runs/wokwi)
RUN_TAG=wokwi nix develop /home/vietanh/tools/librelane-3.1.0.dev4 --command bash scan_dff_full_flow/scripts/run_g7_tt.sh

# G8 Chip (Post-P&R Scan Audit + Formal EQY + 9/9 Full-Timing SDF GLS)
nix develop /home/vietanh/tools/librelane-3.1.0.dev4 --command bash scan_dff_full_flow/scripts/run_g8_tt.sh

# G8 Extension (Standalone apb_uart 118/118 Scan-DFF P&R + EQY + 60/60 SDF GLS)
nix develop /home/vietanh/tools/librelane-3.1.0.dev4 --command bash scan_dff_full_flow/scripts/run_g8_apb_standalone.sh

# G9 (TT Submission + Precheck 17/17 + KLayout + Golden SHA-256 Lock)
nix develop /home/vietanh/tools/librelane-3.1.0.dev4 --command bash scan_dff_full_flow/scripts/run_g9_signoff.sh
```
