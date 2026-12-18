# Cadence Full-Flow Signoff Report — `tt_um_hust_apb_uart` (Full-Scan + ICG, Post-`rts_n_q` & `rx_clear` Fix)

## 1. Summary & RTL Changes Integrated

- **Target Design:** [tt_um_hust_apb_uart.v](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/rtl/tt_um_hust_apb_uart.v) (Tiny Tapeout 1x1 Sky130HD, `25 MHz` clock / `40.0 ns` period, peak baud rate **`1,562,500 bps`**).
- **RTL Updates Integrated:**
  - Integrated git commit `9dd2117` in [apb_regs.v](file:///home/vietanh/Downloads/code/UART/UART/rtl/apb_regs.v) and [apb_uart.v](file:///home/vietanh/Downloads/code/UART/UART/rtl/apb_uart.v): `rx_clear = rd_ok & (reg_idx == IDX_RXDATA)` is generated directly in `apb_regs` and passed to `rx_uart`.
  - Registered `rts_n_q` directly in [rx_uart.v](file:///home/vietanh/Downloads/code/UART/UART/rtl/rx_uart.v) (preset to `1` on `!rst_n`) driven by look-ahead next-state control (`soft_rst_next | rx_done_next | rx_dis_next`) from `apb_regs.v`, and excluded `*rts_n_q*` from Genus ICG gating in [run_genus.tcl](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/scripts/run_genus.tcl).
  - Verified standalone post-synthesis `apb_uart` `reg2rts` delay (`ss_100C_1v60`) improved to **`0.883 ns < 1.000 ns`** (`u_apb_uart_u_rx_uart_rts_n_q_reg`, `sdfstp_4`).
- **Flow Script Fixes Applied:**
  - [run_innovus_stage1.tcl](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/scripts/run_innovus_stage1.tcl): added `-recompute_delaycal -target_application verilog -delimiter . -edges check_edge -map_setuphold merge_always -map_recrem merge_always` to `write_sdf` so Xcelium `xmsdfc` / `vsim` SDF annotation matches cell check edges cleanly.
  - [run_step9_tempus.sh](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/scripts/run_step9_tempus.sh): fixed multi-view SI glitch report globbing (`tempus_si_glitch_*.rpt*`).
  - [export_lvs_and_gds.tcl](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/scripts/export_lvs_and_gds.tcl): excluded `sky130_fd_sc_hd__diode_2` from `tt_um_hust_apb_uart_lvs.v` (matching SKY130 CDL).

---

## 2. 128-Test Suite Verification (`apb_uart` Public + Hidden)

| Suite / Tool | Scope | Result | Checks / Details | Report |
|---|---|---:|---|---|
| **Questa RTL (12 jobs)** | Full 128 Public+Hidden | **128 / 128 PASS** | `13,090,480` checks, `0` errors | [apb_uart_128_rtl_summary.csv](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/apb_uart_128_rtl_summary.csv) |
| **Questa Post-Synth `SS` SDF (12 jobs LJF)** | Full 128 Public+Hidden (`ss_100C_1v60`) | **128 / 128 PASS** | `13,090,480` checks, `0` errors, `0` timing_errs (`H4.31`: `134` checks, `21s`; `H7.03`: `221,003` checks, `3,117s`) | [apb_uart_128_sdf_summary.csv](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/apb_uart_128_sdf_summary.csv) |
| **Xcelium `SS` SDF (`edabk`)** | 20 Public tests (`ss_100C_1v60`) | **20 / 20 PASS** | `0` errors | [apb_uart_xcelium_pub20_sdf.txt](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/apb_uart_xcelium_pub20_sdf.txt) |

---

## 3. Synthesis, DFT, Pre-Layout & P&R Metrics (`edabk`)

### 3.1 Genus `21.19-s055_1` Synthesis (`ss_100C_1v60`)

| Metric | No-ICG Full-Scan Ref | Full-Scan + ICG (Main) | Delta |
|---|---:|---:|---:|
| Leaf Instances | `778` (`158` seq + `620` comb) | **`720`** (`177` seq + `543` comb) | `-58` (`-7.46%`) |
| Cell Area (`µm²`) | `8,292.954` | **`8,114.032`** | `-2.16%` |
| Total Power (`µW`) | `291.273` | **`239.714`** | **`-17.7%`** |
| Register Power (`µW`) | `198.273` (`68.07%`) | **`139.198`** (`58.07%`) | `-29.8%` |
| Setup WNS (`ns`) | `+22.410` | **`+22.243`** (`ICG en +34.320`) | Clean (`0` vio) |
| ICG Coverage | `0` ICG | **`19 sdlclkp_1` gating `128/158` FFs (`81.01%`)**, `30` ungated (incl. `rts_n_q`) | `47.16%` toggle saving |

- **Scan-FF Composition (`syn/gates.rpt`):** `58 sdfrtp_1` + `13 sdfstp_1` + `85 sdfxtp_1` + `2 sedfxtp_1` = **`158` Scan-FFs** + **`19` `sdlclkp_1`** (`eff_scan_en = ui_in[7] & ui_in[5]`).
- **Pre-Layout Conformal LEC:** `182/182 Equivalent` (`24` PO + `158` DFF, `0` non-equivalent) ([lec_syn_stdout.log](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/lec_syn_stdout.log)).
- **Pre-Layout Modus ATPG (`syn_atpg`):** `5,725` TM (`5,728` Global) faults -> **`5,677` Tested**, `19` Redundant, `29` TM / `32` Global Untested -> **`99.49%` TM `%ATCov` / `99.44%` Global `%ATCov`** (`99.16%` / `99.11%` `%TCov`), `88` tests (`87` logic + `1` scan); Xcelium serial simulation **`88/88 PASS` (`16,184/16,184` compares, `0` miscompares)** ([xrun_modus_syn.log](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/xrun_modus_syn.log)).

### 3.2 Innovus `21.19-s058_1` Physical Implementation & Power

- **Floorplan & PDN:** Die `161.0 × 111.52 µm²` (`17,954.72 µm²`), Core `15,287.162 µm²` (`5.06 × 5.10 µm` margin), `met3`/`met4` rings + `4` pairs `met4` vertical stripes (`1.4 µm`, pitch `35 µm`), `292` `tapvpwrvgnd_1`.
- **Scan Reorder (`1 START + 156 FLOATING + 1 STOP`):** Initial `4,256.092 µm` (max hop `183.764 µm`) -> placement reorder `2,007.464 µm` (`-52.83%`, max hop `38.660 µm`) -> post-opt `1,802.341 µm` (`28.865 µm`) -> post-CTS `2,035.140 µm` (`31.320 µm`); [tt_um_hust_apb_uart_final.scandef](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/outputs/final/tt_um_hust_apb_uart_final.scandef) cell-to-cell Manhattan `1,852.08 µm`.
- **Final Active Area ([final_area.rpt](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/final_area.rpt) & [tt_um_hust_apb_uart.main.htm.ascii](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/summary/tt_um_hust_apb_uart.main.htm.ascii)):** **`709` active stdcells** = **`8,356.76 µm²`** (`8,356.7648 µm²` summed; `8,356.765 µm²` in `final_area.rpt`), Pure Density **`54.67%`**:
  - Scan-FF (`158` cells): `4,559.373 µm²` (`54.56%`)
  - Combinational (`508` cells): `3,293.158 µm²` (`39.41%`)
  - ICG `sdlclkp` (`19` cells: `11 _1, 6 _2, 2 _4`): `371.606 µm²` (`4.45%`)
  - Clock/HF/Hold/Diode (`24` cells): `132.627 µm²` (`1.59%`)
  - Physical total (`+292 Tap + 1,259 Fill` = `2,260` total cells): `15,184.563 µm²` (`99.33%` row fill).
- **CTS (`1 clkbuf_8` root `CTS_ccl_a_buf_00001` `13.763 µm²` + `19 sdlclkp`, `0` inv, `158/158` FFs):**
  - `dc_ss` (`func_mode` & `scan_mode`): Min `0.273` / Avg `0.411` / Max `0.493 ns`, **Skew `0.221 ns`**
  - `dc_tt` (`func_mode` & `scan_mode`): Min `0.150` / Avg `0.232` / Max `0.267 ns`, **Skew `0.117 ns`** (`0.118 ns` early)
  - `dc_ff` (`func_mode` & `scan_mode`): Min `0.101` / Avg `0.161` / Max `0.187 ns`, **Skew `0.086 ns`**
- **NanoRoute SI & Hold Closure:** Total wire `20,358 µm` (`li1=0`, `met1=8,332`, `met2=8,180`, `met3=3,179`, `met4=667`, `met5=0`), `6,110` vias, `770` nets, `1` hold buffer `FE_PHC40_rst_n` (`clkdlybuf4s25_1`), `1` `DIODE_1` (`diode_2` on `ui_in[1]`).
- **VCD Power (`727/727` nets = `100%`, `518,065` timestamps):** `opt_power` `SS` leakage `4.837 -> 4.688 µW` (`-3.1%`), `TT` leakage `0.00331 -> 0.00315 µW` (`-4.8%`); Final `tb_tt_tapeout`: **`97.08 µW` (`SS`), `119.25 µW` (`TT`), `141.44 µW` (`FF`)**; Final `tb_max_baud` (`1.5625 Mbps`): **`104.38 µW` (`SS`), `128.99 µW` (`TT`), `153.47 µW` (`FF`)**.

---

## 4. Signoff & Final Validation (`edabk`)

- **Tempus `23.14-s089_1` (OCV + CPPR + SI & CCS-Noise):**
  - `av_func_ss`: IO Setup WNS **`+22.872 ns`**, R2R Setup WNS **`+32.507 ns`** (`Data Path 6.599 ns`, ~**`133.5 MHz`**), Removal **`+0.228 ns`**; `rts_n_q -> uo_out[1]` path `1.048 ns` (`+30.702 ns` slack).
  - `av_func_tt`: `+23.319 ns` IO Setup; `av_scan_ss`: `+29.855 ns`; `av_func_ff`: `+0.072 ns` Removal / `+0.161 ns` R2R Hold; `av_scan_ff`: `+0.047 ns` Hold.
  - CCS-Noise Setup `av_ccs_func_ss` `+22.849 ns`, Hold `av_ccs_func_ff` `+0.072 ns`; **`0`** setup/hold/max_tran/max_cap/SI-glitch violations across all 6 views.
- **Voltus `23.14` (`1.8 V`, `2,260` insts, `0` missing PGV, `0` IR/EM violations):**
  - **Real VCD** (`118.71 µW`, `VPWR 66.19 µA` / `VGND 65.95 µA`): `VPWR` **`6.90 / 29.68 µV`**, `VGND` **`7.39 / 30.95 µV`**, Effective **`14.28 / 60.63 µV` (`0.00337% VDD`)** at `CTS_ccl_a_buf_00001` (`Reff 3.26 / 3.31 Ω`, `RLRP 6.58 / 6.70 Ω`).
  - **Vectorless** (`117.17 µW`): `VPWR` **`6.73 / 31.59 µV`**, `VGND` **`7.25 / 33.85 µV`**, Effective **`13.98 / 65.44 µV` (`0.00364% VDD`)**.
- **Physical Verification (`Pegasus 24.11-s021` & `Conformal 24.10`):**
  - Innovus `verify_drc` / `verify_connectivity` / `verifyProcessAntenna` = `0 / 0 / 0`.
  - Pegasus DRC: **`428 / 434` rulechecks clean** (`7` results in `6` rules: `m2.pd.1`, `m3.pd.1`, `m4.pd.1` macro density + `li.5`, `licon.8a`, `npc.2` PDK cell internals; `0` signal/via violations) ([mycell.sum](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/pegasus_drc/mycell.sum)).
  - Pegasus LVS: **`CONNECTIVITY MATCHES`** (`4,605:4,605` PFET + `4,605:4,605` NFET = `9,210:9,210` FETs, `4,776:4,776` nets, `29:29` active pins, `0` unmatched) ([tt_um_hust_apb_uart.lvsrpt.cls](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/pegasus_lvs/tt_um_hust_apb_uart.lvsrpt.cls)).
  - Post-P&R Conformal LEC: **`182/182 Equivalent`** (`0` non-equivalent) ([lec_final_stdout.log](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/lec_final_stdout.log)).
- **Final Validation (`9/9` Xcelium SDF GLS + Final Modus ATPG):**
  - **`9/9 PASS`** across `{ss, tt, ff}` × `{tb_tt_tapeout (728/728), tb_max_baud (137/137 @ 1,562,500 bps), tb_scan_chain (85/85)}` ([reports/final/gls/](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/gls)).
  - Final Modus `final_atpg`: `5,677` TM (`5,682` Global) faults -> **`5,635` Tested**, `13` Redundant, `29` TM / `34` Global Untested -> **`99.49%` TM `%ATCov` / `99.40%` Global `%ATCov`** (`99.26%` TM / `99.17%` Global `%TCov`), `86` tests (`85` logic + `1` scan); Xcelium serial simulation **`86/86 PASS` (`15,772/15,772` compares, `0` miscompares)** ([xrun_modus_final.log](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/reports/final/xrun_modus_final.log)).
- **Deliverables Updated:**
  - Presentation: [UART 4.pptx](file:///home/vietanh/Downloads/code/UART/UART/doc/specs/UART%204.pptx) (`S01–S36` & `S61` preserved 100% byte-identical; `S38–S60` updated with verified metrics, GUI screenshots, and diagrams).
  - Final GDSII: [tt_um_hust_apb_uart.gds](file:///home/vietanh/Downloads/code/UART/UART/cadence_full_flow/outputs/final/tt_um_hust_apb_uart.gds).
