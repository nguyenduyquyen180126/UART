# Cẩm nang Thực hành Cổng G6 — Pre-Layout STA (3 Corner) & Formal LEC (EQY + SBY Miter)

> **Vị trí trong Full-Flow:** Tiếp nối **G4 (`top_uart_sky130.v` & `apb_uart_sky130.v`)** → trước **G7 (Physical Design LibreLane 1×1)**  
> **Thư mục làm việc cô lập:** `$WORK/g6_sta_lec/`  
> **File chuẩn đối chiếu:** Slide 12 & 13 ([`Slide-UART-APB-PPA-Opt-V2-2026-11-26.html`](../specs/Slide-UART-APB-PPA-Opt-V2-2026-11-26.html))

---

## 1. Bản đồ Cổng G6 & Mục tiêu Năng lực

```mermaid
flowchart TB
    subgraph STA["Nhánh 1 · Pre-Layout STA 3 Corner (OpenSTA)"]
        IN1["top_uart_sky130.v (từ G4)<br/>+ constraints.sdc + sta.tcl<br/>+ 3 góc Liberty (ss / tt / ff)"] -->|"sta -no_init -no_splash -exit"| LOG1["sta_ss.log · sta_tt.log · sta_ff.log<br/>WNS=0, TNS=0 · R2R Arrival 5.744 ns (ss)"]
    end
    subgraph LEC["Nhánh 2 · Chứng minh Toán học Formal LEC (EQY & SBY)"]
        IN2["rtl/*.v (Gold) ↔ apb_uart_sky130.v (Gate)<br/>+ formal_pdk.v + apb_uart_sky130.eqy"] -->|"eqy (SAT + ABC PDR)"| EQY_OK["eqy_ok: PASS (~2–11s)<br/>100% tương đương toán học"]
        IN2 -->|"Mini-Lab 6A: Xóa dòng iopadmap"| EQY_ERR["eqy_fail: sinh trace.vcd"]
        EQY_ERR -->|"gtkwave (GUI)"| GTK["GTKWave GUI: Tận mắt soi<br/>lỗi cutpoint giả tại tx_done_status"]
        IN3["spi2apb V1 ↔ V2 + miter.sv<br/>+ spi2apb_v1_v2.sby"] -->|"sby (abc bmc3, depth=80)"| SBY_OK["SBY Miter: DONE PASS (0 phản ví dụ)<br/>Dịch pha 1 pclk vẫn khớp 100%"]
    end
```

### Tại sao G6 bắt buộc phải làm trước khi chạy Layout G7?
- **Nếu G4 chỉ chứng minh được mạch chạy đúng trên 20 bài test mẫu**, thì:
  1. **Pre-Layout STA (`sta`)** kiểm tra toàn bộ **mọi đường dẫn timing** có chạy kịp chu kỳ `40 ns` (`25 MHz`) ở cả 3 điều kiện nhiệt độ/điện áp khắc nghiệt nhất hay không (chậm nhất `SS 1.60V 100°C`, điển hình `TT 1.80V 25°C`, nhanh nhất `FF 1.95V -40°C`). Nếu ngay ở đây (khi còn chưa có điện trở/điện dung dây đồng!) mà Setup đã âm thì đừng mang sang G7 — phải sửa RTL ngay!
  2. **Formal LEC (`eqy` + `sby`)** chứng minh **toán học tuyệt đối (100% không gian trạng thái, không phụ thuộc vector test)** rằng netlist sau tổng hợp khớp 100% với RTL gốc, và `spi2apb` V2 (bỏ `apb_start`, co `data_sr` 32→16b) tương đương với V1!

---

## 2. Giải phẫu 2 File Ràng buộc & Kịch bản STA Có Sẵn (Đọc Hiểu Trước Khi Nạp)

> [!IMPORTANT]
> Ở bước này bạn **không cần gõ lại** `constraints.sdc` hay `sta.tcl`, nhưng bắt buộc phải hiểu từng dòng bên trong chúng trước khi nạp vào OpenSTA!

### 2.1 Bên trong [`constraints.sdc`](../../constraints.sdc) có gì?

| Dòng / Lệnh SDC | Giải thích ý nghĩa kỹ thuật | Tại sao chọn con số này? |
|---|---|---|
| `set clk_period 40.0`<br>`create_clock -name pclk -period $clk_period [get_ports pclk]` | Khai báo xung nhịp chính tên `pclk` gắn vào cổng `pclk`, chu kỳ **`40.0 ns`** (= **`25 MHz`**). | Đúng chuẩn tần số xung Tiny Tapeout (`clock_hz: 25000000` trong `info.yaml`). |
| `set_clock_uncertainty -setup 0.50 [all_clocks]`<br>`set_clock_uncertainty -hold 0.10 [all_clocks]` | Trừ hao dự phòng lệch xung nhịp (**jitter + skew dự kiến trước CTS**): trừ `0.50 ns` cho kiểm tra Setup và `0.10 ns` cho kiểm tra Hold. | Trước G7 chưa có cây Clock Tree thật nên phải giả định trước độ lệch xung nhịp. |
| `set t_ext [expr {0.2 * $clk_period}]` (`= 8.0 ns`)<br>`set_input_delay -max 8.0 / -min 0.0`<br>`set_output_delay -max 8.0 / -min 0.0` | Mô hình hóa mạch bên ngoài chip: tín hiệu ngoài có thể tới trễ tối đa `8.0 ns` (hoặc nhanh nhất `0.0 ns`), và chân ra phải xuất sớm hơn cạnh sau ít nhất `8.0 ns`. | Ràng buộc cả 2 biên `-max 8.0` và `-min 0.0` để tránh bẫy hold cổng vào (sau này thấy rõ ở G8!). |
| `set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X $in_ports`<br>`set_load 0.01 [all_outputs]` | Giả định chân vào được lái bởi lực của cell `buf_2`, và mỗi chân ra phải gánh tụ tải ngoài `0.01 pF` (`10 fF`). | Để OpenSTA tính được độ dốc sóng (**slew**) và thời gian trễ thực tế tại các cổng I/O. |
| `set_false_path -from [get_ports presetn]` | Bỏ qua kiểm tra Setup/Hold từ chân reset bất đồng bộ `presetn`. | Reset bất đồng bộ không có quan hệ pha đồng bộ với cạnh clock (nhưng lưu ý Hold/Recovery). |
| **`proc sync_stage_d_pin`** + **5 lệnh `set_false_path`** ở dòng 27–68 | Hàm Tcl tự truy tìm từ tên mạng `Q` của **đúng 5 FF đồng bộ CDC tầng 1** (`clk_pipe[0]`, `mosi_pipe[0]`, `cs_n_pipe[0]`, `rx_sync1`, `cts_n_sync1`) để lấy chân **`D`** tương ứng, rồi miễn trừ đường từ cổng ngoài tới đúng 5 chân `D` đó. | Các chân `spi_sclk`, `spi_mosi`, `spi_cs_n`, `rx`, `cts_n` đến từ ngoài chip **bất đồng bộ** với `pclk`, chắc chắn có thể vi phạm setup/hold ở tầng FF #1 (chịu metastability), **nhưng tầng 1 → tầng 2 và đường tổ hợp `spi_cs_n → spi_miso` vẫn bị kiểm tra gắt gao 100%!** Dùng hàm tra theo tên net `Q` giúp không bị lệ thuộc tên cell ngẫu nhiên như `_3854_` do Yosys đặt. |

### 2.2 Bên trong [`sta.tcl`](../../sta.tcl) có gì?

```tcl
read_liberty $::env(LIB_FILE)     # 1. Nạp thư viện đặc tính thời gian (.lib) của 1 góc PVT
read_verilog $::env(NETLIST_FILE) # 2. Nạp file netlist Sky130 cần kiểm tra (top_uart_sky130.v)
link_design  $::env(TOP_MODULE)   # 3. Ghép toàn bộ mạch theo module đỉnh top_uart
read_sdc constraints.sdc          # 4. Áp luật thời gian trong constraints.sdc
check_setup -verbose              # 5. Tự kiểm tra xem có FF nào thiếu clock hay cổng thiếu ràng buộc không
report_checks -path_delay max ... # 6. In Top 5 đường chậm nhất toàn chip (Setup = max delay)
report_checks -path_delay min ... # 7. In Top 5 đường nhanh nhất toàn chip (Hold = min delay)
report_checks ... -from [all_registers -clock_pins] -to [all_registers -data_pins] # 8. Lọc RIÊNG đường FF→FF nội bộ (R2R) để tính Fmax thực của lõi!
report_wns / report_tns / report_worst_slack # 9. Chốt chỉ số WNS, TNS, Worst Slack
```

---

## 3. Thực hành Nhánh 1 — Chạy OpenSTA 3 Corner (`ss`, `tt`, `ff`) & Giải phẫu Báo cáo

### Bước 6.1 — Chuẩn bị môi trường, kiểm tra đầu vào từ G4 & chạy OpenSTA cho cả 3 góc PVT

> **Kiểm tra cầu nối G4 → G6:** Khối dưới đặt lại toàn bộ biến môi trường (an toàn kể cả khi bạn mở terminal mới sang ngày hôm sau) và kiểm tra chắc chắn 2 netlist bạn tự tạo ở G4 đã sẵn sàng.

```bash
# Nếu mở terminal mới, nhớ chạy trước:
#   cd /home/vietanh/Downloads/code/UART/UART && nix develop /home/vietanh/tools/librelane-3.1.0.dev4
export REPO_ROOT="/home/vietanh/Downloads/code/UART/UART"
export WORK="$REPO_ROOT/build/my_flow_v2"
export SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export LIB_TT="$SKY130_HD/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
export LIB_SS="$SKY130_HD/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
export LIB_FF="$SKY130_HD/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib"

mkdir -p "$WORK/g6_sta_lec"
# Xác nhận đầu vào từ G4 đã có đủ:
ls -lh "$WORK/g4_synth_gls/top_uart_sky130.v" "$WORK/g4_synth_gls/apb_uart_sky130.v"

cd "$WORK/g6_sta_lec"

# Sao chép file cấu hình gốc sang sandbox G6 để sta.tcl đọc cục bộ, không sửa file gốc
cp "$REPO_ROOT/constraints.sdc" "$WORK/g6_sta_lec/constraints.sdc"
cp "$REPO_ROOT/sta.tcl" "$WORK/g6_sta_lec/sta.tcl"

export TOP_MODULE="top_uart"
export NETLIST_FILE="$WORK/g4_synth_gls/top_uart_sky130.v"

# Chạy từng góc: SS (Slow-Slow 100C 1.60V), TT (Typical 25C 1.80V), FF (Fast-Fast -40C 1.95V)
for corner in ss tt ff; do
  case "$corner" in
    ss) export LIB_FILE="$LIB_SS" ;;
    tt) export LIB_FILE="$LIB_TT" ;;
    ff) export LIB_FILE="$LIB_FF" ;;
  esac
  echo "=== Dang chay OpenSTA corner: $corner ==="
  sta -no_init -no_splash -exit sta.tcl | tee "sta_${corner}.log"
done
```

**Bảng giải nghĩa các cờ của lệnh `sta`:**
- `-no_init`: không đọc file khởi tạo cá nhân (`.sta`) của máy, tránh lệch kết quả.
- `-no_splash`: ẩn banner chào mừng dài dòng cho log sạch sẽ.
- `-exit`: tự thoát sau khi chạy xong kịch bản `sta.tcl` (nếu bỏ `-exit`, bạn sẽ ở lại dấu nhắc `sta>` tương tác).
- `export LIB_FILE=...`, `NETLIST_FILE=...`, `TOP_MODULE=...`: các biến môi trường mà `sta.tcl` đọc thông qua cú pháp Tcl `$::env(...)`.

### Bước 6.2 — Tự đọc và kiểm tra kết quả 3 log STA

Chạy lệnh lọc tóm tắt, sau đó mở trực tiếp `sta_ss.log` trong VS Code (hoặc `less`) để đọc chi tiết 1 timing path:

```bash
cd "$WORK/g6_sta_lec"
for c in ss tt ff; do
  echo "=== CORNER: $c ==="
  grep -E "^(wns|tns|worst slack)" "sta_${c}.log"
done

echo "--- 5 CDC D PINS FOUND ---"
grep -A 6 "CDC first-stage D pins:" sta_ss.log

echo "--- WORST R2R SETUP PATH (SS) ---"
grep -n -A 32 "WORST PATHS THANH GHI -> THANH GHI (SETUP)" sta_ss.log | head -n 36
```

**Hướng dẫn đọc từng con số trong `sta_ss.log` như kỹ sư chuyên nghiệp:**
1. **`CDC first-stage D pins:`** Phải liệt kê đủ **5 chân `D`**, chứng tỏ `sync_stage_d_pin` không bỏ sót nhánh CDC nào.
2. **Tổng hợp toàn chip (`wns`, `tns`, `worst slack`):**
   - **SS (`1.60V, 100°C`):** Setup WS = **`+22.697 ns`**, Hold WS = **`+0.398 ns`**, `WNS = 0.000`, `TNS = 0.000`.
   - **TT (`1.80V, 25°C`):** Setup WS = **`+23.069 ns`**, Hold WS = **`+0.166 ns`**.
   - **FF (`1.95V, -40°C`):** Setup WS = **`+23.218 ns`**, Hold WS = **`+0.076 ns`**.
3. **Tại sao Overall Setup WS lại là `+22.697 ns` trong khi R2R Setup WS là `+33.472 ns`?**
   - Kiểm tra mục `BAO CAO SETUP (MAX DELAY)` trong `sta_ss.log`: đường chậm nhất toàn chip chính là đường **I/O combinational** `spi_cs_n → spi_miso` (bị cộng thêm `input_delay 8.0 ns` + `output_delay 8.0 ns` = mất sẵn `16.0 ns` bên ngoài!).
   - Còn đường nội bộ giữa 2 Flip-Flop (`R2R`) chỉ mất **`5.744 ns`** (`data arrival time` ở `ss`) + `setup_time` + `uncertainty 0.5 ns` → còn dư **`+33.472 ns`**!
   - **Công thức tự tính `Fmax_R2R`:**
     $$T_{\min} = T_{\text{clk}} - \text{WS}_{\text{R2R}} = 40.000 - 33.472 = 6.528\text{ ns} \implies F_{\max} = \frac{1000}{6.528} \approx \mathbf{153.2\text{ MHz}}$$
     *(Mức `5.744 ns` này chính là thành quả của Đòn 4 pre-register `{carry_q, acc_q}` và Đòn 5 tách `wr_en` trên Slide 8 & Slide 12!)*
4. **Cảnh báo đỏ trước khi sang G7:** Nhìn xuống log `sta_ff.log` phần `WORST PATHS THANH GHI -> THANH GHI (HOLD)`: Hold WS ở góc **FF (`-40°C, 1.95V`)** chỉ còn **`+0.104 ns`** (và Overall là `+0.076 ns`)! Đây là lý do tại sao G7 bắt buộc phải chạy multi-corner Hold Resizer (`dlygate4sd3_1`), nếu không chip sẽ chết Hold sau khi có Clock Tree Skew!

---

## 4. Thực hành Nhánh 2 — Formal LEC bằng `EQY` & Mini-Lab Cutpoint Trên GTKWave GUI

### Bước 6.3 — Giải phẫu file mẫu [`formal/apb_uart_sky130.eqy.in`](../../formal/apb_uart_sky130.eqy.in)

| Khối trong `.eqy` | Ý nghĩa từng dòng bên trong |
|---|---|
| **`[gold]`** | Đọc 12 file RTL gốc bằng `read_verilog -formal`, làm phẳng ở top `apb_uart` (`prep -top apb_uart -flatten`), và **chèn đệm ở chân ra `tx_done_status`** (`iopadmap -outpad $_BUF_ A:Y o:tx_done_status`). |
| **`[gate]`** | Đọc **`formal_pdk.v`** (mô hình logic hình thức sạch của các cell Sky130 — không chứa `#delay` hay UDP 4 trạng thái vốn làm bộ giải SAT không chạy được) + netlist **`apb_uart_sky130.v`** bạn tạo ở G4. |
| **`[match apb_uart]`** | Dùng `nodefault` + danh sách `gold-match` để bắt cặp 1-1 từng thanh ghi trạng thái bên Gold với tên thanh ghi tương ứng bên Gate (để chia bài toán khổng lồ 118 FF thành nhiều mảnh nhỏ độc lập chứng minh cực nhanh). |
| **`[script]` → `async2sync`** | Chuyển các async reset/set (`adff`) về dạng đồng bộ hình thức để thuật toán BMC/SAT xử lý gọn. |
| **`[strategy simple]`** | Dùng bộ giải **`sat`** với độ sâu `depth 10` — chứng minh cực nhanh (vài giây) các phân vùng tổ hợp và đồng bộ khớp từng chu kỳ. |
| **`[strategy pdr]`** | Fallback sang **`abc pdr`** (Property Directed Reachability) tối đa `180s` nếu có phân vùng nào `simple` chưa chốt được. |

### Bước 6.4 — Tạo `formal_pdk.v`, chạy `eqy` bản CHUẨN trên netlist G4 của bạn
```bash
cd "$WORK/g6_sta_lec"

# 1. Tạo bản mô hình Formal của Sky130 từ thư viện PDK (nếu trong build/g4_g6_v2 đã có sẵn formal_pdk.v, ta vẫn có thể dùng lại hoặc tự sinh bằng script có sẵn nếu có YosysHQ/eqy)
cp "$REPO_ROOT/build/g4_g6_v2/formal_pdk.v" "$WORK/g6_sta_lec/formal_pdk.v"

# 2. Điền 3 đường dẫn thật vào template formal/apb_uart_sky130.eqy.in bằng sed
sed -e "s|@ROOT@|$REPO_ROOT|g" \
    -e "s|@NETLIST@|$WORK/g4_synth_gls/apb_uart_sky130.v|g" \
    -e "s|@CELL_MODELS@|$WORK/g6_sta_lec/formal_pdk.v|g" \
    "$REPO_ROOT/formal/apb_uart_sky130.eqy.in" > "$WORK/g6_sta_lec/apb_uart_ok.eqy"

# 3. Chạy EQY chứng minh tương đương 100%
eqy -f "$WORK/g6_sta_lec/apb_uart_ok.eqy" | tee "$WORK/g6_sta_lec/eqy_ok.log"
```

**Giải thích cờ của lệnh `eqy`:**
- `-f` (force): nếu thư mục làm việc cùng tên (mặc định bỏ đuôi `.eqy`, tức `apb_uart_ok/`) đã tồn tại từ lần chạy trước thì xóa đi chạy lại sạch từ đầu.

**Kết quả kỳ vọng:** Toàn bộ phân vùng chứng minh xong chỉ trong **~2–11 giây**, kết thúc bằng **`Successfully proved designs equivalent`** và **`DONE (PASS, rc=0)`**!

---

### Bước 6.5 — [MINI-LAB 6A + GTKWAVE GUI] Tự Tay Gây Lỗi Cutpoint Giả & Soi Phản Ví Dụ!

Đây chính là bài học kinh điển ở **Slide 13** mà người làm Formal thực tế hay vấp nhất:

```bash
cd "$WORK/g6_sta_lec"

# Cố tình xóa bỏ 2 dòng "iopadmap -outpad $_BUF_ A:Y o:tx_done_status"
grep -v "iopadmap" apb_uart_ok.eqy > apb_uart_fail_cutpoint.eqy

# Chạy EQY để tận mắt chứng kiến 4 phân vùng báo lỗi giả!
eqy -f apb_uart_fail_cutpoint.eqy | tee eqy_fail.log || true

# Tìm các file sóng phản ví dụ (.vcd) mà SAT vừa sinh ra
find apb_uart_fail_cutpoint -name "trace.vcd"
```

**Bây giờ mở GTKWave GUI để "khám nghiệm hiện trường" phản ví dụ VCD:**
```bash
gtkwave apb_uart_fail_cutpoint/strategies/apb_uart.pslverr/simple/trace.vcd &
```

**Hướng dẫn thao tác trên GTKWave GUI:**
1. Ở khung **SST** bên trái, mở cây module (bấm vào dấu `+`), chọn module miter bên trong → bảng **Signals** bên dưới hiện ra các dây của **Gold** và **Gate** cùng các biến `__pi_...` (Primary Input / Cutpoint giả).
2. Chọn các tín hiệu sau rồi bấm nút **Append** (hoặc kéo thả vào vùng Wave):
   - Tín hiệu có chữ **`tx_done_status`** (`__pi_tx_done_status`)
   - Tín hiệu có chữ **`u_tx_uart.controller.state`**
   - Tín hiệu **`pslverr`** (đầu ra của Gold vs Gate)
3. Bấm phím **`Ctrl + Alt + F`** (hoặc biểu tượng **Zoom Fit**) để nhìn toàn bộ các chu kỳ ngắn trong trace.
4. **Điều kỳ diệu bạn sẽ tận mắt thấy:** Bộ giải SAT đã gán một tổ hợp **phi vật lý** vào 2 cutpoint độc lập: trạng thái FSM `state = 3'b000` (tức `tx_done = 1`), **nhưng đồng thời gán `__pi_tx_done_status = 0`**! Trong chip thật không bao giờ có chuyện `state == 0` mà `tx_done_status == 0` vì chúng nối dây trực tiếp với nhau — đó là lý do chỉ cần 1 dòng `iopadmap -outpad $_BUF_ A:Y o:tx_done_status` ở bản `apb_uart_ok.eqy` là cô lập sạch ngay!

*(Xem xong nhớ đóng GTKWave hoặc giữ nguyên, rồi chuyển sang Bước 6.6.)*

---

## 5. Thực hành Nhánh 3 — SBY Sequential Miter (`spi2apb` V1 ↔ V2)

### Bước 6.6 — Giải phẫu file [`miter.sv`](../../build/g4_g6_v2/spi_miter/miter.sv) & [`spi2apb_v1_v2.sby`](../../build/g4_g6_v2/spi_miter/spi2apb_v1_v2.sby)

**Tại sao phải dùng `sby` (SymbiYosys) chứ không dùng `eqy` cho `spi2apb`?**
- `eqy` mặc định so sánh 2 mạch khớp nhau **trên từng chu kỳ** và cùng danh sách thanh ghi (`gold-match`).
- Nhưng ở V2, `spi2apb` vừa **thu nhỏ `data_sr` từ 32 → 16 bit** (mất 16 FF), vừa **bỏ `apb_start`** nên phát giao dịch APB **sớm hơn V1 đúng 1 chu kỳ `pclk`**!
- Vì vậy, trong `miter.sv` ta đặt V1 (`u_v1`) và V2 (`u_v2`) chạy song song cùng 1 đầu vào SPI:
  - **`assume(...)`**: khóa ràng buộc giao thức thật theo spec (`presetn=0` ở chu kỳ 0; `sclk` giữ ổn định tối thiểu 2 chu kỳ `pclk` để bộ đồng bộ 2-FF bắt kịp; `pready=1`, `prdata[31:16]=0`).
  - **Dịch pha 1 chu kỳ:** tạo `v2_acc_d1`, `v2_pwrite_d1`, `v2_paddr_d1`, `v2_pstrb_d1`, `v2_pwdata_d1` để trễ giao dịch APB của V2 đi đúng 1 `pclk`.
  - **`assert(...)`**: khẳng định `v1_miso == v2_miso` ở **mọi chu kỳ** và mọi giao dịch APB (sau khi bù 1 chu kỳ) **trùng khớp 100%**!

### Bước 6.7 — Chạy SBY Bounded Model Checking (`depth = 80`)

> [!NOTE]
> **Cảnh báo thời gian chạy:** `depth = 80` mở 80 khung thời gian (~bọc trọn 1 giao dịch SPI 56-bit) cho bộ giải `abc bmc3`, mất khoảng **3.5 phút** (bản gốc mất `216 giây`). Trong lúc chờ không tưởng bị treo nhé — hoặc bạn có thể chạy thử `depth 20` (~5s) trước để thấy cách chạy, rồi nâng lên `80` cho đúng sign-off!

```bash
cd "$WORK/g6_sta_lec"
mkdir -p spi_miter
cp "$REPO_ROOT/build/g4_g6_v2/spi_miter/"{spi2apb_v1.v,spi2apb_v2.v,miter.sv,spi2apb_v1_v2.sby} spi_miter/

# Sửa đường dẫn trong file .sby trỏ tới thư mục sandbox của bạn
sed -i "s|build/g4_g6_v2/spi_miter/|$WORK/g6_sta_lec/spi_miter/|g" spi_miter/spi2apb_v1_v2.sby

# Chạy SBY (xuất kết quả vào spi_miter/sby_work)
sby -f spi_miter/spi2apb_v1_v2.sby -d spi_miter/sby_work | tee spi_miter/sby.log
```

**Giải thích file `.sby` & cờ lệnh:**
- `mode bmc`: Bounded Model Checking (chứng minh không có phản ví dụ nào trong 80 chu kỳ liên tiếp kể từ reset).
- `depth 80`: số chu kỳ xung nhịp tối đa được giải (bọc trọn khung SPI 56-bit ở tốc độ 2.5 MHz).
- `abc bmc3`: engine giải SAT tăng dần rất mạnh của Berkeley ABC.
- `-f` (force xóa thư mục cũ) và `-d spi_miter/sby_work` (chỉ định thư mục xuất).

**Kết quả kỳ vọng:** Dòng cuối của `sby.log` in ra **`DONE (PASS, rc=0)`** và `No output asserted in 80 frames`.

---

## 6. Checklist Nghiệm thu Cổng G6 & Mini-Quiz Tự kiểm tra

- [ ] OpenSTA 3 góc (`sta_ss.log`, `sta_tt.log`, `sta_ff.log`): `WNS = 0.000`, `TNS = 0.000`; `ss` R2R Arrival `5.744 ns` (WS `+33.472 ns`, `Fmax = 153.2 MHz`); đủ 5 CDC `D` pins.
- [ ] EQY `apb_uart_ok.eqy`: **`DONE (PASS, rc=0)`**.
- [ ] Mini-lab 6A: Tự chạy `apb_uart_fail_cutpoint.eqy` và mở `trace.vcd` trong **GTKWave GUI** nhìn rõ tổ hợp phi vật lý ở cutpoint `tx_done_status`.
- [ ] SBY Miter `spi2apb_v1_v2.sby`: **`DONE (PASS, rc=0)`** ở `depth 80`.

### Mini-Quiz (Trả lời nhanh khi báo xong G6):
1. Trong `sta_ss.log`, tại sao Overall Setup WS là `+22.697 ns` còn R2R Setup WS lại là `+33.472 ns` — `~10.8 ns` chênh lệch đó nằm ở đâu trong `constraints.sdc`?
2. Trong `sta_ff.log`, Hold WS của R2R chỉ còn `+0.104 ns`. Theo bạn, khi sang **G7 (có dây đồng thật + Clock Tree Skew)** thì con số `+0.104 ns` này có nguy cơ gì nếu không bật Hold Repair?
3. Vì sao ở `apb_uart_ok.eqy` chỉ cần thêm `iopadmap -outpad $_BUF_ A:Y o:tx_done_status` mà lại giữ nguyên `rx_done_status` và `parity_err_status`? *(Gợi ý: xem xem nội bộ `apb_regs` đọc 2 tín hiệu đó từ cổng ra hay từ FF nào?)*

> [!TIP]
> **Cầu nối G6 → G7 → G8 (Tại sao G7 lại chạy tổng hợp từ RTL chứ không lấy `top_uart_sky130.v` của G4?):**
> 1. **G4 & G6 là "cổng kiểm duyệt" (Gatekeeper) cho RTL lõi:** xác nhận 14 file RTL lõi sạch `X`, sạch timing 40 ns ở 3 góc PVT (`+33.47 ns` R2R) và tương đương toán học 100%.
> 2. **Bằng chứng G6 dẫn thẳng sang quyết định ở G7:** `sta_ff.log` cảnh báo Hold R2R chỉ còn **`+0.104 ns`** → chính là lý do ở G7 ta cấu hình `PL/GRT_RESIZER_HOLD_SLACK_MARGIN: 0.05` và bật `RSZ_CORNERS` cả 3 góc!
> 3. **File `formal_pdk.v` ở `$WORK/g6_sta_lec/formal_pdk.v`** sẽ được tái sử dụng trực tiếp ở **G8 Post-P&R EQY**.
> 4. Khi vào **G7**, ta bọc thêm lớp vỏ mỏng `tt_um_hust_apb_uart.v` (24 chân Tiny Tapeout 1×1) quanh đúng 14 file RTL vừa duyệt xong và để LibreLane tự chạy `06-yosys-synthesis` với `SYNTH_STRATEGY = "AREA 0"` + `EXTRA_EXCLUDED_CELLS` (không có `insbuf` của G4) để nén tối đa diện tích xuống `7,342 µm²` trước khi đặt cell & đi dây!

> **Khi xong G6**, nhắn **"xong G6"** kèm câu trả lời Mini-Quiz, rồi ta bước vào **trái tim của Backend** ở **[G7_HANDS_ON_PLAYBOOK.md](./G7_HANDS_ON_PLAYBOOK.md)**!
