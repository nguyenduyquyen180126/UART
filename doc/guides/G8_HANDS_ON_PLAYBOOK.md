# Cẩm nang Thực hành Cổng G8 — Post-P&R Formal EQY & Full-Timing SDF GLS (Questa GUI Zoom `ps`)

> **Vị trí trong Full-Flow:** Tiếp nối **G7 (GDSII & Post-P&R Netlist `tt_um_hust_apb_uart.nl.v`)** → trước **G9 (TT Precheck & Tapeout Lock)**  
> **Thư mục làm việc cô lập:** `$WORK/g8_post_pnr/`  
> **File chuẩn đối chiếu:** Slide 18 & 19 ([`Slide-UART-APB-PPA-Opt-V2-2026-11-26.html`](../specs/Slide-UART-APB-PPA-Opt-V2-2026-11-26.html))

---

## 1. Bản đồ Cổng G8 & Mục tiêu Năng lực

```mermaid
flowchart TB
    NL["Post-P&R Netlist (G7 của bạn)<br/>tt_um_hust_apb_uart.nl.v<br/>(đã chèn CTS clkbuf, Hold dlygate, Diode)"]
    SDF["3 tệp ký sinh RC thật (G7 của bạn)<br/>nom_tt_025C_1v80.sdf<br/>max_ss_100C_1v60.sdf · min_ff_n40C_1v95.sdf"]

    NL -->|"1. Post-P&R EQY (RTL ↔ nl.v)<br/>splitnets + iopadmap -bits"| EQY8["127/127 partitions PASS<br/>Chứng minh toán học 0 sai bit sau CTS/Resizer"]
    NL -->|"2. Grep tìm đúng 5 FF CDC tầng 1"| CDC["Tìm 5 tên instance của<br/>clk_pipe[0], cs_n_pipe[0], mosi_pipe[0],<br/>rx_sync1, cts_n_sync1"]
    NL & SDF -->|"3. Questa GUI (KHÔNG +define+FUNCTIONAL)<br/>Mini-Lab 8A: chạy max_ss CHƯA tắt CDC"| LAB8["Bắt tận mắt lỗi $setup tại clk_pipe[0]<br/>Zoom picosecond (262 ps) trên Wave GUI!"]
    NL & SDF & CDC -->|"4. Questa GUI / Batch: tcheck_set OFF đúng 5 FF CDC<br/>153/158 FF đồng bộ giữ full timing check"| PASS8["6/6 Chip-Level SDF PASS<br/>tb_tt_tapeout (728/728) + tb_max_baud (137/137 @ 1.5625 Mbps)<br/>0 Sync Timing Errors trên cả 3 góc PVT!"]
```

### Tại sao đã PASS G7 (STA 9 góc sạch 0) mà vẫn PHẢI làm G8?
1. **Post-P&R EQY:** Trong G7, OpenROAD đã biến đổi cấu trúc mạch cực mạnh (chèn 63 `clkbuf`, nhân bản cổng giảm fanout, chèn `dlygate4sd3_1` sửa hold, chèn `diode` chống antenna, tách bus `[7:0]` thành từng bit đơn). Ta cần chứng minh toán học rằng toàn bộ biến đổi vật lý đó **không làm sai lệch 1 bit chức năng nào** so với RTL!
2. **Full-Timing SDF GLS (KHÔNG dùng `+define+FUNCTIONAL`):**
   - Ở **G4**, ta dùng `+define+FUNCTIONAL "+define+UNIT_DELAY=#1"` → mọi cổng trễ giả `1 ns`, không kiểm tra `$setup`/`$hold` thật.
   - Ở **G8**, ta **bỏ hẳn `+define+FUNCTIONAL`** và nạp **3 file `.sdf`** (Standard Delay Format) trích xuất từ hình học dây đồng + tụ điện thật sau Detailed Route của chính bạn ở G7. Mỗi cổng, mỗi đoạn dây có độ trễ thực tế tới **1 picosecond (`-t 1ps`)**, và mọi Flip-Flop bật toàn bộ bộ kiểm tra `$setup`, `$hold`, `$recovery`, `$removal`, `$width`!

---

## 2. Bước 8.1 — Post-P&R Formal Equivalence (`EQY`) Toàn Chip `tt_um_hust_apb_uart`

### 2.1 Tại sao file `.eqy` của G8 khác G6 ở 2 lệnh `splitnets` và `iopadmap -bits`?
- Ở G6 (`apb_uart`), bus giữ nguyên dạng vector (`tx_data[7:0]`), chỉ cần cô lập mỗi cổng 1-bit `tx_done_status`.
- Ở G8 (`tt_um_hust_apb_uart.nl.v`), OpenROAD viết lại mọi dây nội bộ thành net đơn (ví dụ `\uart_top.u_apb_uart.u_tx_uart.u_baud_gen.cnt[0]`), còn ngõ ra chip là vector `uo_out[7:0]` (trong đó `uo_out[3]` là `tx_done_status`).
- Vì vậy trong file mẫu [`tt_um_hust_apb_uart_pnr.eqy`](../../build/eqy_post_pnr_v2/tt_um_hust_apb_uart_pnr.eqy) thêm đúng 2 lệnh ở cả `[gold]` và `[gate]`:
  - **`splitnets`**: tách mọi bus thành từng dây 1-bit đồng nhất giữa Gold và Gate để bắt cặp `gold-match` chuẩn xác.
  - **`iopadmap -bits -outpad $_BUF_ A:Y o:uo_out`**: chèn buffer cô lập cho từng bit `uo_out[0..7]` (tránh lỗi cutpoint giả giống Mini-Lab 6A).

### 2.2 Tạo file `.eqy` trỏ vào netlist G7 của bạn & chạy kiểm chứng
```bash
export REPO_ROOT="/home/vietanh/Downloads/code/UART/UART"
export WORK="$REPO_ROOT/build/my_flow_v2"
export SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"

mkdir -p "$WORK/g8_post_pnr/questa_sdf"
cd "$WORK/g8_post_pnr"

export MY_NL="$WORK/tinytapeout_practice/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v"
export MY_SDF_DIR="$WORK/tinytapeout_practice/runs/wokwi/final/sdf"

# Kiểm tra đầu vào nối tiếp từ G6 (formal_pdk.v) và G7 (netlist + 3 file .sdf của bạn):
ls -lh "$WORK/g6_sta_lec/formal_pdk.v" "$MY_NL" \
  "$MY_SDF_DIR/nom_tt_025C_1v80/tt_um_hust_apb_uart__nom_tt_025C_1v80.sdf" \
  "$MY_SDF_DIR/max_ss_100C_1v60/tt_um_hust_apb_uart__max_ss_100C_1v60.sdf" \
  "$MY_SDF_DIR/min_ff_n40C_1v95/tt_um_hust_apb_uart__min_ff_n40C_1v95.sdf"

# Tạo bản .eqy từ mẫu chuẩn, trỏ vào src/*.v và netlist .nl.v vừa harden của chính bạn
sed -e "s|/home/vietanh/Downloads/code/UART/UART/tinytapeout_g7/src/\*.v|$WORK/tinytapeout_practice/src/*.v|g" \
    -e "s|/home/vietanh/Downloads/code/UART/UART/build/g4_g6_v2/formal_pdk.v|$WORK/g6_sta_lec/formal_pdk.v|g" \
    -e "s|/home/vietanh/Downloads/code/UART/UART/tinytapeout_g7/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v|$MY_NL|g" \
    "$REPO_ROOT/build/eqy_post_pnr_v2/tt_um_hust_apb_uart_pnr.eqy" > "$WORK/g8_post_pnr/my_tt_pnr.eqy"

# Lưu ý nhỏ: nếu tên FF trong lần harden mới của bạn khớp kiến trúc V2, toàn bộ 127 partitions sẽ chạy PASS ~10 giây!
eqy -f "$WORK/g8_post_pnr/my_tt_pnr.eqy" | tee "$WORK/g8_post_pnr/eqy_tt_pnr.log"
```

**Kết quả kỳ vọng:** `Successfully proved designs equivalent` (`DONE (PASS, rc=0)`).

---

## 3. Bước 8.2 — Tìm Đúng Tên 5 Cell FF CDC Tầng 1 Trong Netlist Của Bạn

> [!WARNING]
> **Không được đoán mò tên instance `_1271_`, `_1268_`!** Mỗi lần Yosys/OpenROAD chạy lại, số thứ tự instance tự sinh có thể thay đổi nếu cấu hình thay đổi. Ta phải tra ngược từ **tên dây ngõ ra `Q`** (vốn luôn giữ nguyên ý nghĩa từ RTL)!

```bash
cd "$WORK/g8_post_pnr"
grep -B 4 -E "\.Q\(\\\\uart_top\..*(clk_pipe\[0\]|cs_n_pipe\[0\]|mosi_pipe\[0\]|rx_sync1|cts_n_sync1)" "$MY_NL"
```

**Giải thích lệnh:**
- Tìm 5 dây ngõ ra `.Q(\uart_top.u_spi_apb.clk_pipe[0])`, `cs_n_pipe[0]`, `mosi_pipe[0]`, `rx_sync1`, `cts_n_sync1` trong file `$MY_NL`, đồng thời in kèm 4 dòng phía trên (`-B 4`) để lộ ra tên cell instance (ví dụ `_1271_`, `_1268_`, `_1266_`, `_1265_`, `_1249_`).

Hãy tự động lưu danh sách 5 tên cell đó vào file `my_cdc_insts.txt` để kiểm tra lại:
```bash
grep -B 4 -E "\.Q\(\\\\uart_top\..*(clk_pipe\[0\]|cs_n_pipe\[0\]|mosi_pipe\[0\]|rx_sync1|cts_n_sync1)" "$MY_NL" \
  | awk '/sky130_fd_sc_hd__/{print $2}' | tee "$WORK/g8_post_pnr/my_cdc_insts.txt"
```
*(Đếm đúng **5 dòng** tên instance!)*

---

## 4. Giải phẫu 2 File Testbench Black-Box Có Sẵn (`tb_tt_tapeout.v` & `tb_max_baud.v`)

- **[`tb/tb_tt_tapeout.v`](../../tb/tb_tt_tapeout.v):** Giao tiếp **100% qua 24 chân ngoài của chip** (`ui_in`, `uo_out`, `uio_*`, `clk=25MHz`, `rst_n`, `ena`) bằng khung SPI 56-bit Mode 0 (`SPI_HALF = 220 ns` ≈ `2.27 MHz`). Kiểm tra pinout, reset mặc định `BAUD=0x900D`, lỗi APB E1–E5, đủ **24 định dạng UART**, tốc độ `9.6k` → `921.6k`, sai số đồng hồ `±2.0%`, `CTS_N/RTS_N`, `IRQ`, `soft_rst` khi `rx=0`. Tổng cộng **728 checks**.
- **[`tb/tb_max_baud.v`](../../tb/tb_max_baud.v):** Testbench black-box chứng minh trần toán học **`1,562,500 bps` @ `25 MHz`** (`BAUD = 16'h0001` → `16 pclk/bit = 640.00 ns/bit`), gồm 6 testcase: E5 chặn `0x0000`/`0xF000`, đo `1,280 ns` cho 2 bit trên dây `tx`, loopback 8 byte back-to-back, ma trận định dạng ở 1.56M, siêu tốc phân số `0x8001` (`1.041 Mbps`), và dung sai `±2.0%` ngay tại `1.5625 Mbps`. Tổng cộng **137 checks**.

---

## 5. Mini-Lab 8A Trên Questa GUI — Tận Mắt Bắt Lỗi `$setup` Tại CDC `clk_pipe[0]` & Zoom `ps`!

### Bước 8.3 — Mở Questa GUI & Biên dịch Full-Timing Sky130 (KHÔNG `+define+FUNCTIONAL`)

```bash
cd "$WORK/g8_post_pnr/questa_sdf"
vsim &
```

Trong cửa sổ **Transcript** của Questa GUI, dán 3 lệnh sau để biên dịch & tối ưu `tb_tt_tapeout`:

```tcl
# 1. Tạo thư viện work trong sandbox G8
vlib work

# 2. Biên dịch Sky130 ở CHẾ ĐỘ FULL-TIMING (KHÔNG có +define+FUNCTIONAL hay UNIT_DELAY!)
#    + Netlist Post-P&R G7 của bạn + 2 testbench black-box
vlog -work work \
  /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v \
  /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v \
  /home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/tinytapeout_practice/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v \
  /home/vietanh/Downloads/code/UART/UART/tb/tb_tt_tapeout.v \
  /home/vietanh/Downloads/code/UART/UART/tb/tb_max_baud.v

# 3. Tối ưu với +acc cho GUI (tắt 2685,2718 vì cell clkload/conb_1 cố tình để hở 1 chân trong netlist OpenROAD)
vopt +acc -suppress 2685,2718 -work work tb_tt_tapeout -o tb_tt_opt
```

### Bước 8.4 — [MINI-LAB 8A] Cố tình chạy góc chậm `max_ss` KHÔNG tắt CDC check!
Dán lệnh nạp mô phỏng có gắn file **`max_ss_100C_1v60.sdf`** vào **Transcript** của Questa GUI:

```tcl
vsim -t 1ps -lib work \
  -sdfmax "/tb_tt_tapeout/dut=/home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/tinytapeout_practice/runs/wokwi/final/sdf/max_ss_100C_1v60/tt_um_hust_apb_uart__max_ss_100C_1v60.sdf" \
  tb_tt_opt

add wave sim:/tb_tt_tapeout/clk sim:/tb_tt_tapeout/spi_sclk sim:/tb_tt_tapeout/spi_cs_n sim:/tb_tt_tapeout/uart_tx sim:/tb_tt_tapeout/spi_miso
add wave -divider "CDC TANG 1 (BI $setup VA CHUYEN X!)"
add wave {/tb_tt_tapeout/dut/\uart_top.u_spi_apb.clk_pipe[0] }
add wave {/tb_tt_tapeout/dut/\uart_top.u_spi_apb.clk_pipe[1] }

onfinish stop
run -all
```

**Bảng giải thích tham số cực quan trọng của `vsim`:**
- **`-t 1ps`**: Đặt độ phân giải thời gian mô phỏng xuống **1 picosecond** (`10⁻¹² s`) — bắt buộc vì file `.sdf` Sky130 lưu độ trễ và cửa sổ `$setup`/`$hold` theo đơn vị `ns` có 3–4 chữ số thập phân (tức từng `ps`).
- **`-sdfmax "/tb_tt_tapeout/dut=..."`**: Gắn bộ trễ lớn nhất (`max_ss_100C_1v60.sdf`) vào đúng instance `dut` bên trong `tb_tt_tapeout`. *(Tương tự: `-sdftyp` cho `nom_tt`, `-sdfmin` cho `min_ff`.)*

**Những gì bạn sẽ tận mắt chứng kiến trong Transcript & Wave GUI:**
1. Tại `t = 0`: xuất hiện một số cảnh báo `Warning: (vsim-3616) ... Bad $setuphold constraints: 366 ps and -500 ps`. Đây là đặc tính bình thường của bảng timing âm trong Sky130 (giá trị âm bị kẹp về 0), **không phải lỗi**.
2. Tại **`t ≈ 5,692,301,021 ps`** (trong TC3, sau bước UART sai lệch `-2%`): **NỔ `** Error: ... $setup( negedge D:..., posedge CLK:... )`** lặp lại mỗi `440 ns` trên đúng cell **`_1271_` (`clk_pipe[0]`)**!
3. Nhấn tab **Wave**, dùng `wave zoom range 5692298ns 5692305ns` (hoặc click thẳng dòng báo lỗi thời gian trong Transcript để nhảy tới):
   - Bạn sẽ thấy cạnh **`spi_sclk`** bất đồng bộ từ ngoài chip rơi sát vào trước cạnh lên **`clk`** đúng **`~262 ps`**, làm Verilog UDP của Sky130 ném **`X` (đỏ)** vào `clk_pipe[0]` và làm testbench fail!
   - **Đây là lý do tại sao trong công nghiệp KHÔNG BAO GIỜ dùng `+notimingchecks`** (tắt mù toàn chip sẽ giấu cả lỗi thật ở 153 FF đồng bộ!), mà dùng lệnh phẫu thuật **`tcheck_set OFF` chỉ cho đúng 5 FF CDC tầng 1** đã đăng ký trong `constraints.sdc`!

### Bước 8.5 — Phẫu thuật `tcheck_set OFF` đúng 5 FF CDC & Chạy đủ 6/6 Chip-level SDF GLS

Thử chạy ngay trên Questa GUI — đoạn Tcl dưới đây **tự đọc chính xác 5 tên instance từ file `my_cdc_insts.txt`** bạn vừa `grep` ở Bước 8.2 (không đoán cứng tên `_1271_`, bảo đảm luôn khớp với bản G7 của chính bạn!):

```tcl
quit -sim
vsim -t 1ps -lib work \
  -sdfmax "/tb_tt_tapeout/dut=/home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/tinytapeout_practice/runs/wokwi/final/sdf/max_ss_100C_1v60/tt_um_hust_apb_uart__max_ss_100C_1v60.sdf" \
  tb_tt_opt

# Tự đọc danh sách 5 FF CDC tầng 1 từ my_cdc_insts.txt và tắt timing check phẫu thuật:
set fp [open "/home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/g8_post_pnr/my_cdc_insts.txt" r]
foreach id [split [string trim [read $fp]] "\n"] {
  puts "Disabling timing check on CDC stage-1 FF: /tb_tt_tapeout/dut/$id"
  tcheck_set "/tb_tt_tapeout/dut/$id" OFF
}
close $fp

onfinish stop
run -all
```
→ Lần này **`728/728 PASS, 0 errors`** sạch bóng!

Sau đó, chạy thêm **`tb_max_baud`** trên GUI (để zoom tận mắt đo chu kỳ 2 bit `= 1,280 ns` tức **`640.00 ns/bit = 1.5625 Mbps`** có cả trễ dây thật!) hoặc quét trọn **6/6 lần chạy (2 testbench × 3 góc PVT `nom_tt` / `max_ss` / `min_ff`)** trong terminal Linux:

```bash
cd "$WORK/g8_post_pnr/questa_sdf"

# Tối ưu thêm tb_max_baud nếu chưa vopt ở trên
vopt +acc -suppress 2685,2718 -work work tb_max_baud -o tb_max_opt

# Đọc danh sách 5 CDC FF bạn vừa tìm được ở Bước 8.2
readarray -t CDC_IDS < "$WORK/g8_post_pnr/my_cdc_insts.txt"

for tb in tb_tt_tapeout tb_max_baud; do
  opt=$([ "$tb" = "tb_tt_tapeout" ] && echo "tb_tt_opt" || echo "tb_max_opt")
  for corner_flag in \
    "nom_tt_025C_1v80:-sdftyp" \
    "max_ss_100C_1v60:-sdfmax" \
    "min_ff_n40C_1v95:-sdfmin"; do
    corner="${corner_flag%%:*}"
    flag="${corner_flag##*:}"
    sdf="$WORK/tinytapeout_practice/runs/wokwi/final/sdf/$corner/tt_um_hust_apb_uart__${corner}.sdf"
    tcheck_do=""
    for id in "${CDC_IDS[@]}"; do
      tcheck_do+="tcheck_set /$tb/dut/$id OFF; "
    done
    echo "=== Running $tb @ $corner ($flag) ==="
    vsim -c -quiet -t 1ps -lib work "$opt" "$flag" "/$tb/dut=$sdf" \
      -do "${tcheck_do}run -all; quit -f" > "${tb}_${corner}.log" 2>&1
    grep -E "PASS|FAIL|Summary" "${tb}_${corner}.log" | tail -n 3
    echo "Sync timing errors: $(grep -cE '^# \*\* Error:' "${tb}_${corner}.log" || true)"
  done
done
```

**Giải thích lệnh vòng lặp Bash:**
- `readarray -t CDC_IDS < ...`: nạp 5 tên instance CDC từ file `my_cdc_insts.txt` vào mảng Bash (không bị cứng tên nếu bạn có bản G7 mới).
- `${corner_flag%%:*}` / `${corner_flag##*:}`: tách cặp `tên_góc:cờ_sdf` (`nom_tt` ↔ `-sdftyp`, `max_ss` ↔ `-sdfmax`, `min_ff` ↔ `-sdfmin`).
- `grep -cE '^# \*\* Error:'`: kiểm toán chính xác các lỗi timing thật trên **153/158 FF đồng bộ + CDC tầng 2**, tách biệt khỏi warning `vsim-3616` lúc `t=0`.

**Kết quả kỳ vọng 6/6:**
- `tb_tt_tapeout` (`nom_tt`, `max_ss`, `min_ff`): **3/3 PASS (`728/728` checks, `Sync timing errors: 0`)**.
- `tb_max_baud` (`nom_tt`, `max_ss`, `min_ff`): **3/3 PASS (`137/137` checks @ `1.5625 Mbps`, `Sync timing errors: 0`)**.

---

## 6. Checklist Nghiệm thu Cổng G8 & Mini-Quiz Tự kiểm tra

- [ ] Post-P&R EQY `my_tt_pnr.eqy`: **`DONE (PASS, rc=0)`**.
- [ ] Tự `grep` ra đúng 5 tên instance CDC tầng 1 từ `$MY_NL`.
- [ ] Mini-lab 8A trên Questa GUI: nhìn tận mắt lỗi `$setup` tại `clk_pipe[0]` ở góc `max_ss` khi chưa tắt `tcheck_set`.
- [ ] Chạy đủ **6/6 Chip-Level SDF GLS** (`tb_tt_tapeout` + `tb_max_baud` × 3 góc): **0 lỗi chức năng, 0 Sync Timing Errors**.

### Mini-Quiz (Trả lời nhanh khi báo xong G8):
1. Tại sao ở G8 lại phải biên dịch **không** có `+define+FUNCTIONAL` và chạy với `-t 1ps` thay vì `#1 ns` như G4?
2. Tại sao dùng `+notimingchecks` trên toàn chip là điều tối kỵ trong sign-off công nghiệp, còn `tcheck_set OFF` trên 5 FF CDC tầng 1 lại hợp lệ — và tại sao **tầng 2 (`clk_pipe[1]`, `rx_sync2`)** tuyệt đối **không được** tắt check?
3. Tại sao `tb_max_baud.v` chạy được nguyên xi ở cả RTL (Icarus G2) lẫn Netlist Post-P&R (Questa SDF G8) mà không cần sửa 1 dòng code?

> **Khi xong G8**, nhắn **"xong G8"** kèm câu trả lời Mini-Quiz, rồi ta bước vào chặng về đích **[G9_HANDS_ON_PLAYBOOK.md](./G9_HANDS_ON_PLAYBOOK.md)**!
