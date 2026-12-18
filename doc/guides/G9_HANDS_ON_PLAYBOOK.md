# Cẩm nang Thực hành Cổng G9 — Đóng gói Shuttle, Precheck `17/17`, KLayout Sign-Off & Khóa SHA-256

> **Vị trí trong Full-Flow:** Cổng cuối cùng (tiếp nối **G8 Post-P&R Sign-Off**) — Đóng gói bản thiết kế sẵn sàng gửi xưởng đúc!  
> **Thư mục làm việc cô lập:** `$WORK/tinytapeout_practice/` & `$WORK/g9_signoff/`  
> **File chuẩn đối chiếu:** Slide 20, 21, 22 ([`Slide-UART-APB-PPA-Opt-V2-2026-11-26.html`](../specs/Slide-UART-APB-PPA-Opt-V2-2026-11-26.html))

---

## 1. Bản đồ Cổng G9 & Mục tiêu Năng lực

```mermaid
flowchart LR
    G7["Sản phẩm vật lý từ G7<br/>tinytapeout_practice/runs/wokwi/final/<br/>(.gds, .lef, .v, .spef)"]
    G8["Chứng nhận Sign-Off từ G8<br/>EQY Post-P&R PASS + 6/6 SDF PASS<br/>(0 Sync Timing Errors)"]
    G7 & G8 -->|"1. tt_tool.py --check-docs<br/>& --create-tt-submission"| SUB["tt_submission/<br/>(.gds, .oas, .lef, .v, 3 .spef, stats/)"]
    SUB -->|"2. precheck.py --tech sky130A<br/>(PDK_ROOT = $SKY130_VER)"| PRE["14 bước / 17 kiểm tra xưởng đúc<br/>Precheck passed! 🎉"]
    SUB -->|"3. KLayout GUI (sky130A.lyp)"| KL["Soi GDS lần cuối:<br/>Đo 161×111.52 µm² · Pin · 0 met5"]
    SUB -->|"4. Kiểm toán sha256sum & git status"| LOCK["Khóa Code Freeze 22/22 SHA-256<br/>& Xác nhận bản Golden nguyên vẹn 100%"]
```

### Sau khi xong G9, bạn nắm vững 3 quy trình bàn giao thực tế ở doanh nghiệp/foundry:
1. Cách đóng gói chuẩn Shuttle (**Tiny Tapeout `tt_submission/`** — không gửi thừa cả thư mục `runs/` nặng hàng chục MB).
2. Phân biệt rạch ròi **DRC của OpenROAD/LibreLane (G7)** với **17 phép kiểm tra tích hợp Shuttle (`precheck.py` ở G9)** — và sự khác nhau của `PDK_ROOT` giữa hai bước!
3. Quy trình **Source & Artifact Lock (SHA-256 Manifest)** để chứng minh mã nguồn gửi xưởng khớp từng byte với bản đã kiểm chứng G1–G8.

---

## 2. Bước 9.1 — Kiểm tra Tài liệu & Đóng gói `tt_submission/`

Mở terminal Nix shell (đang có `magic`, `klayout`, `yosys`) và thêm `build/tt_venv/bin` vào `PATH`:

```bash
export REPO_ROOT="/home/vietanh/Downloads/code/UART/UART"
export WORK="$REPO_ROOT/build/my_flow_v2"
export SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export PATH="$PATH:$REPO_ROOT/build/tt_venv/bin"

mkdir -p "$WORK/g9_signoff"
# 0. Kiểm tra cổng G7 & G8 đã hoàn tất trước khi đóng gói Tapeout:
ls -lh "$WORK/tinytapeout_practice/runs/wokwi/final/gds/tt_um_hust_apb_uart.gds" \
       "$WORK/g8_post_pnr/eqy_tt_pnr.log" \
       "$WORK/g8_post_pnr/questa_sdf/tb_max_baud_max_ss_100C_1v60.log"
grep -E "DONE \(PASS" "$WORK/g8_post_pnr/eqy_tt_pnr.log"

cd "$WORK/tinytapeout_practice"

# 1. Kiểm tra tài liệu dự án Tiny Tapeout (info.yaml + docs/info.md)
"$REPO_ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --project-dir . --check-docs

# 2. Đóng gói các file chuẩn nộp shuttle vào tinytapeout_practice/tt_submission/
"$REPO_ROOT/build/tt_venv/bin/python" ./tt/tt_tool.py --pdk sky130A --create-tt-submission

# 3. Xem danh sách & dung lượng gói nộp vừa sinh ra
ls -lh tt_submission/ tt_submission/stats/
```

**Giải thích ruột thư mục `tt_submission/` vừa tạo:**
- `tt_um_hust_apb_uart.gds` & `.oas` (OASIS nén): file mặt nạ vật lý đúc chip.
- `tt_um_hust_apb_uart.lef`: khung vỏ ngoài + tọa độ các chân I/O & nguồn (để hệ thống ghép chip tổng của Tiny Tapeout đặt khối của bạn vào chip lớn mà không cần mở ruột GDS).
- `tt_um_hust_apb_uart.v`: netlist Verilog sau P&R phục vụ mô phỏng ghép chip cấp hệ thống.
- `nom/`, `min/`, `max/` `.spef`: tệp trích xuất RC dây đồng để ghép timing mức top-chip.
- `stats/synthesis-stats.txt`, `resolved.json`, `commit_id.json`, `pdk.json`: dấu vết truy xuất nguồn gốc phiên bản công cụ & PDK.

---

## 3. Bước 9.2 — Chạy Độc lập Tiny Tapeout Precheck (`17/17 ✅`)

> [!IMPORTANT]
> **Nhắc lại bẫy `PDK_ROOT` kinh điển (đã phân tích trong `DEBUG_GATES_PRE_G7`):**
> - Ở **G7 (`tt_tool.py --harden`)**, LibreLane nhận gốc Ciel `/home/vietanh/.ciel`.
> - Ở **G9 (`precheck.py`)**, script ghép đường dẫn cứng `$PDK_ROOT/sky130A/libs.tech/klayout/tech/sky130A.lyp`, nên bạn **BẮT BUỘC** đặt **`PDK_ROOT="$SKY130_VER"`** (thư mục version cụ thể)!

```bash
cd "$WORK/tinytapeout_practice/tt/precheck"

PDK_ROOT="$SKY130_VER" "$REPO_ROOT/build/tt_venv/bin/python" precheck.py \
  --gds "$WORK/tinytapeout_practice/tt_submission/tt_um_hust_apb_uart.gds" \
  --tech sky130A | tee "$WORK/g9_signoff/my_precheck.log"

# Đọc bảng báo cáo kết quả 17 check do precheck vừa sinh ra trong sandbox của bạn:
cat "$WORK/tinytapeout_practice/tt/precheck/reports/results.md"
```

### Giải mã 17 phép kiểm tra bên trong `precheck.py` (Không chạy mù!):

| Nhóm kiểm tra | Các check cụ thể | Ý nghĩa thực tế |
|---|---|---|
| **1. Hình học xưởng đúc** | `Magic DRC` · `KLayout FEOL` · `KLayout BEOL` · `KLayout Checks` | Kiểm tra chéo bằng **2 bộ luật độc lập (Magic + KLayout)** từ lớp dưới đất (FEOL: giếng, active, poly, `li1`) lên tới kim loại (BEOL: `met1..met4`, via). |
| **2. Lưới & Hình học sạch** | `KLayout offgrid` · `KLayout zero area` · `Pin label overlapping drawing` | Cấm mọi đỉnh đa giác lệch lưới sản xuất `5 nm` (tránh gãy mặt nạ quang khắc); cấm hình diện tích `0`; kiểm tra nhãn tên chân nằm đúng trên kim loại chân đó. |
| **3. N-Well / Implant** | `urpm/nwell` · `hvtp/nwell` · `lvtn/nwell` | Kiểm tra bao bọc và khoảng cách giữa giếng N-well với các lớp cấy tạp chất ngưỡng điện áp. |
| **4. Tích hợp Shuttle TT** | `Pin check` · `Boundary check` · `Power pin check` · `Layer check` · `Cell name check` · `Analog pin check` | Đúng kích thước tile `1×1`, đúng vị trí chân với `tt_block_1x1_pg.def`, chân `VPWR`/`VGND` hợp lệ, **cấm tuyệt đối `met5`** (`72/20`, `72/16`, `72/5`) để không đè lưới nguồn shuttle! |
| **5. Verilog & Tài liệu** | `Yosys Verilog syntax` · `check-docs` | Nạp thử `tt_submission/*.v` vào `yowasp-yosys` để chắc chắn netlist nộp không lỗi cú pháp. |

**Kết quả kỳ vọng:** Dòng cuối của `my_precheck.log` hiện **`INFO: Precheck passed for .../tt_um_hust_apb_uart.gds! 🎉`** và `results.md` xanh **17/17 ✅**.

---

## 4. Bước 9.3 — KLayout GUI Final Sign-Off Inspection (Kiểm tra Mắt Kỹ Sư Trước Tapeout)

Đừng chỉ tin chữ `PASS` trên terminal — trước khi ký gửi xưởng đúc, kỹ sư nào cũng mở chính file `.gds` trong gói nộp `tt_submission/` lên KLayout GUI soi lần chót:

```bash
klayout -l "$SKY130_VER/sky130A/libs.tech/klayout/tech/sky130A.lyp" \
  "$WORK/tinytapeout_practice/tt_submission/tt_um_hust_apb_uart.gds" &
```

**Checklist 4 thao tác kiểm toán trực tiếp trên KLayout GUI:**
1. **Đo kích thước Die bằng thước (`Ruler`):** Bấm phím **`R`**, đo cạnh ngang dưới cùng và cạnh dọc bên trái của `prBoundary` → kiểm tra khớp **`161.00 µm × 111.52 µm`**.
2. **Kiểm tra cấm `met5`:** Ở bảng **Layers** bên phải, cuộn tìm `met5.drawing (72/20)`, nháy đúp bật riêng nó và ẩn các lớp khác (hoặc chọn `Select Top Cell` → `Edit → Layout → Layer Statistics` / nhìn trực quan) → **trắng tinh, 0 hình vẽ `met5`**!
3. **Soi Pinout & Nhãn:** Bật riêng các lớp `.pin` và `.label` (`met2.pin`, `met3.pin`, `met4.pin`...) để thấy hàng chân `ui_in[0..7]`, `uo_out[0..7]`, `uio_*`, `clk`, `rst_n`, `ena`, `VPWR`, `VGND` nằm ngay ngắn trên biên chip.
4. **Zoom sâu vào 1 standard cell & via:** Cuộn chuột phóng to hết cỡ vào 1 vùng bất kỳ để nhìn thấy từng transistor (`poly` cắt `diff`), tiếp điểm `licon`/`li1`, và các `via1/via2/via3` nối tầng kim loại.

---

## 5. Bước 9.4 — Kiểm toán Khóa Nguồn SHA-256 (`run_manifest.json`) & Tính Nguyên vẹn Golden

Chạy đoạn Python ngắn này để kiểm tra **22/22 tệp** của bản Golden V2 (`tinytapeout_g7/run_manifest.json`) vẫn nguyên vẹn **0 sai khác** sau toàn bộ hành trình tự thực hành của bạn từ G4 → G9:

```bash
cd "$REPO_ROOT"
python3 -c '
import json, hashlib
m = json.load(open("tinytapeout_g7/run_manifest.json"))
d = m["rtl_and_config_sha256"]
bad = 0
for p, expected in d.items():
    got = hashlib.sha256(open(p, "rb").read()).hexdigest()
    ok = (got == expected)
    if not ok:
        print("MISMATCH:", p)
        bad += 1
print(f"Golden SHA-256 Audit: {len(d) - bad}/{len(d)} files MATCH!")
'

# Kiểm tra thêm nội dung thực tế giữa RTL gốc và bản trong sandbox của bạn không bị sửa nhầm
diff -rq rtl/ "$WORK/tinytapeout_practice/src/" | grep -v "Only in" || echo "RTL match 100%!"
```

**Ý nghĩa:** Trong môi trường doanh nghiệp, file `run_manifest.json` chính là **chữ ký đóng băng (Code Freeze)**: bất kỳ ai sửa dù chỉ 1 dấu chấm phẩy trong `rtl/*.v` hay `config.json`, hàm băm SHA-256 sẽ đổi lập tức và bị hệ thống phát hiện ngay trước ngày tapeout!

---

## 6. Checklist Nghiệm thu Toàn bộ Full-Flow (G4 → G9) & Mini-Quiz Chốt Hạ

- [ ] `tt_tool.py --check-docs` & `--create-tt-submission` tạo đủ gói `tt_submission/` trong `tinytapeout_practice/`.
- [ ] `precheck.py --tech sky130A`: **17/17 ✅ (`Precheck passed!`)**.
- [ ] Đã mở `klayout` kiểm tra kích thước `161×111.52 µm²`, pinout và xác nhận 0 `met5`.
- [ ] `Golden SHA-256 Audit`: **`22/22 files MATCH!`** — toàn bộ bản Golden nguyên vẹn 100%.

### Mini-Quiz Chốt Hạ (Tổng hợp Tư duy Kỹ sư Full-Flow):
1. Nếu ở G7 bước `64-magic-drc` và `65-klayout-drc` đều đã báo `0` lỗi rồi, tại sao sang G9 vẫn còn cần chạy `precheck.py`? *(G9 kiểm tra thêm những gì mà G7 không kiểm tra?)*
2. Khi một người bạn cùng nhóm vô tình thêm 1 dòng comment vào `rtl/tx_uart.v` sau khi đã chạy xong G7–G8, điều gì sẽ xảy ra khi kiểm tra `run_manifest.json`, và theo kỷ luật tapeout anh ta có được phép giữ nguyên GDS cũ để nộp không?
3. Hãy tự tóm tắt bằng 3 câu ngắn gọn chuỗi nhân quả xuyên suốt **G4 → G5 → G6 → G7 → G8 → G9** trên thiết kế `tt_um_hust_apb_uart` V2 của bạn!

> **Xin chúc mừng!** Khi bạn tự tay hoàn tất tới bước này, bạn đã đi trọn vẹn toàn bộ quy trình thiết kế vi mạch ASIC số hiện đại từ RTL đến GDSII Sign-Off — tương đương quy chuẩn làm việc thực tế tại các công ty thiết kế chip!
