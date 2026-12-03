# Cẩm nang Thực hành Cổng G5 — DFT (Design For Testability) & Scan-DFF Mini-Lab

> **Vị trí trong Full-Flow:** Tiếp nối **G4 (`20/20 PASS`)** → trước **G6 (STA & Formal LEC)**  
> **Thư mục làm việc cô lập:** `$WORK/g5_dft_lab/` *(chỉ thử nghiệm để hiểu bản chất, KHÔNG đưa vào luồng G7 silicon chính)*  
> **Quy chế trong đặc tả [`za.html`](../specs/za.html):** `G5 DFT` là hạng mục **cộng điểm tùy chọn** — bản V2 `tt_um_hust_apb_uart` giữ nguyên thiết kế không chèn Scan Chain (nhưng chừa sẵn chân `uo[7]: Reserved scan_out (constant 0)` trong `info.yaml`).

---

## 1. Bản đồ Cổng G5 & Mục tiêu Năng lực

```mermaid
flowchart LR
    IN["Netlist G4 sạch<br/>apb_uart_sky130.v<br/>(6,114.6 µm² · 118 FFs)"] -->|"Yosys techmap<br/>(scan_dff_map.v)"| SCAN["Netlist Nháp Scan-DFF<br/>sdfrtp_1 / sdfstp_1 / sdfxtp_1<br/>(6,696.4 µm² · thêm chân SCD, SCE)"]
    SCAN -->|"Yosys show -format svg"| GUI["GUI Trình duyệt / eog<br/>Soi tận mắt bộ MUX 2:1 (SCD/SCE)<br/>ngay đầu vào mỗi Flip-Flop"]
    SCAN -->|"Chỉ so PPA, KHÔNG thay G4"| STOP["Kết luận kỹ sư:<br/>Hiểu chi phí DFT (+9.5%..+15% Area)<br/>→ Quay lại dùng netlist G4 cho G6–G9"]
```

### Sau khi xong G5, bạn phải nắm chắc 4 điều:
1. Tại sao một con chip đã chạy **128/128 DV + 20/20 GLS PASS** vẫn có thể **chết khi đúc ra silicon thật**, và tại sao không thể dùng testbench UART bình thường để test từng con chip trên dây chuyền nhà máy?
2. Nguyên lý hoạt động 3 nhịp của **Scan Chain** (`Shift-In` → `Capture` → `Shift-Out`) và ý nghĩa 3 chân **`SI / SCD`**, **`SE / SCE`**, **`SO`**.
3. Vì sao trên thư viện Sky130A không có cell `esdfxtp_1` (Scan-DFF có Enable), và chi phí diện tích thật khi đổi DFF thường sang Scan-DFF.
4. Lý do kiến trúc sư thiết kế dự án đã chừa sẵn chân `uo[7]` trong [`tinytapeout_g7/info.yaml`](../../tinytapeout_g7/info.yaml) nhưng lại chọn **không** chèn Scan Chain ở bản Tiny Tapeout `1×1`.

---

## 2. Lý thuyết Cốt lõi: Hiểu DFT Trong 5 Phút (Góc nhìn Kỹ sư Nhà máy)

### 2.1 Lỗi thiết kế (Design Bug) vs Lỗi chế tạo (Manufacturing Defect)
- **G1–G4** kiểm tra **Logic/Design Bug**: đảm bảo mã Verilog của bạn không viết sai thuật toán. Khi đúng, mọi bản sao của thiết kế đều đúng về mặt toán học.
- **Nhưng khi đúc silicon thật trên wafer 130 nm**: hạt bụi siêu nhỏ, lỗi khắc quang học, hở mạch via hoặc ngắn mạch kim loại có thể làm **một dây nội bộ bị kẹt cứng mức 0 (`stuck-at-0`) hoặc kẹt cứng mức 1 (`stuck-at-1`)** ở một vài con chip trong lô 1,000 chip!
- **Bài toán hóc búa của ATE (Automated Test Equipment):** Trong thiết kế `apb_uart`, muốn kiểm tra một Flip-Flop nằm sâu trong `rx_controller` hay `tx_baud_gen` có bị kẹt không, nếu chỉ gõ từ chân ngoài UART/SPI thì phải mất **hàng chục nghìn chu kỳ xung nhịp** để đẩy được đúng trạng thái vào đó, thậm chí có trạng thái không thể kích tới từ ngoài!

### 2.2 Giải pháp kinh điển: Biến mọi Flip-Flop thành một "Thanh ghi dịch khổng lồ" (Scan Chain)
Người ta thay mỗi Flip-Flop thường (`D → Q`) bằng **Scan Flip-Flop (SFF)** — thực chất chỉ là **ghép thêm 1 bộ MUX 2:1 ngay trước chân `D`**:
- Khi **`SCE = 0` (`SE = 0` — Normal / Functional Mode):** SFF lấy chân **`D`** bình thường → chip chạy như UART bình thường.
- Khi **`SCE = 1` (`SE = 1` — Shift / Scan Mode):** SFF bỏ qua `D`, lấy chân **`SCD` (Scan Data In)**. Đầu ra `Q` của FF thứ $i$ nối thẳng sang `SCD` của FF thứ $i+1$, tạo thành một sợi dây chuyền nối tiếp đi từ chân vào `scan_in` qua toàn bộ 158 FF và chui ra chân **`scan_out`** (chính là `uo[7]` được đặt tên *"Reserved scan_out"* trong `info.yaml`!).

**Quy trình 3 bước máy ATE test 1 con chip ngoài nhà máy:**
1. **Shift-In (`SCE = 1`):** Bơm chuỗi bit kiểm tra nối tiếp từ chân `scan_in` trong 158 nhịp xung `clk` → đặt được **bất kỳ trạng thái mong muốn nào** trực tiếp vào mọi FF trong chip.
2. **Capture (`SCE = 0`, đúng 1 nhịp `clk`):** Thả cho mạch chạy 1 chu kỳ bình thường để kết quả của các cổng tổ hợp (`nand`, `nor`, `xor`...) bị bắt vào các FF.
3. **Shift-Out (`SCE = 1`):** Dịch toàn bộ 158 bit vừa bắt được ra chân `scan_out` để máy ATE so với đáp án mẫu (tạo tự động bởi công cụ **ATPG**). Chỉ cần sai 1 bit → loại chip hỏng ngay lập tức!

---

## 3. Khởi tạo Môi trường & Soi Tế bào Scan-DFF Thật Trong Thư viện Sky130A

> **Lưu ý:** Luôn mở terminal đang nằm trong `nix develop /home/vietanh/tools/librelane-3.1.0.dev4` và đã đặt sẵn các biến `$REPO_ROOT`, `$WORK`, `$LIB_TT`, `$SKY130_HD` từ Bước 0 của [G4_HANDS_ON_PLAYBOOK.md](./G4_HANDS_ON_PLAYBOOK.md).

Nếu bạn mở cửa sổ terminal mới, hãy nạp lại nhanh các biến này:

```bash
cd /home/vietanh/Downloads/code/UART/UART
nix develop /home/vietanh/tools/librelane-3.1.0.dev4
export REPO_ROOT="/home/vietanh/Downloads/code/UART/UART"
export WORK="$REPO_ROOT/build/my_flow_v2"
export SKY130_VER="/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296"
export SKY130_HD="$SKY130_VER/sky130A/libs.ref/sky130_fd_sc_hd"
export LIB_TT="$SKY130_HD/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
export LIB_SS="$SKY130_HD/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
export LIB_FF="$SKY130_HD/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib"
export PATH="/home/vietanh/altera_lite/25.1std/questa_fse/bin:$PATH"
```

### Bước 5.1 — Kiểm tra các cell Scan-DFF thật có sẵn trong PDK Sky130A
Chạy lệnh sau để đối chiếu trực tiếp kích thước ($\mu m^2$) giữa DFF thường và Scan-DFF trong file `.lib` của Sky130A:

```bash
mkdir -p "$WORK/g5_dft_lab"
cd "$WORK/g5_dft_lab"

awk '/cell \("sky130_fd_sc_hd__(dfrtp_1|sdfrtp_1|dfxtp_1|sdfxtp_1|dfstp_1|sdfstp_1|edfxtp_1)"\)/{c=$0; next} c && /area :/{print c "\n" $0; c=""}' "$LIB_TT"
```

**Giải thích lệnh & biến:**
- `awk '...' "$LIB_TT"`: khi gặp dòng khai báo 1 trong 7 cell DFF thường (`df*`) hoặc Scan-DFF (`sdf*`) trong file thư viện `$LIB_TT` thì lưu tên cell vào biến `c`, rồi đi tiếp cho tới khi gặp đúng dòng `area :` đầu tiên của cell đó thì in cả 2 dòng ra (không bị giới hạn số dòng như `grep -A 15` vì phần bảng `leakage_power` nằm xen giữa dài hơn 15 dòng).

**Kết quả bạn sẽ thấy & Ý nghĩa:**
- DFF thường đắt/rẻ: `dfrtp_1` (`25.02 µm²`), `dfstp_1` (`26.28 µm²`), `dfxtp_1` (`20.02 µm²`), `edfxtp_1` (không async reset + có `.DE`).
- Scan-DFF (`s` đứng đầu): `sdfrtp_1`, `sdfstp_1`, `sdfxtp_1` — mỗi con **lớn hơn bản thường khoảng `~6.25 µm²` (~25–31% diện tích cell)** vì chứa thêm bộ MUX `SCD/SCE` bên trong!
- **Điểm tinh tế cực hay của Sky130:** Thư viện `sky130_fd_sc_hd` **KHÔNG có `esdfxtp_1`** (Scan-DFF có chân `.DE`)! Vì vậy nếu bản thiết kế dùng 36 cell `edfxtp_1` mà muốn lên Scan Chain đầy đủ thì phải bung MUX Enable ra ngoài bằng cell `mux2_1` riêng — tốn thêm cả diện tích lẫn timing!

---

## 4. Mini-Lab 5A — Tự Tay Ánh xạ Thử Netlist G4 Sang Scan-DFF & Soi GUI SVG

Trong Mini-lab này, bạn tạo một file quy tắc chuyển đổi nhỏ `scan_dff_map.v` ngay trong `$WORK/g5_dft_lab/` rồi dùng `yosys` ánh xạ thử netlist G4 `apb_uart_sky130.v` sang các cell `sdfrtp_1` / `sdfstp_1` / `sdfxtp_1` để đo chi phí PPA thật.

### Bước 5.2 — Tạo file `scan_dff_map.v` và giải thích ruột file trước khi nạp

```bash
cat > "$WORK/g5_dft_lab/scan_dff_map.v" << "EOF"
// Quy tắc techmap thử nghiệm cho G5 Mini-Lab:
// Đổi mỗi Flip-Flop thường sang Scan-DFF tương ứng trong Sky130A.
// _TECHMAP_REPLACE_ là tên định danh đặc biệt báo cho Yosys giữ nguyên tên instance gốc khi thay cell.
module sky130_fd_sc_hd__dfrtp_1 (input CLK, input D, input RESET_B, output Q);
  sky130_fd_sc_hd__sdfrtp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .RESET_B(RESET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfxtp_1 (input CLK, input D, output Q);
  sky130_fd_sc_hd__sdfxtp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfstp_1 (input CLK, input D, input SET_B, output Q);
  sky130_fd_sc_hd__sdfstp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .SET_B(SET_B), .Q(Q)
  );
endmodule
EOF
```

**Giải phẫu file `scan_dff_map.v` vừa tạo:**
- Mỗi `module` khai báo cùng tên và cùng chân với cell gốc (`dfrtp_1`, `dfxtp_1`, `dfstp_1`), bên trong gọi đúng cell Scan tương ứng của Sky130 (`sdfrtp_1`, `sdfxtp_1`, `sdfstp_1`).
- Chân **`.SCD`** là **Scan Data In** (ở đây tạm nối `1'b0` để đo PPA; trong tool DFT thương mại thật như Tessent/DFT Compiler, nó sẽ nối chuỗi `Q[i] → SCD[i+1]`).
- Chân **`.SCE`** là **Scan Enable** (tạm nối `1'b0` là chế độ Functional; trong chip có DFT thật sẽ nối chung tới 1 chân điều khiển `scan_en`).
- Từ khóa **`_TECHMAP_REPLACE_`** báo với lệnh `techmap` của Yosys thay thẳng cell cũ bằng cell mới mà không bọc thành module phân cấp rườm rà.

### Bước 5.3 — Chạy Yosys ánh xạ & đo mức tăng diện tích
```bash
yosys -p "
  read_verilog $WORK/g4_synth_gls/apb_uart_sky130.v;
  techmap -map $WORK/g5_dft_lab/scan_dff_map.v;
  opt_clean;
  stat -liberty $LIB_TT;
  write_verilog -noattr $WORK/g5_dft_lab/apb_uart_scan_preview.v
" | tee "$WORK/g5_dft_lab/g5_scan_stat.log"
```

**Giải thích từng lệnh bên trong `yosys -p "..."`:**
- `read_verilog $WORK/g4_synth_gls/apb_uart_sky130.v`: nạp lại netlist Sky130 bạn tự tổng hợp ở G4 (tuyệt đối không sửa file ở `g4_synth_gls/`).
- `techmap -map .../scan_dff_map.v`: quét toàn bộ netlist, hễ gặp `dfrtp_1`/`dfxtp_1`/`dfstp_1` là thay bằng `sdfrtp_1`/`sdfxtp_1`/`sdfstp_1`.
- `opt_clean`: dọn dẹp dây nối trung gian sinh ra trong quá trình thay thế.
- `stat -liberty $LIB_TT`: đo lại diện tích toàn mạch `apb_uart` sau khi đổi 103/118 FF sang Scan-DFF (15 `edfxtp_1` chưa tính thêm MUX ngoài).
- `write_verilog -noattr ...`: ghi ra netlist nháp mới để kiểm tra hoặc vẽ hình.

**Con số kỳ vọng khi đối chiếu G4 vs G5 Mini-Lab:**
- **G4 (`apb_uart_sky130.v` gốc):** `6,114.61 µm²` (Sequential: `2,825.21 µm²`, `46.20%`).
- **G5 Mini-lab (`apb_uart_scan_preview.v`):** **`6,696.42 µm²`** (Sequential: **`3,482.09 µm²`**, **`52.00%`**) — tăng ngay **`+581.81 µm²` (`+9.5%`)** mới tính riêng 103 FF (nếu thay nốt 15 `edfxtp_1` + thêm cây buffer phân phối tín hiệu `scan_en` tới 158 FF và dây định tuyến Scan Chain thì tổng đội diện tích sẽ vào khoảng **+12% → +16%**)!

### Bước 5.4 — Mở GUI soi trực quan cell Scan-DFF (Netlist + Schematic SVG `tx_bit_cnt`)
Để tận mắt nhìn thấy bộ MUX Scan (`.SCD` + `.SCE`) gắn vào Flip-Flop mà không bị rối mắt bởi 1,000 cổng, ta vừa soi netlist `apb_uart_scan_preview.v` vừa vẽ hình `.svg` cho 1 module đếm 3-bit siêu gọn (`tx_bit_cnt.v`) đã chuyển sang `sky130_fd_sc_hd__sdfxtp_1`:

```bash
cd "$WORK/g5_dft_lab"

# 1. Soi bằng mắt 1 instance vừa được đổi sang sdfrtp_1 trong netlist nháp apb_uart
grep -n -A 7 "sky130_fd_sc_hd__sdfrtp_1" "$WORK/g5_dft_lab/apb_uart_scan_preview.v" | head -n 12

# 2. Soi định nghĩa gốc của cell sdfrtp_1 trong thư viện Sky130 (thấy rõ chân SCD và SCE)
grep -n -A 20 "module sky130_fd_sc_hd__sdfrtp_1" "$SKY130_HD/verilog/sky130_fd_sc_hd.v" | head -n 25

# 3. [TRỰC QUAN GUI] Map thử module nhỏ tx_bit_cnt (3 FF) sang Scan-DFF và xuất hình SVG mở xem!
yosys -q -p "
  read_verilog $REPO_ROOT/rtl/tx_bit_cnt.v;
  synth -top tx_bit_cnt;
  dfflibmap -liberty $LIB_TT;
  abc -liberty $LIB_TT -dont_use *lpflow*;
  techmap -map $WORK/g5_dft_lab/scan_dff_map.v;
  opt_clean;
  show -format svg -prefix $WORK/g5_dft_lab/tx_bit_cnt_scan tx_bit_cnt
"
xdg-open "$WORK/g5_dft_lab/tx_bit_cnt_scan.svg" &
```

**Quan sát trên hình `tx_bit_cnt_scan.svg`:** Bạn sẽ thấy 3 hộp `sky130_fd_sc_hd__sdfxtp_1` hiện rõ đầy đủ 4 đầu vào `CLK`, `D`, `SCD`, `SCE` — tưởng tượng nối dây `Q` của hộp 1 vào `SCD` của hộp 2, `Q` của hộp 2 vào `SCD` của hộp 3, đó chính là 1 đoạn **Scan Chain** hoàn chỉnh!

> **Cầu nối G5 → G6:** G5 dừng ở đây với tư cách nhánh thực nghiệm PPA (`$WORK/g5_dft_lab/`). Khi chuyển sang **Cổng G6**, ta **KHÔNG** dùng `apb_uart_scan_preview.v` mà tiếp tục dùng **2 netlist sạch từ G4** (`$WORK/g4_synth_gls/top_uart_sky130.v` và `apb_uart_sky130.v`) để giữ nguyên 100% kiến trúc silicon V2!

---

## 5. Tại sao bản V2 `tt_um_hust_apb_uart` KHÔNG chèn Scan Chain khi đi G7?

1. **Quy định đặc tả [`za.html`](../specs/za.html):** G5 DFT được xếp là **hạng mục cộng điểm tùy chọn**, không phải cổng bắt buộc.
2. **Giới hạn chân & công cụ của Tiny Tapeout `1×1`:**
   - Tiny Tapeout chỉ cấp hữu hạn chân I/O; bản V2 đã dành sẵn `uo[7]` ghi chú `Reserved scan_out (constant 0)` trong `info.yaml`, nhưng để chạy scan thật còn cần thêm chân `scan_in` và `scan_en` (trên TT thường phải chia sẻ mux với `ui_in`/`uio_in`).
   - Chuỗi Open-Source LibreLane/Yosys hiện không có sẵn bộ chèn Scan + sinh vector **ATPG** chuẩn công nghiệp (như Synopsys TetraMAX / Siemens Tessent).
3. **Bù lại bằng chất lượng thiết kế:** Nhờ tối ưu RTL V2 (`9,145 µm²`, dư tới `44.55%` diện tích trống trên die `1×1`), nếu sau này công ty yêu cầu gắn Scan Chain thật (G5) vào lõi IP `apb_uart` bằng Synopsys DFT Compiler / Tessent, chip vẫn còn thừa không gian thoải mái để nhét thêm +15% diện tích DFT mà không tràn die `1×1`!

---

## 6. Checklist Nghiệm thu Cổng G5 & Mini-Quiz Tự kiểm tra

- [x] Hiểu rõ vai trò của Scan Chain (`Shift-In → Capture → Shift-Out`) và ATPG trong việc bắt lỗi vật lý `stuck-at-0/1` sau chế tạo wafer.
- [ ] Chạy xong Mini-lab `g5_dft_lab` đo được `apb_uart_scan_preview.v` tăng từ `6,114.61 µm²` lên `6,696.42 µm²`.
- [ ] Tận mắt thấy 2 chân mới `.SCD` và `.SCE` xuất hiện trên instance `sky130_fd_sc_hd__sdfrtp_1`.

### Mini-Quiz (Trả lời nhanh khi báo xong G5 để chuyển sang G6):
1. Nếu một con chip thật bị lỗi hạt bụi làm ngõ ra một cổng `nand2_1` nối vào `D` của FF luôn bị kẹt ở `0` (`stuck-at-0`), vì sao khi bật `SCE = 1` bạn vẫn dịch bit `1` vào FF đó được, nhưng sau nhịp Capture (`SCE = 0`) thì bit `1` biến mất?
2. Tại sao chân `scan_en` (`SCE`) trong chip DFT thật cũng cần được đóng cây buffer tương tự như clock (dù tần số chậm hơn), và tại sao khi chèn Scan Chain người ta phải chạy **Hold Timing Repair** thật kỹ giữa `Q[i] → SCD[i+1]`?
3. Ở bước tiếp theo (**Cổng G6**), ta có dùng file `apb_uart_scan_preview.v` vừa tạo không, hay dùng lại cặp file nào từ G4?

> **Khi xong G5**, bạn nhắn **"xong G5"** kèm câu trả lời Mini-Quiz, rồi mở tiếp **[G6_HANDS_ON_PLAYBOOK.md](./G6_HANDS_ON_PLAYBOOK.md)** nhé!
