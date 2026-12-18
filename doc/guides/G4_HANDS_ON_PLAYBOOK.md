# Phiếu Thực hành Cầm tay — Bước 0 & Cổng G4 (Synthesis Yosys + Questa GUI GLS)

> **Nguyên tắc vàng:** Bạn **tự gõ/dán từng khối lệnh** vào terminal & GUI trên máy của bạn; mình **không sửa bất kỳ file nào trong repo** để giữ nguyên vẹn 100% bản Golden V2. Xong mỗi phần nhỏ (`0`, `4.1`, `4.2`, `4.3`, `4.4`), bạn chỉ cần báo **"xong 4.x"** (hoặc dán lỗi/ảnh màn hình nếu vướng), mình sẽ đọc trực tiếp file log trong `build/my_flow_v2/g4_synth_gls/` để kiểm tra và giải thích cùng bạn.

---

## Bước 0 — Mở Terminal, Vào Môi trường Nix & Tạo Sandbox `build/my_flow_v2/`

### 0.1 Mở terminal và kích hoạt bộ công cụ ASIC LibreLane (Nix shell)
Mở 1 cửa sổ terminal Linux (có X11 `DISPLAY=:1` để mở được cửa sổ GUI), chạy:

```bash
cd /home/vietanh/Downloads/code/UART/UART
nix develop /home/vietanh/tools/librelane-3.1.0.dev4
```

*(Đợi vài giây tới khi dấu nhắc terminal đổi sang môi trường devshell.)*

### 0.2 Đặt biến môi trường trỏ tới các file PDK & Questa có sẵn
Trong chính cửa sổ Nix shell vừa mở, dán khối lệnh sau:

```bash
export REPO_ROOT="/home/vietanh/Downloads/code/UART/UART"
export WORK="$REPO_ROOT/build/my_flow_v2"
export SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export LIB_TT="$SKY130_HD/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
export LIB_SS="$SKY130_HD/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
export LIB_FF="$SKY130_HD/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"
```

### 0.3 Khởi tạo thư mục sandbox riêng (0% ảnh hưởng bản Golden)
```bash
mkdir -p "$WORK"/{g4_synth_gls/questa_gls,g5_dft_lab,g6_sta_lec,g7_pnr,g8_post_pnr,g9_signoff}

# Tạo bản sao độc lập tinytapeout_practice cho G7–G9 sau này
# Lưu ý: dùng cp -L cho src/ để giải symlink rtl/*.v thành bản copy độc lập, không đụng rtl/ gốc
mkdir -p "$WORK/tinytapeout_practice/src" "$WORK/tinytapeout_practice/docs" "$WORK/tinytapeout_practice/scripts"
cp "$REPO_ROOT/tinytapeout_g7/info.yaml" "$WORK/tinytapeout_practice/"
cp -L "$REPO_ROOT/tinytapeout_g7/src/"*.v "$WORK/tinytapeout_practice/src/"
cp "$REPO_ROOT/tinytapeout_g7/src/config.json" "$WORK/tinytapeout_practice/src/"
cp -r "$REPO_ROOT/tinytapeout_g7/docs/"* "$WORK/tinytapeout_practice/docs/"
cp -r "$REPO_ROOT/tinytapeout_g7/scripts/"* "$WORK/tinytapeout_practice/scripts/"
cp -r "$REPO_ROOT/tinytapeout_g7/tt" "$WORK/tinytapeout_practice/tt"

# Kiểm tra nhanh mọi tool sẵn sàng
which yosys sta openroad eqy sby klayout magic netgen dot vsim vlog vopt
ls -lh "$LIB_TT" "$SKY130_HD/verilog/primitives.v" "$SKY130_HD/verilog/sky130_fd_sc_hd.v"
```

**Kết quả kỳ vọng Bước 0:** Tất cả 12 lệnh đều in ra đường dẫn hợp lệ, 3 file Sky130 tồn tại, và `git status` không có thay đổi nào ở thư mục Golden (`build/` đã được `.gitignore` quản lý).

---

## Phần 4.1 — Tổng hợp Logic (Yosys) Từng Lệnh Thủ công & Soi Schematic SVG

> **Mục tiêu hiểu:** Biết chính xác **6 bước cốt lõi** mà Yosys biến RTL Verilog thành lưới cổng vật lý Sky130 (`read_verilog` → `synth` → `dfflibmap` → `abc` → `hilomap` → `insbuf`/`write_verilog`), và hiểu tại sao cần sinh **2 netlist** ở G4:
> - `top_uart_sky130.v` *(có `insbuf`)* → dùng để đối chiếu diện tích Slide 11 (`11,123.17 µm²`, `158` FFs) và đưa sang **G6 Pre-Layout STA**.
> - `apb_uart_sky130.v` *(không `insbuf`, sạch cho mô phỏng & Formal)* → dùng cho **G4 Questa Gate-Level 20/20** và **G6 Pre-Layout EQY**.

### Bước 4.1a — Chạy Yosys chế độ tương tác (`yosys>` prompt) cho `apb_uart`
Thay vì chạy mù bằng script `.sh`, hãy tự mở shell tương tác của Yosys và gõ từng lệnh để nhìn tận mắt log sau mỗi bước:

```bash
cd "$WORK/g4_synth_gls"
yosys
```

Khi hiện dấu nhắc `yosys>`, bạn gõ (hoặc dán) **từng dòng một** để quan sát:

```tcl
# 1. Nạp 12 file RTL sẵn có của lõi apb_uart (không nạp spi2apb/top_uart/avalon2apb)
read_verilog /home/vietanh/Downloads/code/UART/UART/rtl/apb_regs.v /home/vietanh/Downloads/code/UART/UART/rtl/apb_uart.v /home/vietanh/Downloads/code/UART/UART/rtl/bit_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/rx_baud_gen.v /home/vietanh/Downloads/code/UART/UART/rtl/rx_controller.v /home/vietanh/Downloads/code/UART/UART/rtl/rx_uart.v /home/vietanh/Downloads/code/UART/UART/rtl/tick_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_baud_gen.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_bit_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_controller.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_tick_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_uart.v

# 2. Tổng hợp ở mức Generic + Giữ phân cấp (CHƯA flatten) để xem diện tích từng module (Mini-Lab 4A!)
synth -top apb_uart

# 3. Ánh xạ Flip-Flop sang các cell DFF của thư viện Sky130A HD
dfflibmap -liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# 4. Ánh xạ logic tổ hợp bằng công cụ ABC (cấm dùng cell low-power lpflow)
abc -liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib -dont_use *lpflow*

# 5. Thay hằng 1'b1 / 1'b0 thành cell vật lý conb_1 (tie-high / tie-low)
hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO

# 6. [MINI-LAB 4A] Xem diện tích PHÂN CẤP từng module con (nhìn tx_baud_gen, tx_uart, rx_uart, apb_regs!)
stat -liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# 7. [TRỰC QUAN GUI] Xuất sơ đồ cổng Sky130 thật của khối tx_baud_gen ra SVG để mở xem hình!
show -format svg -prefix tx_baud_gen_sky130 tx_baud_gen

# 8. Reset bộ nhớ Yosys và chạy bản tổng hợp làm phẳng (flatten) sạch chuẩn G4
#    (khớp đúng từng con số 6,114.61 µm² của báo cáo V2!)
design -reset
read_verilog /home/vietanh/Downloads/code/UART/UART/rtl/apb_regs.v /home/vietanh/Downloads/code/UART/UART/rtl/apb_uart.v /home/vietanh/Downloads/code/UART/UART/rtl/bit_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/rx_baud_gen.v /home/vietanh/Downloads/code/UART/UART/rtl/rx_controller.v /home/vietanh/Downloads/code/UART/UART/rtl/rx_uart.v /home/vietanh/Downloads/code/UART/UART/rtl/tick_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_baud_gen.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_bit_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_controller.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_tick_cnt.v /home/vietanh/Downloads/code/UART/UART/rtl/tx_uart.v
synth -top apb_uart -flatten
check -assert
dfflibmap -liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
abc -liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib -dont_use *lpflow*
hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
stat -liberty /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib

# 9. Ghi file netlist Sky130 cho apb_uart
write_verilog -noattr apb_uart_sky130.v
exit
```

### Mở hình Schematic SVG vừa sinh bằng trình duyệt (GUI)
```bash
xdg-open "$WORK/g4_synth_gls/tx_baud_gen_sky130.svg" &
```
**Quan sát trên hình SVG:** Tìm các khối `sky130_fd_sc_hd__dfxtp_1` (bạn sẽ thấy **không có chân `RESET_B`**!) và thấy `carry_q` nối thẳng vào cổng `XOR` sinh `baud_tick` chứ không đi qua bộ cộng 4-bit (Đòn 4 của Slide 8!).

### Bước 4.1b — Tổng hợp `top_uart` (tương đương `synth.sh` nhưng lưu vào sandbox của bạn)
```bash
cd "$WORK/g4_synth_gls"
yosys -p "
  read_verilog $REPO_ROOT/rtl/*.v;
  synth -top top_uart -flatten;
  check -assert;
  dfflibmap -liberty $LIB_TT;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  hilomap -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO;
  insbuf -buf sky130_fd_sc_hd__buf_1 A X;
  stat -liberty $LIB_TT;
  write_verilog -noattr top_uart_sky130.v
" | tee yosys_top_uart.log
```

**Con số đối chiếu tự kiểm tra Phần 4.1:**
- `apb_uart_sky130.v`: diện tích xấp xỉ **`6,114.61 µm²`**, đúng **`118` FFs** (`50 dfrtp_1 + 10 dfstp_1 + 43 dfxtp_1 + 15 edfxtp_1`), **`0` latch**.
- `top_uart_sky130.v`: diện tích **`11,123.17 µm²`** (giống hệt Slide 11!), đúng **`158` FFs** (`58 dfrtp_1 + 13 dfstp_1 + 51 dfxtp_1 + 36 edfxtp_1`), **`0` latch**.

---

## Phần 4.2 — Giải phẫu Netlist Sky130 Bằng Mắt (Soi 2 Loại Flip-Flop)

Chạy nhanh 2 lệnh `grep` để thấy rõ bằng chứng Đòn 6 (Slide 7) ngay trong file netlist bạn vừa tự tổng hợp:

```bash
# Đếm các loại Flip-Flop có trong top_uart_sky130.v
grep -oE "sky130_fd_sc_hd__e?df[a-z0-9_]+" "$WORK/g4_synth_gls/top_uart_sky130.v" | sort | uniq -c

# Soi trực tiếp 1 FF CÓ async reset (dfrtp_1) và 1 FF KHÔNG async reset (dfxtp_1) trong apb_uart_sky130.v
grep -n -A 5 "sky130_fd_sc_hd__dfrtp_1" "$WORK/g4_synth_gls/apb_uart_sky130.v" | head -n 14
echo "---"
grep -n -A 4 "sky130_fd_sc_hd__dfxtp_1" "$WORK/g4_synth_gls/apb_uart_sky130.v" | head -n 12
```

**Điểm cần nhận ra:**
- `dfrtp_1` (`\u_rx_uart.rx_controller_inst.state`) có chân **`.RESET_B(presetn)`** → khi `presetn=0`, ngõ ra `Q` lập tức về `0`.
- `dfxtp_1` (`\u_rx_uart.bit_cnt_inst.bit_cnt`, `\u_rx_uart.tick_cnt_inst.tick_cnt`, `u_tx_uart.u_baud_gen.cnt`, ...) **KHÔNG có chân `RESET_B`** → khi vừa cấp nguồn (`t=0`), trong mô phỏng 4-trạng-thái giá trị của nó là **`X` (đỏ)**! Đây là lý do bắt buộc phải kiểm chứng ở Phần 4.3!

---

## Phần 4.3 — Mở Questa GUI (`vsim`) Chạy Gate-Level Functional & Mini-Lab Soi `X`-Safety

### Bước 4.3a — Mở cửa sổ Questa GUI từ thư mục sandbox
```bash
cd "$WORK/g4_synth_gls/questa_gls"
echo 2 > sim.status
vsim &
```

*(Một cửa sổ **Questa Altera Starter Edition GUI** sẽ mở lên. Quan sát cửa sổ **Transcript** ở phía dưới cùng của giao diện Questa.)*

### Bước 4.3b — Nạp file sẵn có bằng 3 lệnh gọn trong cửa sổ **Transcript** của Questa GUI
*(Ghi chú menu GUI tương ứng: `vlib` = menu `File → New → Library...`; `vlog` = menu `Compile → Compile...`; `vopt/vsim` = menu `Simulate → Start Simulation...`.)*

Dán lần lượt 4 dòng sau vào ô **Transcript** của Questa GUI:

```tcl
# 1. Tạo thư viện làm việc work ngay trong sandbox
vlib work

# 2. Biên dịch 2 file mô hình cell Sky130 thật + netlist apb_uart bạn vừa tự tổng hợp
#    (Dùng +define+FUNCTIONAL và UNIT_DELAY=#1 vì ở G4 chưa có file ký sinh SDF của G7!)
vlog -work work +define+FUNCTIONAL "+define+UNIT_DELAY=#1" \
  /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v \
  /home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v \
  /home/vietanh/Downloads/code/UART/UART/build/my_flow_v2/g4_synth_gls/apb_uart_sky130.v

# 3. Biên dịch 12 file SystemVerilog testbench công khai sẵn có (files.f)
#    (Biên dịch tách riêng để `default_nettype none trong tb không đụng cell Sky130;
#     cd tạm sang public-tests vì files.f dùng đường dẫn tương đối tb/*.sv rồi quay lại ngay)
set GLS_DIR [pwd]
cd /home/vietanh/Downloads/code/UART/UART/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests
vlog -sv -mfcu -work "$GLS_DIR/work" -f files.f
cd "$GLS_DIR"
```

### Bước 4.3c — Tối ưu & Nạp bài test đầu tiên (`P3.1` — phát/thu UART) vào Questa GUI
Gõ tiếp trong **Transcript** của Questa GUI:

```tcl
# Tối ưu với +acc để mở full quyền xem mọi dây/gate/schematic trong GUI
# (-suppress 2685,2718,2732: 2685/2718 cho 3 cổng status mở rộng không nối vào tb_top; 2732 cho tham số CLK_FREQ đã bị Yosys tối ưu hằng)
vopt +acc -suppress 2685,2718,2732 -work work tb_top -o tb_top_gui_opt

# Khởi động mô phỏng bài test P3.1 (phát & thu UART thực tế) trên GUI
vsim -suppress 2685,2718,2732 -lib work tb_top_gui_opt +TEST=P3.1 +SEED=1
```

### Bước 4.3d — [MINI-LAB 4B TRÊN QUESTA GUI] Thao tác chuột để tận mắt nhìn `dfxtp_1` (X đỏ) vs `dfrtp_1` (0 xanh)
Lúc này cây thiết kế (cửa sổ **Instance / Sim** bên trái) đã hiện `tb_top` → `dut`. Bạn dùng **chuột trên GUI**:

1. **Mở cửa sổ Wave:** Trên thanh menu chọn `View → Wave` (hoặc bấm tab Wave nếu đã mở).
2. **Thêm tín hiệu giao diện ngoài vào Wave:** Click vào `tb_top` → ở bảng **Objects** giữ `Ctrl` chọn `pclk`, click sang `dut` chọn `presetn`, `psel`, `penable`, `pwrite`, `paddr`, `pwdata`, `prdata`, `pslverr`, `tx`, `rx`, `rts_n`, `irq` → **Chuột phải → Add Wave**.
3. **Thêm 2 cặp FF đối chứng bên trong netlist Sky130** (có thể tìm trong bảng Objects của `dut` hoặc gõ nhanh 2 dòng vào Transcript cho đỡ kéo tìm giữa 1,000 dây):
   ```tcl
   add wave -divider "FF CO ASYNC RESET (dfrtp_1)"
   add wave {/tb_top/dut/\u_rx_uart.rx_controller_inst.state }
   add wave {/tb_top/dut/\u_tx_uart.controller.state }
   add wave -divider "FF KHONG ASYNC RESET (dfxtp_1 - X-Safety Lab)"
   add wave {/tb_top/dut/\u_rx_uart.bit_cnt_inst.bit_cnt }
   add wave {/tb_top/dut/\u_rx_uart.tick_cnt_inst.tick_cnt }
   add wave {/tb_top/dut/\u_tx_uart.u_baud_gen.cnt }
   ```
4. **Bấm chạy trên GUI:** Gõ `onfinish stop` trong Transcript (để kết thúc test không đóng mất cửa sổ), rồi bấm nút **Run -All** (biểu tượng hình tờ giấy có mũi tên xanh trên toolbar, hoặc gõ `run -all`).
5. **Soi trên cửa sổ Wave (dùng chuột + kính lúp Zoom):**
   - Kiểm tra dòng kết quả trong Transcript: phải hiện **`PASS P3.1 checks=20598 errors=0`**!
   - Bấm **Zoom Full** (`F`), sau đó zoom sát vào vùng khởi động **`t = 0 ns .. 500 ns`**:
     - Quan sát đường `presetn = 0`: `state` (`dfrtp_1`) xanh ngay lập tức (`000`), còn `u_tx_uart.u_baud_gen.cnt` (`dfxtp_1`) đang **đỏ `xxx`**!
     - Di chuyển con trỏ chuột sang cạnh lên `pclk` đầu tiên: thấy `u_tx_uart.u_baud_gen.cnt` lập tức chuyển từ **đỏ `xxx` → xanh `00d`** (`div_int=13`) nhờ nạp đồng bộ `if (clr_baud)`!
     - Nhìn toàn bộ các chân ra `tx`, `rts_n`, `prdata`, `irq`: **tuyệt đối 0 vệt đỏ `X`**!
6. **Thử mở Schematic / Dataflow ngay trên Questa GUI:**
   - Chuột phải vào tín hiệu `tx` trên Wave → chọn **`Add to → Dataflow`** (hoặc `View → Schematic`) để thấy tận mắt cổng Sky130 thật (`sky130_fd_sc_hd__...`) đang lái chân `tx`!

*(Khi xem xong, bạn có thể gõ `quit -sim` trong Transcript để kết thúc phiên GUI hoặc thử chạy tiếp `+TEST=P7.1` nếu thích.)*

---

## Phần 4.4 — Chạy Trọn bộ 20/20 Public Tests (Batch) & Chốt Nghiệm thu G4

Sau khi đã thông thạo trên Questa GUI với `P3.1`, ta dùng đúng thư viện `work` bạn vừa biên dịch để quét sạch toàn bộ **20/20 bài public tests** (`P1.1` → `P7.1`, chạy hết chỉ mất ~10 giây!) trong terminal Nix shell:

```bash
cd "$WORK/g4_synth_gls/questa_gls"
SUITE_FILE="$REPO_ROOT/apb-uart-sinh-vien_2026-11-19/apb-uart-sinh-vien/public-tests/suites/public.txt"
: > gls_20_results.txt

for t in $(cat "$SUITE_FILE"); do
  mkdir -p "run_$t"
  echo 2 > "run_$t/sim.status"
  (cd "run_$t" && vsim -c -quiet -suppress 2685,2718,2732 -lib ../work tb_top_gui_opt \
    +TEST=$t +SEED=1 -l transcript \
    -do "onfinish stop; run -all; quit -code [exec cat sim.status]" > sim.log 2>&1)
  rc=$?
  line=$(grep -E "PASS $t|FAIL $t" "run_$t/sim.log" | tail -n 1 | sed 's/^# //')
  echo "$t rc=$rc $line" | tee -a gls_20_results.txt
done

echo "=== TONG KET G4 ==="
grep -c "rc=0 PASS" gls_20_results.txt
```

**Kết quả bắt buộc để PASS Cổng G4:** Dòng cuối in ra **`20`** (`20/20 PASS`, riêng `P7.1` đạt `checks=327595 errors=0`).

---

## Phần 4.5 — Đầu ra Bàn giao & Mini-Quiz Tự Kiểm tra Trước Khi Chuyển Sang G5 → G6

**Sản phẩm bạn vừa tạo ở G4 sẽ được nối thẳng vào các cổng sau:**
- **`$WORK/g4_synth_gls/apb_uart_sky130.v`** → làm đầu vào cho **Mini-Lab G5 (Scan-DFF)** và **G6 (Formal LEC `EQY`)**.
- **`$WORK/g4_synth_gls/top_uart_sky130.v`** → làm đầu vào cho **G6 (Pre-Layout OpenSTA 3 Corner `ss/tt/ff`)**.

Sau khi hoàn thành G4 (`20/20 PASS`), hãy thử tự trả lời 3 câu ngắn này:
1. Tại sao trong Bước 4.1 diện tích `top_uart` (`11,123 µm²`) lại lớn hơn nhiều so với `apb_uart` (`6,114 µm²`) và lớn hơn cả diện tích synth của LibreLane trên slide (`7,342 µm²`)? *(Gợi ý: có 2 lý do — `spi2apb` và lệnh `insbuf`!)*
2. Tại sao ở G4 khi biên dịch Sky130 trên Questa phải truyền `+define+FUNCTIONAL "+define+UNIT_DELAY=#1"`, và điều gì sẽ khác khi ta sang G8?
3. Trên cửa sổ Wave Questa, tại sao thanh ghi `u_rx_uart.bit_cnt_inst.bit_cnt` lúc `t = 0` có màu đỏ `X` nhưng lại không làm hỏng bất kỳ bài test nào trong 20/20 bài?

> **Tiếp nối liền mạch:** Sau khi chốt xong G4, bạn mở tiếp **[G5_HANDS_ON_PLAYBOOK.md](./G5_HANDS_ON_PLAYBOOK.md)** (DFT & Scan-DFF Mini-Lab trên chính `apb_uart_sky130.v` bạn vừa tạo), rồi đi thẳng sang **[G6_HANDS_ON_PLAYBOOK.md](./G6_HANDS_ON_PLAYBOOK.md)**!
