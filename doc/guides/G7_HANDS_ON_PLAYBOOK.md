# Cẩm nang Thực hành Cổng G7 — Physical Design LibreLane (`1×1` → GDSII) & Soi Layout Trực quan OpenROAD/KLayout GUI

> **Vị trí trong Full-Flow:** Tiếp nối **G6 (Pre-Layout STA & Formal LEC)** → trước **G8 (Post-P&R EQY & Full-Timing SDF GLS)**  
> **Thư mục thực hành cô lập:** `$WORK/tinytapeout_practice/` *(bản sao độc lập hoàn toàn với `tinytapeout_g7/`, KHÔNG chạm bản Golden `runs/wokwi/`!)*  
> **File chuẩn đối chiếu:** Slide 14, 15, 16, 17 ([`Slide-UART-APB-PPA-Opt-V2-2026-11-26.html`](../specs/Slide-UART-APB-PPA-Opt-V2-2026-11-26.html))

---

## 1. Bản đồ Cổng G7 & Mục tiêu Năng lực

```mermaid
flowchart LR
    IN["tinytapeout_practice/<br/>15 file *.v + info.yaml<br/>+ config.json (Golden V2-R5)"] -->|"tt_tool.py --create-user-config<br/>& --harden --no-docker"| LL["LibreLane 3.1 (76 bước)<br/>Synth → Floorplan/PDN → Place<br/>→ CTS → Route → RCX → 9c STA → DRC/LVS"]
    LL -->|".odb từng chặng"| OR["OpenROAD GUI (openroad -gui)<br/>Tham quan 4 mốc .odb + Tcl Console<br/>Soi Clock Tree, Congestion, Critical Path"]
    LL -->|"final/gds/*.gds"| KL["KLayout GUI (sky130A.lyp)<br/>Soi kim loại M1–M4, Via, Pin, DRC"]
    LL -->|"Mini-Lab 7A (run tag riêng)"| LAB["Chạy bản phá lỗi:<br/>bỏ RSZ_CORNERS / bỏ clkdlybuf* exclusion<br/>So sánh trực diện max.rpt & GUI với V2-R5!"]
```

### Sau khi xong G7, bạn phải nắm chắc 5 kỹ năng cốt lõi của kỹ sư Physical Design:
1. Hiểu trọn vẹn chuỗi **76 bước từ RTL → GDSII** trong OpenROAD/LibreLane không phải hộp đen mà là 6 pha vật lý rõ ràng.
2. Giải thích được lý do vật lý của **từng tham số tối ưu trong `config.json` bản V2-R5** (tại sao chọn `AREA 0`, `RSZ_CORNERS` 3 góc, cấm `clkdlybuf*`, giới hạn `clkbuf_4/2` & `CTS_MAX_CAP 0.04`).
3. Biết tự mở **OpenROAD GUI (`openroad -gui`)** qua 4 mốc `.odb`, bật tắt lớp hiển thị, dùng **Clock Tree Viewer** / **Timing Widget**, và gõ **Tcl trực tiếp trong GUI** để mổ chip.
4. Biết đọc **5 báo cáo Sign-Off sống còn**: `metrics.json`, `summary.rpt` (9 góc PVT), `power.rpt`, `irdrop.rpt`, và DRC/LVS.
5. Tận mắt chứng kiến bằng thực nghiệm tại sao ở V1 lại có 87 lỗi `max_slew` và ở V2-R2 lại dính 3 con `clkdlybuf4s50_1` nối tiếp nhau!

---

## 2. Giải phẫu Ruột 2 File Cấu hình Có Sẵn (`info.yaml` & `config.json`)

### 2.1 File [`info.yaml`](../../tinytapeout_g7/info.yaml) — Hợp đồng Pinout & Dự án Tiny Tapeout
- **`top_module: "tt_um_hust_apb_uart"`** · **`tiles: "1x1"`** · **`clock_hz: 25000000`** (`25 MHz` = `40 ns`).
- **`source_files`**: liệt kê đúng **15 tệp Verilog V2** (1 wrapper `tt_um_hust_apb_uart.v` + 14 file lõi, đã cắt bỏ 8 module thừa của V1).
- **`pinout`**: khóa cứng 8 chân vào `ui[7:0]`, 8 chân ra `uo[7:0]`, và 8 chân I/O không dùng `uio[7:0]` (được nối `uio_oe = 0x00`).

### 2.2 File [`config.json`](../../tinytapeout_g7/src/config.json) — Toàn bộ "Bí kíp" V2-R5 (Đọc Hiểu Từng Tham số)

| Tham số trong `config.json` | Giá trị V2-R5 | Ý nghĩa vật lý & Tác động đo được (Slide 14–15) |
|---|---|---|
| `"SYNTH_STRATEGY"` | `"AREA 0"` | Bảo Yosys + ABC tối ưu diện tích mạnh nhất ngay từ tổng hợp (lôi được diện tích synth xuống `7,342 µm²`, nhường `44.5%` không gian trống cho đi dây sạch). |
| `"EXTRA_EXCLUDED_CELLS"` | `["sky130_fd_sc_hd__clkdlybuf*"]` | **Phát hiện #2 đắt giá:** Cấm Resizer nhặt các cell trễ 4 tầng `clkdlybuf4s50_1` làm buffer chia fanout (ở V2-R2 từng làm chậm đường găng `+3.836 ns`!), nhưng vẫn giữ lại `dlygate4sd3_1` để sửa Hold. |
| `"RSZ_CORNERS"` | `["nom_tt_025C_1v80", "max_ss_100C_1v60", "min_ff_n40C_1v95"]` | **Phát hiện #1 đắt giá:** Mặc định LibreLane để `null` nên Resizer chỉ sửa slew theo góc `tt`. Vì góc chậm nóng `max_ss` có slew chậm gấp ~`1.85×` so với `tt`, khai báo đủ 3 góc cực trị ép công cụ sửa sạch `max_slew` ở cả 9 góc PVT! |
| `"CTS_ROOT_BUFFER"`<br>`"CTS_CLK_BUFFERS"`<br>`"CTS_BALANCE_LEVELS"` | `"clkbuf_4"`<br>`["clkbuf_4", "clkbuf_2"]`<br>`false` | **Phát hiện #3 đắt giá:** Thay thế 61 cell khổng lồ `clkbuf_16` + dummy load mặc định của TritonCTS bằng `clkbuf_4/2` vừa đủ cho 158 FF → cắt **`-63.0%` diện tích CTS** và **`-57.9%` công suất clock**! |
| `"CTS_MAX_CAP"`<br>`"CTS_CLK_MAX_WIRE_LENGTH"`<br>`"CTS_DISTANCE_BETWEEN_BUFFERS"` | `0.04` (pF)<br>`120` (µm)<br>`60` (µm) | Khống chế tải mỗi nhánh clock tree không vượt quá `0.04 pF` và không dồn quá 10 sink về 1 đầu buffer → xóa lỗi `max_fanout = 16` ở `clkbuf_0_clk/X` từ V1/R4 về **`0`**! |
| `"DESIGN_REPAIR_MAX_SLEW_PCT"`<br>`"GRT_DESIGN_REPAIR_MAX_SLEW_PCT"` | `45`<br>`55` | Siết biên sửa Slew sớm hơn giới hạn 100% của Sky130 (`0.75 ns` / `1.5 ns`) để bù trừ điện dung ký sinh thực tế tăng thêm sau Detailed Routing. |
| `"PL_RESIZER_HOLD_SLACK_MARGIN"`<br>`"GRT_RESIZER_HOLD_SLACK_MARGIN"` | `0.05` (ns) | Giữ biên Hold an toàn `+50 ps` ở cả lúc Placement lẫn Global Routing, đủ sạch Hold (`+57.7 ps` worst corner) mà không spam thừa hàng trăm buffer delay. |
| `"PL_TARGET_DENSITY_PCT"` | `60` | Cho Global Placer rải cell ở mật độ mục tiêu `60%` (vì tổng cell của V2 chiếm ~`55.45%` nên không bị dồn cục tắc dây). |
| `"FP_SIZING": "absolute"`<br>`"RT_MAX_LAYER": "met4"` | (từ `user_config.json`) | Khóa cố định die Tiny Tapeout `1×1` (`161.00 × 111.52 µm²`) và cấm định tuyến lên `met5` (vì `met5` dành cho lưới nguồn tổng của cả shuttle Tiny Tapeout!). |

---

## 3. Chạy LibreLane Physical Design Trong Sandbox `tinytapeout_practice/`

### Bước 7.1 — Kiểm tra cầu nối G6 → G7, thiết lập biến & chạy `tt_tool.py` (~3.5 phút)

> [!CAUTION]
> **Kiểm tra kỹ 3 điểm then chốt trước khi chạy (tránh lỗi môi trường Python/PDK):**
> 1. Phải đang ở trong **`nix develop /home/vietanh/tools/librelane-3.1.0.dev4`**.
> 2. Biến **`PDK_ROOT`** cho `tt_tool.py` / LibreLane phải là **`/home/vietanh/.ciel`** (gốc Ciel cache — khác với `$SKY130_VER` dùng cho `precheck.py` ở G9!).
> 3. **Dùng đúng 2 Python phối hợp nhau:**
>    - **`"$REPO_ROOT/build/tt_venv/bin/python"`** dùng để chạy script `./tt/tt_tool.py` (vì `tt_tool.py` cần các gói `chevron`, `yaml`, `git` chỉ cài trong `tt_venv`).
>    - **`python` trong `PATH` của Nix** (nhờ nối `tt_venv/bin` vào **CUỐI** `PATH`) dùng để `tt_tool.py` gọi `python -m librelane` bên trong, đồng thời vẫn tìm thấy `yowasp-yosys` từ `tt_venv/bin`!

```bash
export REPO_ROOT="/home/vietanh/Downloads/code/UART/UART"
export WORK="$REPO_ROOT/build/my_flow_v2"
export SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export LIB_TT="$SKY130_HD/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
export LIB_SS="$SKY130_HD/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"

# QUAN TRỌNG: PDK_ROOT cho LibreLane là gốc ~/.ciel, và thêm tt_venv vào CUỐI PATH
export PDK_ROOT="/home/vietanh/.ciel"
export PATH="$PATH:$REPO_ROOT/build/tt_venv/bin"

mkdir -p "$WORK/g7_pnr"
cd "$WORK/tinytapeout_practice"

# 0. Kiểm tra cầu nối G4–G6 -> G7: xác nhận 14 file RTL trong sandbox khớp 100% với rtl/ đã qua G4–G6
diff -rq "$REPO_ROOT/rtl/" "$WORK/tinytapeout_practice/src/" | grep -v "Only in" || echo "RTL G4-G6 -> G7 match 100%!"
# Kiểm tra chắc chắn `python` giải về Nix LibreLane, và đang đứng đúng trong tinytapeout_practice
pwd
python -c "import librelane; print('LibreLane Python OK:', librelane.__file__)"

# Bước 1: Sinh src/user_config.json từ info.yaml (dùng Python của tt_venv để có đủ chevron/yaml)
"$REPO_ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --pdk sky130A --create-user-config

# Bước 2: Chạy toàn bộ 76 bước RTL -> GDSII (mất ~3.5 phút)
"$REPO_ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --pdk sky130A --harden --no-docker | tee "$WORK/g7_pnr/my_g7_harden.log"
```

**Giải thích các cờ của `tt_tool.py`:**
- `--project-dir .`: chạy trên thư mục sandbox `tinytapeout_practice/` hiện tại (tuyệt đối không chạm `tinytapeout_g7/`).
- `--pdk sky130A`: dùng PDK SkyWater 130 nm bản A.
- `--create-user-config`: đọc `info.yaml`, quét các file Verilog qua `yowasp-yosys` để sinh `src/user_config.json`, rồi gộp với `src/config.json` thành `src/config_merged.json`.
- `--harden --no-docker`: gọi thẳng LibreLane cài cục bộ trong Nix shell thay vì kéo container Docker.

*(Trong lúc chờ 3.5 phút, hãy quan sát các bước chạy qua màn hình: `06-yosys-synthesis` → `13-openroad-floorplan` → `21-openroad-generatepdn` → `28-openroad-globalplacement` → `35-openroad-cts` → `46-openroad-detailedrouting` → `56-openroad-rcx` → `57-openroad-stapostpnr` → `64-magic-drc` → `65-klayout-drc` → `70-netgen-lvs`.)*

---

## 4. Tham Quan Chip Thật Bằng `openroad -gui` (4 Mốc `.odb` + Tcl Console)

Đây là phần học sâu nhất của G7: bạn sẽ tự mở **OpenROAD GUI** tại 4 thời điểm biến hình quan trọng nhất của con chip trong `$WORK/tinytapeout_practice/runs/wokwi/`.

### Bước 7.2 — Mở lần lượt 4 mốc `.odb` (dùng `-db` để nạp trực tiếp cơ sở dữ liệu OpenDB)

#### Mốc 1: Floorplan, Pin I/O & Lưới nguồn PDN (`21-openroad-generatepdn`)
```bash
cd "$WORK/tinytapeout_practice/runs/wokwi"
openroad -gui -db 21-openroad-generatepdn/tt_um_hust_apb_uart.odb &
```
**Thao tác chuột trên OpenROAD GUI:**
- Phóng to/thu nhỏ bằng cuộn chuột; bấm **`F`** (Fit) để căn vừa toàn chip `161.00 × 111.52 µm²`.
- Ở bảng **Display Control** bên phải (nếu chưa thấy vào `Windows → Display Control`):
  - Tắt/bật **`Rows`** để thấy hàng ngang nơi standard cell sẽ đứng, và **`Tap/Endcap`** (các cột ô bảo vệ giếng N-well dọc theo core).
  - Tắt/bật **`Power Grid` / Layers `met4`, `met5`** (xem thanh ray `VPWR` / `VGND` chạy dọc theo chu kỳ `FP_PDN_VPITCH = 38.87 µm`!).
  - Nhìn viền ngoài: thấy các chân **`ui_in`, `uo_out`, `clk`, `rst_n`** đã được đặt đúng vị trí template Tiny Tapeout (`27-odb-applydeftemplate` đặt chính xác sau đó).
*(Xem xong đóng cửa sổ hoặc mở tiếp mốc 2.)*

#### Mốc 2: Placement (`34-openroad-detailedplacement`)
```bash
openroad -gui -db 34-openroad-detailedplacement/tt_um_hust_apb_uart.odb &
```
**Quan sát trên GUI:**
- Tất cả `1,228` standard cells đã xếp khít vào các hàng `Rows` không chồng lấn nhau.
- Nhìn tỷ lệ khoảng trống (gần **45% vùng tối chưa có cell**) — chính sự thông thoáng `55.45%` utilization này giúp bước Routing tiếp theo đi dây cực kỳ mượt!

#### Mốc 3: Clock Tree Synthesis (`35-openroad-cts`)
```bash
openroad -gui -db 35-openroad-cts/tt_um_hust_apb_uart.odb &
```
**Thao tác trên GUI (Cực hay!):**
1. Trong **Tcl Console** ở đáy cửa sổ OpenROAD GUI, nạp thư viện timing và khai báo clock trước (viết gọn 1 dòng để tránh lỗi ngắt dòng khi copy và tránh lỗi `[ERROR STA-2141] No liberty libraries found`):
   ```tcl
   read_liberty [glob ~/.ciel/*/*/*/*/sky130A/libs.ref/*hd/lib/*tt_025C_1v80.lib]
   create_clock -name clk -period 40 [get_ports clk]
   ```
2. Trên menu vào **`Windows → Clock Tree Viewer`** → bấm **Update** để nhìn tận mắt cây phân phối xung nhịp tỏa nhánh từ chân `clk` qua `clkbuf_4` → `clkbuf_2` tới 158 Flip-Flop!
3. Để làm sáng đường `clk` trực tiếp trên layout, gõ thêm trong Tcl Console (và bật **`Nets → Clock`** ở bảng Display Control bên phải):
   ```tcl
   gui::highlight_net clk
   ```

#### Mốc 4: Sau Detailed Routing (`46-openroad-detailedrouting`) + Tcl Console Thực chiến!
```bash
openroad -gui -db 46-openroad-detailedrouting/tt_um_hust_apb_uart.odb &
```
**1) Thao tác chuột xem kim loại & điểm nghẽn:**
- Ở bảng **Display Control → Layers**: thử bỏ chọn tất cả rồi bật lần lượt từng lớp: **`li1`** (local interconnect) → **`met1`** → **`met2`** → **`met3`** → **`met4`**. Bạn sẽ thấy rõ quy luật đi dây vuông góc: `met1`/`met3` đi ngang, `met2`/`met4` đi dọc, và tuyệt đối không có `met5`!
- Bật **`Heat Maps → Routing Congestion`** (`Windows → Heat Maps` hoặc trong Display Control) để thấy bản đồ nhiệt — thiết kế V2 mát rượi không hề có điểm đỏ nghẽn dây!

**2) Mở Tcl Console ở đáy cửa sổ OpenROAD GUI và gõ 6 lệnh mổ timing trực tiếp (có kèm RC dây đồng thật `.spef`!):**
*(Nạp `.lib` góc chậm `ss` + `.spef` ký sinh dây đồng từ bước `56-openroad-rcx` + `.sdc` sau CTS để số liệu trên GUI khớp chính xác tới từng picosecond với báo cáo Sign-Off `57-openroad-stapostpnr/summary.rpt`!)*

```tcl
# 1. Nạp thư viện góc chậm nhất (max_ss), tệp ký sinh RC dây đồng (max.spef) và SDC sau CTS
read_liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib
read_spef /home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/tinytapeout_practice/runs/wokwi/final/spef/max/tt_um_hust_apb_uart.max.spef
read_sdc /home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/tinytapeout_practice/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc

# 2. Xem đường Setup chậm nhất giữa các Flip-Flop (R2R) — khớp đúng +32.378 ns trong summary.rpt!
#    (Mẹo hay: nếu bạn thử chạy lệnh này TRƯỚC khi read_spef, slack là ~33.560 ns; sau khi read_spef giảm ~1.18 ns — đó chính là độ trễ thực của dây đồng M1–M4!)
report_checks -path_delay max -from [all_registers -clock_pins] -to [all_registers -data_pins] -fields {slew cap fanout} -digits 3

# 3. Xem đường Hold khít nhất (đây là nơi Hold buffer dlygate4sd3_1 phát huy tác dụng!)
report_checks -path_delay min -from [all_registers -clock_pins] -to [all_registers -data_pins] -digits 3

# 4. Kiểm tra độ lệch Clock Tree Skew sau CTS
report_clock_skew -setup

# 5. Mở tab Timing (Windows -> Timing) trong GUI -> bấm "Update" -> click đúp vào 1 path để thấy đường dây sáng rực trực tiếp trên bản đồ silicon!
```

---

## 5. Soi GDS Bằng KLayout GUI & Đọc 5 Báo cáo Sign-Off

### Bước 7.3 — Mở GDS thật bằng KLayout GUI kèm bảng màu lớp Sky130A
```bash
klayout -l "$SKY130_VER/sky130A/libs.tech/klayout/tech/sky130A.lyp" \
  "$WORK/tinytapeout_practice/runs/wokwi/final/gds/tt_um_hust_apb_uart.gds" &
```
**Giải thích cờ:** `-l ...sky130A.lyp` nạp bảng Layer Properties chuẩn của Sky130A để các lớp `nwell`, `poly`, `li1`, `met1..met4`, `pin`, `label` hiện đúng tên và đúng màu quy ước.

### Bước 7.4 — Tự đọc 5 báo cáo "xương sống" vừa sinh ra ở G7
```bash
RUN="$WORK/tinytapeout_practice/runs/wokwi"

echo "=== 1. TONG HOP 9 GOC PVT (57-openroad-stapostpnr/summary.rpt) ==="
cat "$RUN/57-openroad-stapostpnr/summary.rpt"

echo "=== 2. PHAN RA CONG SUAT (nom_tt_025C_1v80/power.rpt) ==="
cat "$RUN/57-openroad-stapostpnr/nom_tt_025C_1v80/power.rpt"

echo "=== 3. IR-DROP NGUON VPWR / VGND (58-openroad-irdropreport/irdrop.rpt) ==="
cat "$RUN/58-openroad-irdropreport/irdrop.rpt"

echo "=== 4. METRICS CHINH (final/metrics.json) ==="
grep -E '"design__instance__area__stdcell"|"design__instance__utilization"|"design__instance__count__stdcell"|"route__wirelength"|"route__vias"|"power__total"|"magic__drc_error__count"|"klayout__drc_error__count"|"antenna__violating__nets"' "$RUN/final/metrics.json"

echo "=== 5. NETGEN LVS (70-netgen-lvs/reports/lvs.netgen.rpt) ==="
tail -n 6 "$RUN/70-netgen-lvs/reports/lvs.netgen.rpt"
```

**Con số Sign-Off bắt buộc đối chiếu với Slide 16–17:**
- Stdcell Area: **`~9,145 µm²`** · Utilization: **`~55.45%`** · Wirelength: **`~21,429 µm`**.
- **9/9 góc PVT:** `Hold Vio = 0`, `Setup Vio = 0`, `Max Cap Vio = 0`, `Max Slew Vio = 0`, `Max Fanout Vio = 0`!
- Power (`nom_tt`): **`~378.9 µW`** · `VPWR` Worst IR-Drop: **`~22.7 µV`**.
- Magic DRC = `0`, KLayout DRC = `0`, Route DRC = `0`, Antenna = `0`, LVS = **`Circuits match uniquely.`**

---

## 6. Mini-Lab 7A — Tự Tay Tái Hiện Lỗi `clkdlybuf4s50_1` & `87 Slew Vio` (Để Hiểu Sâu Bản Chất!)

> Mục tiêu: Đừng tin thuộc lòng bảng `config.json` — hãy **chạy thử một cấu hình bỏ đi 2 đòn fix trong `g7_pnr/lab_bad/`** (chạy thẳng bằng `python3 -m librelane` vào thư mục riêng, không đụng `runs/wokwi/` của bạn!) để tận mắt nhìn hậu quả trên báo cáo OpenROAD!

```bash
mkdir -p "$WORK/g7_pnr/lab_bad"
cd "$WORK/tinytapeout_practice"

# Tạo bản config phá lỗi: Xóa EXTRA_EXCLUDED_CELLS (cho phép dùng clkdlybuf*) và đưa RSZ_CORNERS về null
python3 -c '
import json
cfg = json.load(open("src/config_merged.json"))
cfg.pop("EXTRA_EXCLUDED_CELLS", None)
cfg["RSZ_CORNERS"] = None
# Cập nhật đường dẫn VERILOG_FILES sang đường dẫn tuyệt đối vì config đặt ở thư mục khác
cfg["VERILOG_FILES"] = [f.replace("dir::", "'"$WORK/tinytapeout_practice/src/"'") for f in cfg["VERILOG_FILES"]]
cfg["FP_DEF_TEMPLATE"] = cfg["FP_DEF_TEMPLATE"].replace("dir::", "'"$WORK/tinytapeout_practice/src/"'")
json.dump(cfg, open("'"$WORK/g7_pnr/lab_bad/config_bad.json"'", "w"), indent=2)
'

# Chạy LibreLane trên config_bad.json, ép ghi kết quả vào đúng g7_pnr/lab_bad/runs/bad_run (không đụng runs/wokwi!)
python -m librelane --pdk-root "$PDK_ROOT" --pdk sky130A --run-tag bad_run \
  --force-run-dir "$WORK/g7_pnr/lab_bad/runs/bad_run" \
  "$WORK/g7_pnr/lab_bad/config_bad.json" | tee "$WORK/g7_pnr/lab_bad/harden_bad.log"

# Mổ báo cáo ngay sau khi chạy xong:
echo "=== SUMMARY CUA BAN PHA LOI ==="
cat "$WORK/g7_pnr/lab_bad/runs/bad_run/57-openroad-stapostpnr/summary.rpt"
echo "=== TIM CELL CLKDLYBUF TRONG CRITICAL PATH ==="
grep -n -C 3 "clkdlybuf" "$WORK/g7_pnr/lab_bad/runs/bad_run/57-openroad-stapostpnr/max_ss_100C_1v60/max.rpt" | head -n 25
```

**Bạn sẽ tận mắt thấy:** Hàng chục lỗi `Max Slew Violation` bùng phát ở các góc `ss` (vì `RSZ_CORNERS = null` mù góc chậm), và OpenROAD tự động chèn các cell `clkdlybuf4s50_1` siêu chậm vào đường găng!

---

## 7. Đầu ra Bàn giao sang G8 & G9, Checklist & Mini-Quiz Tự kiểm tra

**Sản phẩm bạn vừa sinh ra trong `$WORK/tinytapeout_practice/runs/wokwi/final/` sẽ đi thẳng sang 2 cổng cuối:**
- **`final/nl/tt_um_hust_apb_uart.nl.v`** + **`final/sdf/{nom_tt,max_ss,min_ff}/*.sdf`** → đầu vào trực tiếp của **Cổng G8 (Post-P&R EQY & Full-Timing SDF GLS)**.
- **`final/gds/*.gds`, `final/lef/*.lef`, `final/spef/*`, `final/pnl/*`** → sẽ được đóng gói ở **Cổng G9** sau khi G8 ký xác nhận PASS!

- [ ] `runs/wokwi/` trong `tinytapeout_practice/` hoàn tất 100%, 0 lỗi ở cả 9 góc PVT (`Setup/Hold/Cap/Slew/FO = 0`).
- [ ] Đã mở `openroad -gui` xem đủ 4 mốc `.odb`, chạy 4 lệnh Tcl kiểm tra path & clock skew, và mở `klayout` xem GDS thật.
- [ ] Đã đọc đủ 5 report sign-off và (khuyến nghị) chạy xong Mini-lab 7A thấy tận mắt sự khác biệt khi thiếu `RSZ_CORNERS` & `EXTRA_EXCLUDED_CELLS`.

### Mini-Quiz (Trả lời nhanh khi báo xong G7):
1. Trong `config.json`, tại sao ta cấm `sky130_fd_sc_hd__clkdlybuf*` nhưng **không** cấm `dlygate4sd3_1`?
2. Tại sao sau bước `46-openroad-detailedrouting`, kết quả kiểm tra timing ở `57-openroad-stapostpnr` lại chính xác hơn hẳn bước `45-stamidpnr` và `12-staprepnr`? *(Gợi ý: bước `56` ngay trước bước `57` làm gì?)*
3. Trên KLayout GUI, nếu thấy một đoạn dây nằm trên layer `met5` bên trong vùng core `161×111.52 µm²`, điều gì sẽ xảy ra ở cổng G9?

> **Khi xong G7**, nhắn **"xong G7"** kèm câu trả lời Mini-Quiz, rồi mở tiếp **[G8_HANDS_ON_PLAYBOOK.md](./G8_HANDS_ON_PLAYBOOK.md)**!
