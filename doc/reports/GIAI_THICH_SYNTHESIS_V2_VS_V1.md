# Giải Mã Tối Ưu Synthesis & PPA: Bản V2 (`ppa-opt-v2`) Khác Gì V1 (`main`) Và Vì Sao Đạt Hiệu Suất Vượt Trội?

_Bài giảng phân tích chuyên sâu từ góc nhìn Kỹ sư Tổng hợp Mạch (RTL Synthesis & ASIC Physical Design) — Dự án `tt_um_hust_apb_uart` (Sky130A HD, Tiny Tapeout `1×1`, `25 MHz`)_

---

> 💡 **Lời mở đầu của người thầy:** Rất nhiều sinh viên nghĩ rằng tối ưu phần cứng là "viết code Verilog cho ngắn lại" hoặc "để tool P&R tự chạy". Thực tế sau nhiều năm làm tổng hợp mạch ASIC/FPGA, thầy khẳng định một nguyên lý bất biến: **Trình tổng hợp (Yosys/ABC) không thông minh như con người về mặt kiến trúc, nhưng nó cực kỳ trung thực với từng dòng `if/else`, từng tín hiệu reset và từng đường cộng bạn viết.** Khi bạn hiểu tường tận từng dòng RTL sẽ biến thành Standard Cell nào trong thư viện `sky130_fd_sc_hd`, bạn sẽ cắt được **30–40% diện tích và công suất** mà **không mất đi dù chỉ 1 bit chức năng**. Tài liệu này mổ xẻ toàn bộ sự tiến hóa từ **V1 (`main@925bb2e`)** sang **V2 (`ppa-opt-v2`)** — từ nguyên lý gốc rễ, đối chiếu code thật, đến bằng chứng netlist và silicon sau Place & Route.

---

## 📊 Bức tranh tổng thể: Những con số biết nói (V1 vs V2)

Cả hai phiên bản **V1** và **V2** đều được tổng hợp và chạy trọn luồng RTL-to-GDSII trên **cùng một khuôn die `161.00 × 111.52 µm²`** (`16,493.3 µm²` vùng core), **cùng PDK `sky130A` (`sky130_fd_sc_hd`)**, **cùng xung nhịp `25 MHz` (`T = 40.0 ns`)**, và cùng vượt qua **100% bài kiểm tra chức năng theo đặc tả `za.html`** (`128/128` Questa = `13,090,480` checks, `0` lỗi).

### Bảng đối chiếu toàn diện PPA & Sign-Off (Đo trực tiếp từ Yosys / OpenROAD / OpenSTA)

| Hạng mục đo lường | V1 (`main@925bb2e`) | V2 (`ppa-opt-v2` R5) | Chênh lệch (V2 vs V1) | Ý nghĩa kỹ thuật |
| --- | ---: | ---: | ---: | --- |
| **Số file RTL (`rtl/` / `tt_um`)** | `23` / `24` tệp | `15` / `15` tệp | `-8` / `-9` tệp | Xóa 8 module thừa + bỏ `avalon2apb.v` khỏi TT |
| **Diện tích Yosys Synth (`06-synth`)** | `10,353.68 µm²` | `7,342.04 µm²` | **`-29.1%`** (`-3,011.6 µm²`) | Cắt giảm trực tiếp từ vi kiến trúc + `AREA 0` |
| **Số cổng Yosys Synth** | `1,043` cells | `748` cells | **`-28.3%`** (`-295` cells) | Giảm mạnh số cổng logic và mux rời |
| **Diện tích Stdcell sau P&R** | `13,630.60 µm²` | `9,145.02 µm²` | **`-32.9%`** (`-4,485.6 µm²`) | Tiết kiệm gần 1/3 toàn bộ silicon lõi |
| **Mật độ chiếm die (Core Util)** | `82.64%` (nghẽn) | `55.45%` (thoáng) | **`-27.19` điểm %** | Dư tới `44.6%` diện tích trống cho định tuyến |
| **Số Flip-Flop (Sequential)** | `190` FFs (`4,785.8 µm²`) | `158` FFs (`3,895.0 µm²`) | **`-16.8%` FF** (`-18.6%` S) | Giảm `32` FF, chuyển `87` FF sang không async reset |
| **Diện tích Logic Tổ Hợp (Multi-in)** | `4,999.80 µm²` (`719` cell) | `3,420.78 µm²` (`567` cell) | **`-31.6%`** | Xóa `deframe`, `mux2` rời, gọn giải mã địa chỉ |
| **Diện tích Clock Buffer (CTS)** | `1,278.73 µm²` (`49× clkbuf_16`) | `472.95 µm²` (`37× clkbuf_4`) | **`-63.0%`** | Bỏ buffer khổng lồ `clkbuf_16` |
| **Diện tích Timing Repair Buffer** | `1,676.61 µm²` (`108` hold dly) | `977.19 µm²` (`29` hold dly) | **`-41.7%`** | Cắt `-73.1%` cell `dlygate4sd3_1`, xóa `clkdlybuf*` |
| **Tổng chiều dài dây đồng (Route)** | `31,941 µm` | `21,429 µm` | **`-32.9%`** (`-10.51 mm`) | Dây ngắn hơn `1 cm` trên die `0.16 mm` |
| **Số Via định tuyến** | `9,249` vias | `6,729` vias | **`-27.2%`** (`-2,520` vias) | Giảm điện trở ký sinh và rủi ro DRC |
| **Tổng công suất (`nom_tt`, `power.rpt`)** | `548.93 µW` | `378.87 µW` | **`-31.0%`** (`-170.07 µW`) | Giảm gần 1/3 năng lượng tiêu thụ |
| ↳ Công suất Clock Tree | `308.94 µW` (`56.3%`) | `130.00 µW` (`34.3%`) | **`-57.9%`** (`-178.94 µW`) | Nguyên nhân số 1 giúp tiết kiệm điện |
| ↳ Công suất Sequential | `205.43 µW` (`37.4%`) | `186.16 µW` (`49.1%`) | **`-9.4%`** (`-19.27 µW`) | Bớt 32 FF và bỏ tải reset thừa |
| ↳ Công suất Combinational | `34.56 µW` (`6.3%`) | `62.71 µW` (`16.6%`) | `+28.15 µW` (đánh đổi có chủ đích) | Đổi lấy 0 lỗi slew + bỏ 11 FF ở TX (giải thích dưới) |
| **Sụt áp nguồn xấu nhất (`VPWR` IR)** | `47.89 µV` | `22.69 µV` | **`-52.6%`** | Giảm dòng đỉnh chuyển mạch trên lưới nguồn |
| **Setup WS toàn chip (`max_ss`)** | `+17.4597 ns` | `+20.4547 ns` | **`+2.995 ns`** (`+17.2%`) | Cải thiện lớn biên thời gian ở góc chậm nóng |
| **R2R Setup WS / `Fmax` (`max_ss`)** | `+32.052 ns` / `125.8 MHz` | `+32.378 ns` / `131.2 MHz` | **`+4.3%` Fmax** | Nhanh hơn dù tổng hợp theo `AREA 0` |
| **R2R Setup WS / `Fmax` (`nom_tt`)** | `+36.011 ns` / `250.7 MHz` | `+36.108 ns` / `256.9 MHz` | **`+2.5%` Fmax** | Tương đương `16.06 Mbps` trần baud silicon |
| **R2R Setup WS / `Fmax` (`min_ff`)** | `+37.417 ns` / `387.1 MHz` | `+37.501 ns` / `400.1 MHz` | **`+3.4%` Fmax** | Chạm mốc `400 MHz` trên Sky130HD |
| **Hold WS (`min_ff_n40C_1v95`)** | `+0.1048 ns` (`0` vio) | `+0.0577 ns` (`0` vio) | Sạch `0` vi phạm | Đủ biên an toàn mà không phung phí cell hold |
| **Vi phạm `max_slew` (CẢ 9 góc PVT)** | **`87`** (`max_ss`), `73` (`nom_ss`) | **`0 / 0 / 0 / 0 / 0 / 0 / 0 / 0 / 0`** | **`-100%`** (xóa sạch) | Sign-off sạch tuyệt đối mọi góc PVT |
| **Vi phạm `max_fanout` (CẢ 9 góc PVT)** | **`1`** (`clkbuf_0_clk`, FO=`16`) | **`0`** (`clkbuf_0_clk`, FO=`4`) | **`-100%`** (xóa sạch) | Cây clock cân đối chuẩn mực |
| **Max Baud chứng thực SDF 3 góc** | `115.2k – 921.6k bps` | **`1,562,500 bps`** (`BAUD=1`) | **Chạm trần đặc tả `za.html`** | `137/137` checks PASS ở cả `tt/ss/ff` |

### Chuỗi nhân-quả 3 tầng tạo nên sức mạnh của V2

Tối ưu PPA đỉnh cao **không bao giờ đến từ một mẹo đơn lẻ**. Sơ đồ dưới đây cho thấy 3 tầng tối ưu của V2 cộng hưởng lẫn nhau như thế nào:

```mermaid
flowchart LR
    accTitle: Three-Layer PPA Optimization Chain from V1 to V2
    accDescr: Shows how RTL microarchitecture, Yosys AREA 0 synthesis, and OpenROAD physical design tuning compound to deliver V2 area, power, timing, and zero-violation sign-off.

    subgraph rtl_layer ["🔧 Tầng 1: Vi kiến trúc RTL"]
        rtl_cut["✂️ Xóa 8 module & 32 FF thừa<br/>(spi2apb 16b, bỏ piso/deframe)"]
        rtl_reset["⚙️ Chuyển 87 FF sang dfxtp/edfxtp<br/>(Giảm 55% tải mạng rst_n)"]
        rtl_pipe["⚡ Retiming baud_gen & tách wr_en<br/>(Cắt đứt 2 đường găng R2R)"]
    end

    subgraph synth_layer ["⚙️ Tầng 2: Logic Synthesis"]
        synth_area["📦 Đổi DELAY 4 sang AREA 0<br/>(565 cổng gọn thay 828 cổng lớn)"]
        synth_fsm["🎯 Giữ Smart Binary FSM 3+3 FF<br/>(Chặn Yosys phồng One-Hot)"]
    end

    subgraph pd_layer ["📐 Tầng 3: Physical Design"]
        pd_cts["🔄 CTS clkbuf_4/2 + MAX_CAP 0.04<br/>(Xóa 49 clkbuf_16 khổng lồ)"]
        pd_rsz["🛡️ RSZ 3 góc + cấm clkdlybuf*<br/>(Giảm hold cell 108 xuống 29)"]
    end

    subgraph result_layer ["✅ Kết quả Silicon V2"]
        res_area["📊 Area -32.9% · Util 55.4%<br/>Wirelength -10.5 mm"]
        res_pwr["⚡ Power -31.0% · Clock -57.9%<br/>IR-Drop -52.6%"]
        res_signoff["🏁 0 Slew/Cap/Fanout (9 PVT)<br/>Fmax 131.2 MHz · 1.5625 Mbps"]
    end

    rtl_cut --> synth_area
    rtl_reset --> synth_area
    rtl_pipe --> synth_fsm
    synth_area --> pd_cts
    synth_area --> pd_rsz
    synth_fsm --> pd_rsz
    pd_cts --> res_pwr
    pd_cts --> res_area
    pd_rsz --> res_signoff
    pd_rsz --> res_area

    classDef primary fill:#dbeafe,stroke:#2563eb,stroke-width:2px,color:#1e3a5f
    classDef accent fill:#ede9fe,stroke:#7c3aed,stroke-width:2px,color:#3b0764
    classDef warm fill:#ffedd5,stroke:#ea580c,stroke-width:2px,color:#7c2d12
    classDef success fill:#dcfce7,stroke:#16a34a,stroke-width:2px,color:#14532d

    class rtl_cut,rtl_reset,rtl_pipe primary
    class synth_area,synth_fsm accent
    class pd_cts,pd_rsz warm
    class res_area,res_pwr,res_signoff success
```

### Giải mã ngay hai "nghịch lý" khiến kỹ sư mới thường ngạc nhiên

Trước khi đi vào chi tiết từng file code, thầy muốn giải thích ngay **2 hiện tượng thoạt nhìn có vẻ ngược đời** trong bảng số liệu trên — vì hiểu được 2 điểm này là bạn đã chạm tới tư duy của một Senior Synthesis Engineer:

1. **Nghịch lý 1 — Tại sao đổi chiến lược tổng hợp từ `DELAY 4` (ưu tiên tốc độ) sang `AREA 0` (ưu tiên diện tích) mà chip sau P&R lại CHẠY NHANH HƠN (`125.8 → 131.2 MHz`, Setup WS `+17.46 → +20.45 ns`)?**
   - Trong môi trường pre-layout (chưa có dây thật), `DELAY 4` phình kích thước cổng lên (`_2`, `_4`, `mux2_2`) để giảm độ trễ cổng xuống `1.94 ns`. Nhưng khi đưa vào die `1×1` nhỏ hẹp, sự phình to đó đẩy mật độ chiếm chỗ lên **`82.64%`**, gây nghẽn định tuyến, kéo dài dây đồng thêm **`+10.5 mm`** (tăng RC dây!) và ép OpenROAD chèn tới **`34` cell `clkdlybuf*`** siêu chậm cùng **`108` cell `dlygate4sd3_1`** sửa hold (có đường găng bị cắm liền 2 cell hold `+2.37 ns`!).
   - Ngược lại, ở V2, **tốc độ đã được giải quyết từ gốc RTL** (bằng kỹ thuật pipeline hóa `carry_q` trong `baud_gen` và tách `wr_en` trong `apb_regs`), nên `AREA 0` tạo ra mạch gọn (`55.45%` util), dây ngắn đi 1/3, không còn `clkdlybuf*` rác → **vừa nhỏ hơn `32.9%`, vừa nhanh hơn!**

2. **Nghịch lý 2 — Tại sao diện tích logic tổ hợp giảm `-31.6%` mà `Combinational Power` lại tăng từ `34.56 µW` lên `62.71 µW` (`+28.15 µW`)?**
   - Có đúng **2 nguyên nhân vật lý có chủ đích** được chứng minh từ netlist thật:
     - **Một là chi phí hợp lý để diệt sạch 87 lỗi `max_slew`:** Ở V1, Resizer bỏ mặc góc `max_ss` nên chỉ chèn `68` buffer tín hiệu (`fanout`/`max_cap`/`wire`/`load_slew`). Ở V2, để kéo mọi sườn xung ở góc `max_ss` xuống dưới `0.75 ns` (`0` vi phạm), Resizer đã chèn **`156` buffer gọn (`buf_1/2`, `clkbuf_1/2`)** trên các đường dữ liệu. Trong `report_power` của OpenSTA, toàn bộ buffer nằm ngoài mạng clock đều được cộng vào nhóm **Combinational**.
     - **Hai là dịch chuyển công việc từ Sequential+Clock sang Combinational:** V2 xóa `11` FF ở khối phát (`piso`, `parity_latched`, `tx_done`, `tx_stop_cnt`) và thay bằng mux/XOR/NOR tổ hợp. Một Flip-Flop luôn tiêu thụ điện trên chân `CLK` ở **mỗi chu kỳ `25 MHz`**, còn mạch tổ hợp chỉ chuyển mạch khi dữ liệu thay đổi (thấp hơn rất nhiều lần tốc độ clock).
   - **Bài toán tổng thể:** Trả thêm **`+28.15 µW`** ở Combinational để đổi lấy **`-178.94 µW`** ở Clock và **`-19.27 µW`** ở Sequential → **lãi ròng `-170.07 µW` (`-31.0%` tổng công suất)**, giảm một nửa IR-drop và đạt `0` vi phạm Slew trên cả 9 góc PVT!

---

## 🧠 Nền tảng Synthesis: Yosys & Sky130HD thực sự "nhìn" code Verilog ra sao?

Để hiểu sâu tại sao những thay đổi nhỏ trong Verilog V2 lại tạo ra cú nhảy vọt lớn về diện tích và tốc độ, chúng ta cần nắm **4 cơ chế thật bên trong trình tổng hợp Yosys/ABC và thư viện chuẩn `sky130_fd_sc_hd`**.

### Quy luật 1 — Thư viện `sky130_fd_sc_hd` và "cái giá ẩn" của Async Reset

Hãy nhìn thẳng vào bảng diện tích trích xuất trực tiếp từ tệp Liberty `sky130_fd_sc_hd__tt_025C_1v80.lib` của PDK Sky130A:

| Standard Cell Sky130HD | Chức năng phần cứng | Diện tích thật ($\mu m^2$) | Nhận xét của người thầy Synthesis |
| --- | --- | ---: | --- |
| `sky130_fd_sc_hd__dfxtp_1` | D-FF thuần, **không** async reset | `20.02` | Rẻ nhất, gọn nhất, không kéo tải lên cây `rst_n` |
| `sky130_fd_sc_hd__dfrtp_1` | D-FF có async **reset về 0** (`RESET_B`) | `25.02` | Đắt hơn `+25.0%` so với `dfxtp_1` (`+5.00 µm²`/bit) |
| `sky130_fd_sc_hd__dfstp_1` | D-FF có async **set lên 1** (`SET_B`) | `26.28` | Đắt hơn `+31.3%` so với `dfxtp_1` (`+6.26 µm²`/bit) |
| `sky130_fd_sc_hd__edfxtp_1` | D-FF có chân **Data Enable `DE`**, không async reset | `30.03` | Tích hợp sẵn mux 2:1 giữ trạng thái ngay trong cell |
| `sky130_fd_sc_hd__mux2_1` / `_2` | Bộ chọn 2:1 rời bên ngoài | `11.26` | Phải ghép thêm vào trước chân `D` nếu FF không có `DE` |
| `sky130_fd_sc_hd__clkbuf_4` | Đệm xung nhịp 4× (dùng ở V2) | `7.51` | Đủ lực lái cho cụm 5–8 FF, cực tiết kiệm điện |
| `sky130_fd_sc_hd__clkbuf_16` | Đệm xung nhịp 16× (dùng ở V1) | `25.02` | **To bằng đúng 1 Flip-Flop `dfrtp_1`**, đốt điện khủng khiếp |

> 📌 **Bí mật thư viện ít ai để ý:** Trong toàn bộ thư viện `sky130_fd_sc_hd`, **KHÔNG TỒN TẠI cell `edfrtp_1`** (Flip-Flop vừa có chân Enable `DE` vừa có chân Async Reset `RESET_B`)!
>
> Hệ quả cực kỳ thú vị khi viết Verilog:
> - Nếu bạn viết `always @(posedge clk or negedge rst_n) if (!rst_n) q <= 0; else if (en) q <= d;` (như V1 làm ở khắp nơi), Yosys bắt buộc phải dựng từ **`dfrtp_1` (`25.02 µm²`) + `mux2_1/mux2i_1` (`10.01–11.26 µm²`) = `35.0–36.3 µm²` mỗi bit**, tốn thêm dây nối, tăng trễ setup trên chân `D`, và treo thêm 1 chân tải lên cây `rst_n`!
> - Khi bạn bỏ async reset trên những thanh ghi datapath/counter đã được khởi tạo đồng bộ chắc chắn trước khi đọc (`always @(posedge clk) if (en) q <= d;`), Yosys lập tức mở khóa cell **`edfxtp_1` (`30.03 µm²`)** (gộp FF + mux giữ trạng thái vào 1 cell duy nhất, tiết kiệm `~6 µm²`/bit) hoặc **`dfxtp_1` (`20.02 µm²`)**!

**Bằng chứng thép từ báo cáo `06-yosys-synthesis/reports/stat.rpt`:**

- Ở **V1**: có tới `133 dfrtp_1 + 25 dfstp_1 = 158` FF treo vào cây `rst_n` (`83.2%` tổng FF!), kéo theo **`26 mux2_2 + 29 mux2i_1 = 55` bộ mux 2:1 rời (`583 µm²`)** chỉ để làm vòng phản hồi giữ giá trị cho các FF đó!
- Ở **V2**: số FF treo trên cây `rst_n` giảm thẳng từ **`158 → 71` FF (`-55.1%` tải mạng reset!)**; số cell `edfxtp_1` tăng `16 → 36`, `dfxtp_1` tăng `16 → 51`; và **số mux 2:1 rời rớt thê thảm từ `55 → 6` (`4 mux2_1 + 2 mux2i_1`)**!

### Quy luật 2 — Cạm bẫy ẩn của Yosys `fsm_recode`: One-Hot phồng FF ở V1 vs Smart Binary ở V2

Đây là một phát hiện cực kỳ đắt giá chỉ lộ ra khi mổ thẳng netlist cổng sau bước `06-yosys-synthesis`:

- Trong **V1**, sinh viên khai báo `reg [2:0] state;` (3 bit) cho `tx_controller` (6 trạng thái) và `reg [1:0] state;` (2 bit) cho `rx_controller` (4 trạng thái), rồi viết khối `case(state)` tách rời mà không dùng bit-slice trực tiếp của `state`. Khi chạy `synth`, pass **`fsm_detect` + `fsm_recode`** của Yosys đã tự động chuyển cả hai FSM sang **mã hóa One-Hot**:
  - `u_tx_uart.controller.state` phình từ `3` FF lên **`6` FF** (`state[0..5]`, lãng phí `+3` FF)!
  - `u_rx_uart.rx_controller_inst.state` phình từ `2` FF lên **`4` FF** (`clr_baud` + `state[1..3]`, lãng phí `+2` FF)!
- Trong **V2**, vì chúng ta thiết kế **mã hóa nhị phân thông minh (Smart Binary Encoding)** và khai thác trực tiếp từng bit của `state` trong logic ngõ ra (`assign clr_baud = ~state[2] & ~state[1];`, `state[2]` ở TX; `assign rx_busy = state[2] | state[1];` ở RX), Yosys **giữ nguyên bản mã nhị phân 3-bit siêu gọn** (`3` FF cho TX + `3` FF cho RX = `6` FF thay vì `10` FF ở V1 hay `13` FF nếu bị One-Hot hóa!).

### Quy luật 3 — Sổ cái kế toán Flip-Flop chính xác từng bit (`190 → 158`, giảm đúng `32` FF)

Một người thầy tổng hợp giỏi không bao giờ nói ước lượng — mọi con số FF đều phải khớp sổ sách **tới từng bit đơn lẻ** từ netlist `06-yosys-synthesis/tt_um_hust_apb_uart.nl.v`:

| Khối chức năng | V1 (Tổng FF & phân bổ cell Sky130) | V2 (Tổng FF & phân bổ cell Sky130) | Chênh lệch | Nguyên nhân chính xác từng FF |
| --- | --- | --- | ---: | --- |
| **`spi2apb`** | **`57`** (`22 dfrtp`, `3 dfstp`, `16 dfxtp`, `16 edfxtp`) | **`40`** (`8 dfrtp`, `3 dfstp`, `8 dfxtp`, `21 edfxtp`) | **`-17`** | Co `data_sr` `32→16b` (`-16`), xóa `apb_start` (`-1`); chuyển `bit_cnt/addr/rw/err` sang không async reset |
| **`apb_regs`** | **`36`** (`31 dfrtp`, `5 dfstp`) | **`36`** (`31 dfrtp`, `5 dfstp`) | `0` | Giữ nguyên 100% trạng thái kiến trúc (`tx_data[8]`, `cfg[7]`, `baud[16]`, `ier[3]`, `start`, `soft_rst`) |
| **`tx_uart`** *(trừ baud)* | **`26`** (`22 dfrtp`, `4 dfstp`) | **`12`** (`3 dfrtp`, `2 dfstp`, `7 dfxtp`) | **`-14`** | Xóa `piso` (`-8`), `parity_latched` (`-1`), `stop_cnt` (`-1`), `tx_done` (`-1`), chặn One-Hot (`-3`) |
| **`rx_uart`** *(trừ baud)* | **`39`** (`26 dfrtp`, `13 dfstp`) | **`36`** (`16 dfrtp`, `3 dfstp`, `10 dfxtp`, `7 edfxtp`) | **`-3`** | `bit_cnt` `4→3b` (`-1`); `state(4 one-hot)+first_stop` → `state[2:0]` (`-2`); `sipo[8:0]` (`9 dfstp`) → `rx_shift[7:0]+rx_par_acc` (`9` resetless) |
| **`tx/rx_baud_gen`** | **`32`** (`32 dfrtp`) | **`34`** (`26 dfxtp`, `8 edfxtp`) | **`+2`** | Thêm `2` FF pipeline `carry_q` (TX+RX), chuyển toàn bộ 34 FF sang resetless → **vẫn giảm `-63.8 µm²`!** |
| **TỔNG TOÀN CHIP** | **`190` FFs** (`133 dfrtp`, `25 dfstp`, `16 dfxtp`, `16 edfxtp`) | **`158` FFs** (`58 dfrtp`, `13 dfstp`, `51 dfxtp`, `36 edfxtp`) | **`-32` FFs** | **Tải mạng `rst_n` giảm `158 → 71` FF (`-55.1%`); `36/36` `edfxtp_1` hấp thụ mux giữ trạng thái** |

---

## 🔍 Mổ xẻ từng điểm khác biệt cốt lõi trong mã nguồn RTL (V1 → V2)

Về mặt cấu trúc tệp nguồn, V2 đã **loại bỏ 8 tệp module con dư thừa** khỏi `rtl/` (và bỏ thêm `avalon2apb.v` vốn chỉ dùng cho FPGA Nios-V ra khỏi `tinytapeout_g7/info.yaml`):

- **3 tệp bị xóa ở khối phát TX:** `rtl/tx_piso.v`, `rtl/tx_parity.v`, `rtl/tx_stop_cnt.v`
- **5 tệp bị xóa ở khối thu RX:** `rtl/sipo.v`, `rtl/deframe.v`, `rtl/error_check.v`, `rtl/data_b_num.v`, `rtl/stop_b_num.v`

Theo nguyên lý bài giảng *Tuần 13A — Viết mã cho tổng hợp*, giữ quá nhiều module con vụn vặt kèm các khối `case` có nhánh `default` bất khả thi vừa cản trở tối ưu liên biên phân cấp (trước khi flatten), vừa tạo dead-code kéo tụt coverage xác minh. Dưới đây là **6 đòn tối ưu vi kiến trúc** tạo nên sự khác biệt giữa V1 và V2.

### Đòn 1 — Cầu giao tiếp `spi2apb.v`: Co thanh ghi dịch `32 → 16 bit` và xóa `apb_start` (`-17 FFs`, `-808.3 µm²`, `-33.9%`)

**Cơ sở từ đặc tả (`za.html` Mục 4):** Toàn bộ 7 thanh ghi của `apb_uart` đều có độ rộng **tối đa 16 bit** (`BAUD[15:0]` là lớn nhất; `CTRL` chỉ dùng bit `8` và bit `0`; `TXDATA`, `RXDATA`, `CFG`, `STAT`, `IER` đều `≤ 8 bit`). Khi đọc APB, `prdata[31:16]` **luôn bằng `16'h0000`**; khi ghi APB, `pwdata[31:16]` **luôn bị bỏ qua**.

**Khác biệt cốt lõi trong mã nguồn [`rtl/spi2apb.v`](../../rtl/spi2apb.v):**

```verilog
// ======================== V1 (main) ========================
reg [31:0] data_sr;          // 32 FF! Dich ca 16 bit cao toan so 0 vo ich
reg        apb_start;        // +1 FF trung gian -> tre them 1 chu ky pclk
wire in_b2_to_b5 = bit_cnt[5] ^ bit_cnt[4]; // Bits 16..47

// B2..B5: Dich toan bo 32 bit tren ca READ va WRITE
if (clk_rising && (in_b0 || (rw_reg && in_b2_to_b5)))
    data_sr <= {data_sr[30:0], mosi_sync};
else if (clk_falling && !rw_reg && !cmd_err_reg && in_b2_to_b5)
    data_sr <= {data_sr[30:0], 1'b0};
// bit_cnt==7/47 -> apb_start <= 1'b1 -> chu ky sau moi vao APB_SETUP

// ======================== V2 (ppa-opt-v2) ========================
reg [15:0] data_sr;          // Chi 16 FF (16 edfxtp_1)! -16 FF (~480 um^2)
assign pwdata = { {(DATA_WIDTH-16){1'b0}}, data_sr };
wire in_b4_b5 = (bit_cnt[5:4] == 2'b10); // Chi dich o B4-B5 (bits 32..47)

// B2-B3 (bits 16..31): READ tu dong xuat miso_out <= 1'b0 (nhanh else), KHONG dich!
// B4-B5 (bits 32..47): Dich 16 bit du lieu that MSB-first
if (clk_rising && (in_b0 || (rw_reg && in_b4_b5)))
    data_sr <= {data_sr[14:0], mosi_sync};
else if (clk_falling && !rw_reg && !cmd_err_reg && in_b4_b5)
    data_sr <= {data_sr[14:0], 1'b0};

// Nhay thang vao APB_SETUP tai bit 7 (READ) / bit 47 (WRITE) -> XOA apb_start!
wire start_apb_read  = active_sck & clk_rising & (bit_cnt == 6'd7)  &
                       (data_sr[5:3] == 3'b000) & (~data_sr[6]);
wire start_apb_write = active_sck & clk_rising & (bit_cnt == 6'd47) &
                       rw_reg & (~cmd_err_reg);
```

**Phân tích của người thầy Synthesis:**

1. **Giữ nguyên 100% khung SPI 56-bit Mode 0 bên ngoài:** Ở pha `B2–B3` (bits `16..31`), `in_b4_b5 == 0` nên nhánh `else` của khối `miso_out` tự động xuất `1'b0` ra `spi_miso` mà **không hề kích xung dịch trên `data_sr`** — vừa cắt được `16` FF (`data_sr[31:16]`), vừa giảm công suất chuyển mạch trên 16 bit còn lại trong suốt 16 nhịp `SCLK`!
2. **Xóa `apb_start` và cắt độ trễ cầu APB từ `3` xuống `2` chu kỳ `pclk`:** Tại đúng cạnh `pclk` mà `bit_cnt == 7` (READ) hoặc `bit_cnt == 47` (WRITE), các thanh ghi `rw_reg`, `addr_reg`, `data_sr` cùng chốt xong giá trị mới. Vì vậy cho `apb_state` nhảy trực tiếp `APB_IDLE → APB_SETUP` ngay ở cạnh xung nhịp đó đảm bảo toàn bộ bus `paddr`/`pwrite`/`pwdata` đã ổn định hoàn toàn ngay chu kỳ `APB_SETUP` kế tiếp!
3. **Bỏ async reset trên 29 FF datapath:** Các thanh ghi `bit_cnt[5:0]`, `rw_reg`, `addr_reg[3:0]`, `cmd_err_reg`, `pslverr_reg`, `data_sr[15:0]` đều được nạp đồng bộ ở `cs_falling` hoặc `bit_cnt == 7` trước khi bao giờ được sử dụng. Nhờ bỏ async reset, `addr_reg[3:0]` (`4`), `rw_reg` (`1`) và `data_sr[15:0]` (`16`) chuyển hết sang **`edfxtp_1`** — loại bỏ sạch bộ mux 2:1 bên ngoài!

### Đòn 2 — Khối phát `tx_uart`: Triệt tiêu `piso`, `parity_latched`, `tx_stop_cnt`, `tx_done` (`-14 FFs`, `-506.9 µm²`, `-39.6%`)

**Cơ sở từ đặc tả (`za.html` Luật E3 & E4):** Khi bộ phát đang bận (`tx_done == 0`), `apb_regs` bắt buộc từ chối mọi thao tác ghi vào `TXDATA` (E3) và `CFG` (E4) với `pslverr = 1` và giữ nguyên giá trị cũ. Điều này tạo ra một **bất biến phần cứng tuyệt đối**: *Trong suốt thời gian phát 1 khung UART, `tx_data[7:0]`, `data_bit_num`, `parity_en`, `parity_type`, `stop_bit_num` không bao giờ thay đổi!*

Thấy được bất biến đó, 4 thành phần tốn kém ở V1 lập tức trở nên dư thừa hoàn toàn:

| Thành phần trong V1 | Chi phí ở V1 | Giải pháp thay thế trong V2 | Lợi ích phần cứng |
| --- | --- | --- | --- |
| `rtl/tx_piso.v` (Shift register) | `8` FF `dfrtp_1` + logic dịch/nạp (`~358 µm²`) | `wire data_mux_in = tx_data[bit_cnt];` (`~45 µm²`) | **`-8` FF**, bỏ `load_reg`/`shift_reg` vào PISO, không lật 8 FF mỗi bit |
| `parity_latched` + `rtl/tx_parity.v` + `case` che bit | `1` FF `dfrtp_1` + mux 4:1 `8-bit` có nhánh `default` | 3 cổng AND che `tx_data[7:5]` + cây XOR tổ hợp trực tiếp | **`-1` FF**, bỏ hoàn toàn mux 8-bit 4:1 |
| `rtl/tx_stop_cnt.v` | `1` FF `dfrtp_1` + `clr_stop` + `stop_cnt_en` | Tách `STOP` thành `STOP1` và `STOP2` trong FSM 3-bit | **`-1` FF**, 7 trạng thái vẫn vừa khít `3` FF (`2³ = 8`) |
| `reg tx_done` riêng trong `tx_uart.v` | `1` FF `dfstp_1` (`26.28 µm²`) | `assign tx_done = (state == IDLE);` (đúng 1 cổng `nor3`) | **`-1` FF**, đồng pha 100% với FSM mọi chu kỳ |
| V1 FSM `case` bị Yosys One-Hot hóa | `6` FF (`state[0..5]`) thay vì `3` FF | Smart Binary Encoding 3-bit (khai thác trực tiếp `state[2:0]`) | **`-3` FF**, giải mã `clr_baud` chỉ tốn đúng **1 cổng NOR2** |

Hãy xem vẻ đẹp của **mã hóa trạng thái thông minh (Smart Binary Encoding)** trong [`rtl/tx_controller.v`](../../rtl/tx_controller.v):

```verilog
// V2 Smart Binary Encoding (7 trang thai gon trong dung 3 FF):
localparam [2:0] IDLE     = 3'b000; // state[2]=0 -> TX luon la MARK (1)
localparam [2:0] WAIT_CTS = 3'b001; // state[2]=0, state[1]=0 -> clr_baud = 1!
localparam [2:0] STOP1    = 3'b010; // state[2]=0 -> TX luon la STOP (1)
localparam [2:0] STOP2    = 3'b011; // state[2]=0 -> TX luon la STOP (1)
localparam [2:0] START    = 3'b100; // state[2]=1, [1:0]=00 -> START (0)
localparam [2:0] DATA     = 3'b101; // state[2]=1, [1:0]=01 -> DATA
localparam [2:0] PARITY   = 3'b110; // state[2]=1, [1:0]=10 -> PARITY

assign clr_baud = ~state[2] & ~state[1]; // Chi 1 cong NOR2 cho ca IDLE & WAIT_CTS!
assign tx_done  = (state == IDLE);       // Chi 1 cong NOR3!
```

Và xem cách V2 viết phép che bit cho tính chẵn lẻ trong [`rtl/tx_uart.v`](../../rtl/tx_uart.v) (chỉ đúng **3 cổng AND** thay cho khối `case` 4:1 dài dòng) cùng phép tràn tự nhiên của bộ đếm 4-bit trong [`rtl/tx_tick_cnt.v`](../../rtl/tx_tick_cnt.v):

```verilog
// V2: Che dung 3 bit cao bang 3 cong AND (5b->00, 6b->01, 7b->10, 8b->11)
wire [7:0] tx_masked = {
    tx_data[7] & (&data_bit_num), // Chi giu bit 7 khi 8-bit (2'b11)
    tx_data[6] & data_bit_num[1], // Giu bit 6 khi 7-bit hoac 8-bit (2'b10, 2'b11)
    tx_data[5] & (|data_bit_num), // Giu bit 5 khi 6, 7 hoac 8-bit (!= 2'b00)
    tx_data[4:0]                  // 5 bit thap luon ton tai o moi dinh dang
};
wire parity_bit = parity_type ? (^tx_masked) : ~(^tx_masked);

// V2 tx_tick_cnt.v: Tan dung tran tu nhien 4'hF + 1 = 4'h0 -> bo mux clear thua!
always @(posedge clk) begin
    if (clr_tick)       cnt <= 4'd0;
    else if (baud_tick) cnt <= cnt + 4'd1; // Khong can if (cnt == 4'hF) cnt <= 0!
end
assign tick_last = (&cnt) & baud_tick;
```

Ngoài ra, cả `tx_tick_cnt.cnt[3:0]` (4 FF) và `tx_bit_cnt.cnt[2:0]` (3 FF) đều chuyển sang `dfxtp_1` (vì luôn được xóa đồng bộ khi `clr_baud`/`clr_bit == 1` ở `IDLE`), và bỏ điều kiện dư `baud_tick && tick_last` vì `tick_last` vốn đã được cổng AND với `baud_tick` rồi!

### Đòn 3 — Khối thu `rx_uart`: Bắt bit trực tiếp theo chỉ số & Parity nối tiếp (`-3 FFs`, `-468.3 µm²`, `-22.5%`)

**Điểm yếu cấu trúc của V1:** V1 dùng bộ dịch 9-FF `sipo.v` (dịch cả Start bit vô ích vào rồi vứt bỏ, toàn bộ 9 FF lại dùng `dfstp_1` async set-to-1 tốn `236.5 µm²`!), sau đó đẩy qua khối tổ hợp `deframe.v` nặng **`354 µm²`** (gồm bộ chọn căn lề 2:1 theo `parity_en`, bộ dịch căn lề 4:1 theo 5/6/7/8 bit, và cây XOR 8-bit song song!), rồi qua `error_check.v`, `data_b_num.v`, `stop_b_num.v` và bộ đếm 4-bit `bit_cnt` có cộng `data_b_num_out + parity_en`.

**Cải tổ triệt để của V2 trong [`rtl/rx_uart.v`](../../rtl/rx_uart.v), [`rtl/rx_controller.v`](../../rtl/rx_controller.v), [`rtl/bit_cnt.v`](../../rtl/bit_cnt.v):**

```mermaid
flowchart LR
    accTitle: RX Datapath Comparison Between V1 and V2
    accDescr: Compares V1 9-bit SIPO plus combinational deframe and error_check against V2 bit-indexed capture and 1-bit serial parity accumulator.

    subgraph rx_v1 ["⚠️ Luồng dữ liệu RX V1 (5 module thừa)"]
        v1_sipo["💾 sipo.v<br/>9 FF dfstp_1 dịch cả Start"]
        v1_deframe["⚙️ deframe.v (354 um2)<br/>Mux căn lề 2:1 + 4:1 + XOR 8-bit"]
        v1_err["🔍 error_check.v<br/>So sánh parity song song"]
        v1_buf["📦 rx_data[7:0]<br/>Thanh ghi đệm ngõ ra"]
        v1_sipo --> v1_deframe --> v1_err --> v1_buf
    end

    subgraph rx_v2 ["✅ Luồng dữ liệu RX V2 (Gọn, thấp điện)"]
        v2_cap["💾 rx_shift[bit_cnt] <= rx<br/>5 edfxtp_1 + 3 dfxtp_1"]
        v2_par["⚡ rx_par_acc <= acc ^ rx<br/>1 FF edfxtp_1 + 1 XOR2"]
        v2_buf["📦 rx_data[7:0]<br/>Chốt thẳng không cần căn lề"]
        v2_cap --> v2_buf
        v2_par --> v2_buf
    end

    classDef warning fill:#fef9c3,stroke:#ca8a04,stroke-width:2px,color:#713f12
    classDef success fill:#dcfce7,stroke:#16a34a,stroke-width:2px,color:#14532d

    class v1_sipo,v1_deframe,v1_err,v1_buf warning
    class v2_cap,v2_par,v2_buf success
```

Hãy nhìn vào **4 chi tiết kỹ thuật tinh tế** trong khối thu V2:

1. **FSM 6 trạng thái trong đúng 3 FF (`IDLE=000`, `CENTER=001`, `DATA=010`, `PARITY=011`, `STOP1=100`, `STOP2=101`):**
   - Nhờ tách rõ `DATA`, `PARITY`, `STOP1`, `STOP2`, ta xóa sạch `first_stop_sampled`, xóa `stop_b_num.v`, và mã hóa sao cho **`assign rx_busy = state[2] | state[1];`** (đúng 1 cổng OR2!).
   - `frame_error_latched` chỉ ghi tại `sample_stop1` trước khi `STOP2` đọc nó → bỏ async reset, map thẳng vào **`1` cell `edfxtp_1`**!
2. **Thu gọn bộ đếm `bit_cnt` từ 4-bit xuống 3-bit (`-1` FF, xóa bộ cộng & `data_b_num.v`):**
   - Vì pha `PARITY` đã tách ra trạng thái riêng, `bit_cnt` chỉ đếm các bit dữ liệu `0..4/5/6/7`. Điều kiện kết thúc chỉ còn đúng 1 dòng: `assign bit_last = (bit_cnt == {1'b1, data_b_num});` (nối `1'b1` trước `data_b_num[1:0]` tạo ra ngay `3'd4, 3'd5, 3'd6, 3'd7` — **0 cổng cộng, 0 bảng tra!**).
3. **Bắt bit trực tiếp theo chỉ số (`rx_shift[bit_cnt] <= rx_fsm_in`) — tối ưu đến từng bit `[7:5]` vs `[4:0]`:**
   ```verilog
   always @(posedge clk) begin
       if (start_valid) begin
           rx_shift[7:5] <= 3'b000;       // Chi can xoa 3 bit cao de zero-extend 5/6/7b!
           rx_par_acc    <= ~parity_type; // 1=Even -> init 0; 0=Odd -> init 1
       end else begin
           if (sample_data) begin
               rx_shift[bit_cnt] <= rx_fsm_in; // Moi bit thu chi lat DUNG 1 FF!
           end
           if (sample_data || sample_parity) begin
               rx_par_acc <= rx_par_acc ^ rx_fsm_in; // Tich luy parity noi tiep
           end
       end
   end
   wire parity_error = parity_en & rx_par_acc; // Xoa sach deframe + error_check!
   ```
   - **Điểm tuyệt vời ở đây:** 5 bit thấp `rx_shift[4:0]` luôn bị ghi đè trong pha `DATA` ở **mọi cấu hình 5–8 bit**, nên **không cần xóa chúng khi `start_valid`**! Khi mổ netlist Yosys V2, `rx_shift[4:0]` lập tức map thành **5 `edfxtp_1`** gọn gàng (bỏ 5 tầng mux clear!), chỉ có `rx_shift[7:5]` là `3 dfxtp_1`.
   - **Thí nghiệm A/B đối chứng bằng Yosys:** So sánh trực tiếp giữa *bắt theo chỉ số* (`rx_uart = 1,014.72 µm²`) và *dịch phải + mux căn lề 4:1* (`1,083.54 µm²`), phương án bắt theo chỉ số **nhỏ hơn `-68.8 µm²`**, đồng thời **giảm mạnh công suất động** vì ở mỗi mẫu `DATA` chỉ lật đúng 1 FF thay vì lật đồng loạt cả 8 FF như thanh ghi dịch!
4. **Tính chẵn lẻ nối tiếp 1-FF (`rx_par_acc`):**
   - **Chứng minh toán học:** Nếu `parity_type == 1` (Even), ta nạp `rx_par_acc = 0`; sau khi XOR lần lượt tất cả bit `DATA` và bit `PARITY`, nếu tổng số bit `1` chẵn thì `rx_par_acc == 0` (không lỗi), nếu lẻ thì `rx_par_acc == 1` (lỗi!). Nếu `parity_type == 0` (Odd), ta nạp `rx_par_acc = 1`; sau khi XOR hết `DATA` + `PARITY`, nếu tổng số bit `1` lẻ thì `1 ^ 1 = 0` (không lỗi), nếu chẵn thì `1 ^ 0 = 1` (lỗi!).
   - Kết quả: toàn bộ cây XOR 8-bit + logic `error_check.v` co lại còn đúng **1 cổng `XOR2` + 1 cổng `AND2`** (`parity_en & rx_par_acc`)!

### Đòn 4 — Bộ chia Baud `tx_baud_gen.v` & `rx_baud_gen.v`: Đột phá Fmax bằng Pre-Registered `{carry_q, acc_q}`

> ⚠️ **Lưu ý kiến trúc quan trọng (tại sao KHÔNG gộp `tx_baud_gen` và `rx_baud_gen`):** Sinh viên hay hỏi *"Thầy ơi, sao không dùng chung 1 bộ chia baud cho TX và RX để tiết kiệm thêm `800 µm²`?"* Câu trả lời là **tuyệt đối không!** Ở chế độ **Full-Duplex**, cạnh xuống Start bit của `rx` đến tại pha bất kỳ so với `tx`. `rx_baud_gen` phải được reset pha riêng ngay lúc `rx` rời `IDLE` để khóa tâm bit chính xác `±1 pclk`, bảo toàn dung sai tần số `±2.0%` theo Mục 7 của đặc tả `za.html`. Tối ưu giỏi là biết **ranh giới bất khả xâm phạm của đặc tả**!

**Vấn đề đường găng ở V1 (`sta_ss.log = 6.940 ns`):** Trong V1, phép cộng tích lũy phân số 4-bit nằm **ngay trên đường tổ hợp sinh ra `baud_tick`**:

```mermaid
flowchart LR
    accTitle: Baud Generator Critical Path Retiming from V1 to V2
    accDescr: Compares V1 serial fractional adder on the baud_tick critical path against V2 pre-registered carry_q moving the 4-bit adder off the critical path.

    subgraph v1_bg ["⚠️ V1: Bộ cộng 4-bit chặn ngay trước baud_tick"]
        v1_acc["💾 acc[3:0] (dfrtp_1)"] --> v1_add["⚙️ 4-bit Adder<br/>acc + div_frac"]
        v1_add -->|"carry = sum[4]"| v1_cmp["⚙️ Zero Detect + XOR<br/>(~|cnt[11:1]) & (cnt[0]^carry)"]
        v1_cnt["💾 cnt[11:0] (dfrtp_1)"] --> v1_cmp
        v1_cmp -->|"baud_tick (trễ lớn!)"| v1_ctrl["⚙️ tick_cnt → controller → FSM"]
    end

    subgraph v2_bg ["✅ V2: Tách bộ cộng ra song song, chốt trước carry_q"]
        v2_carry["💾 carry_q (dfxtp_1)"] --> v2_cmp["⚡ Zero Detect + XOR<br/>(~|cnt[11:1]) & (cnt[0]^carry_q)"]
        v2_cnt["💾 cnt[11:0] (dfxtp_1)"] --> v2_cmp
        v2_cmp -->|"baud_tick (rất nhanh!)"| v2_ctrl["⚙️ tick_cnt → controller → FSM"]
        v2_acc["💾 acc_q[3:0] (edfxtp_1)"] --> v2_add["⚙️ 4-bit Adder (song song)"]
        v2_add -.->|"chốt khi baud_tick=1"| v2_carry
    end

    classDef warning fill:#fef9c3,stroke:#ca8a04,stroke-width:2px,color:#713f12
    classDef success fill:#dcfce7,stroke:#16a34a,stroke-width:2px,color:#14532d

    class v1_acc,v1_add,v1_cmp,v1_cnt,v1_ctrl warning
    class v2_carry,v2_cmp,v2_cnt,v2_ctrl,v2_acc,v2_add success
```

**Đối chiếu mã nguồn [`rtl/tx_baud_gen.v`](../../rtl/tx_baud_gen.v) (và tương tự ở [`rtl/rx_baud_gen.v`](../../rtl/rx_baud_gen.v)):**

```verilog
// ======================== V1 (main) ========================
assign sum       = {1'b0, acc} + {1'b0, div_frac};       // Bo cong 4-bit nam tren critical path!
assign carry     = sum[4];
assign baud_tick = (~|cnt[11:1]) & (cnt[0] ^ carry);     // Phai cho carry xong moi ra baud_tick!

always @(posedge pclk or negedge presetn) begin          // 16 dfrtp_1 -> nang rst_n!
    if (~presetn)                  begin cnt <= 12'b0;   acc <= 4'b0; end
    else if (clr_baud || baud_tick) begin cnt <= div_int; acc <= clr_baud ? 4'b0 : sum[3:0]; end
    else                           cnt <= cnt - 12'd1;
end

// ======================== V2 (ppa-opt-v2) ========================
assign baud_tick = (~|cnt[11:1]) & (cnt[0] ^ carry_q);   // Doc thang tu FF carry_q -> cat dut bo cong!

always @(posedge pclk) begin                             // 13 dfxtp_1 + 4 edfxtp_1 (0 tai rst_n!)
    if (clr_baud) begin
        cnt     <= div_int;
        carry_q <= 1'b0;                                 // Tick dau: 0 + div_frac khong bao gio tran -> carry=0
        acc_q   <= div_frac;                             // Nap san tong tick 1 cho chu ky ke tiep!
    end else if (baud_tick) begin
        cnt              <= div_int;
        {carry_q, acc_q} <= {1'b0, acc_q} + {1'b0, div_frac}; // Cong song song, chot san cho tick sau
    end else begin
        cnt <= cnt - 12'd1;
    end
end
```

**Chứng minh tương đương toán học từng chu kỳ (Cycle-Accurate Proof):**

- Giả sử `div_frac = F` ($0 \le F \le 15$). Ở tick thứ $k \ge 1$ sau khi thoát `clr_baud`:
  - Trong **V1**, trước tick thứ 1, `acc = 0`, nên `sum = 0 + F = F < 16` → `carry(1) = 0`, rồi khi tick 1 nổ thì `acc` cập nhật thành `F`. Ở tick thứ 2, `sum = F + F` → `carry(2) = floor(2F / 16)`, `acc` cập nhật thành `(2F) mod 16`. Tổng quát, tại tick $k$, V1 dùng `carry(k) = floor(k·F / 16) - floor((k-1)·F / 16)`.
  - Trong **V2**, ngay khi `clr_baud == 1`, ta nạp trước `carry_q = 0` (`= carry(1)`) và `acc_q = F` (`= (1·F) mod 16`). Khi tick 1 nổ, V2 tính `{carry_q, acc_q} <= F + F`, tức chốt sẵn `carry(2)` và `(2F) mod 16` cho tick 2!
  - Bằng quy nạp toán học, **`v2.baud_tick === v1.baud_tick` ở mọi chu kỳ xung nhịp**, kể cả biên khắc nghiệt nhất `div_int = 1, div_frac = 0` (`baud_tick` phát liên tục mỗi chu kỳ `pclk` → `1,562,500 bps` @ `25 MHz`)!
- **Nghịch lý diện tích đẹp mắt:** Dù thêm `+2` FF `carry_q` (`32 → 34` FF), nhưng vì cả `34` FF đều bỏ async reset (do `clr_baud == 1` trong `IDLE` tự khởi tạo sạch) → `26 dfxtp_1` (`20.02 µm²`) + `8 edfxtp_1` (`30.03 µm²`), **tổng diện tích 2 bộ chia baud vẫn GIẢM `-63.8 µm²` (`1,672.9 → 1,609.0 µm²`)**, đồng thời tháo `32` tải khỏi cây `rst_n`!

### Đòn 5 — Thanh ghi `apb_regs.v`: Bài học Path Balancing — Cắt `-1.765 ns` chỉ bằng 6 dòng Verilog

Trong bản nháp V2 đầu tiên, sau khi rút gọn `baud_gen`, khi chạy OpenSTA ở góc `ss_100C_1v60`, một đường găng mới bất ngờ trồi lên đứng hạng #1: `spi2apb.addr_reg[2] → wr_reg_err → wr_en → tx_data_reg[0]` tốn tới **`6.305 ns`** (8 tầng cổng)!

**Nguyên nhân gốc rễ (kỹ thuật Path Balancing — Tuần 13A):**

- Trong V1 (và bản nháp V2-draft), mọi lệnh ghi thanh ghi đều đi qua **một cổng điều khiển chung**: `if (psel & penable & pwrite & !write_err)`.
- Trong khi đó, `write_err` (hay `wr_reg_err`) phải đi qua mạch `baud_zero` (NOR 12-bit + mux 2:1 chọn `pwdata`/`baud` theo `pstrb`) vốn **chỉ liên quan đến thanh ghi `BAUD`**. Việc gom chung vào `!write_err` đã vô tình bắt `TXDATA`, `CFG`, `IER` phải "xếp hàng chờ" mạch NOR 12-bit của `BAUD`!

**Ba đòn tối ưu trong [`rtl/apb_regs.v`](../../rtl/apb_regs.v) bản cuối:**

1. **Dùng chung 1 mạch kiểm tra địa chỉ 12-bit + chỉ số 3-bit:**
   - V1 viết 3 khối `case(paddr)` 12-bit riêng lẻ (đọc, kiểm tra lỗi ghi, thực thi ghi). V2 gom thành đúng **1 biểu thức hợp lệ địa chỉ dùng chung**:
     `wire [2:0] reg_idx = paddr[4:2];`
     `wire addr_valid = ~(|paddr[11:5] | |paddr[1:0] | (&reg_idx));` (chặn các địa chỉ ngoài `0x000..0x018` và địa chỉ `0x01C` vì `reg_idx == 3'b111`).
2. **Tách Read Mux 16-bit thành 8-bit + 1 cổng AND cho `BAUD[15:8]`:**
   - Vì chỉ duy nhất `BAUD` có byte cao `[15:8]` khác `0`, thay vì mux 16-bit 8:1 như V1, V2 dùng mux **8-bit** cho byte 0 (`prdata_b0`) và **1 cổng AND** cho byte 1 (`rd_baud ? baud[15:8] : 8'h00`) — cắt gần một nửa logic đường đọc!
3. **Tách 6 đường Write-Enable độc lập khỏi `wr_reg_err`:**
   ```verilog
   wire apb_wr_ok   = apb_wr & addr_valid;
   wire do_soft_rst = apb_wr_ok & (reg_idx == IDX_CTRL)   & ctrl_soft_rst;
   wire wr_txdata   = apb_wr_ok & (reg_idx == IDX_TXDATA) & tx_done & pstrb[0];
   wire wr_cfg      = apb_wr_ok & (reg_idx == IDX_CFG)    & (~busy) & pstrb[0];
   wire wr_start    = apb_wr_ok & (reg_idx == IDX_CTRL)   & (~ctrl_soft_rst) & tx_done & ctrl_start_tx;
   wire wr_baud_ok  = apb_wr_ok & (reg_idx == IDX_BAUD)   & (~busy) & (~baud_zero);
   wire wr_ier      = apb_wr_ok & (reg_idx == IDX_IER)    & pstrb[0];
   ```
   - **Kết quả đo OpenSTA (`ss_100C_1v60`) ngay lập tức:** Đường găng R2R pre-layout (không `insbuf`) tụt thẳng từ **`6.305 ns` xuống `4.540 ns`** (**`-1.765 ns`**, chỉ còn 3 tầng cổng!), và diện tích `apb_regs` còn giảm thêm **`-70.1 µm²`** vì `TXDATA`/`CFG`/`IER` không còn phải kéo dây từ mạch `baud_zero`!

### Đòn 6 — Kỷ luật An toàn 4-Trạng-Thái (`X`-Safety) khi bỏ Async Reset trên `87/158` FF

Câu hỏi quan trọng nhất khi bỏ async reset trên `55.1%` số FF là: *"Liệu giá trị bất định `X` lúc vừa cấp nguồn có lan truyền ra cổng chip hoặc làm hỏng FSM không?"*

Kỹ sư tổng hợp chuyên nghiệp chia toàn bộ thanh ghi thành **2 vùng tách bạch tuyệt đối**:

| Nhóm thanh ghi | Số FF (V2) | Loại Cell | Lý do kiến trúc & Bảo chứng `X`-Safety |
| --- | ---: | --- | --- |
| **Vùng 1: Giữ Async Reset bắt buộc** | **`71` FF** (`44.9%`) | `58 dfrtp_1` + `13 dfstp_1` | Toàn bộ `apb_regs` (`36` FF), 3 thanh ghi trạng thái FSM (`tx.state`, `rx.state`, `spi.apb_state` = `8` FF), 5 bộ đồng bộ CDC (`12` FF), và toàn bộ FF xuất thẳng ra cổng/cờ (`miso_out`, `rx_data`, `rx_done`, `parity_err`, `frame_err`, `overrun`, `rx_armed`, `reset_release_pending` = `15` FF). |
| **Vùng 2: Bỏ Async Reset (Sync Init)** | **`87` FF** (`55.1%`) | `51 dfxtp_1` + `36 edfxtp_1` | `spi2apb` datapath (`29` FF: nạp ở `cs_falling`/`bit 7`), `tx/rx_baud_gen` (`34` FF: nạp khi `clr_baud=1` ở `IDLE`), `tx/rx_tick_cnt` & `bit_cnt` (`14` FF: xóa đồng bộ ngoài pha hoạt động), `rx_shift` + `rx_par_acc` + `frame_error_latched` (`10` FF: nạp ở `start_valid`/`sample_stop1` trước khi đọc). |

> ✅ **Kiểm chứng thực nghiệm:** Không có dù chỉ `1` bit `X` thoát ra ngoài trên **cả G4 Gate-Level (`20/20` Questa)** lẫn **G8 Post-P&R SDF GLS (`60/60 + 6/6` trên cả 3 góc PVT)** khi mô phỏng bằng mô hình UDP 4-trạng-thái thật của Sky130!

---

## ⚡ Tối ưu Physical Design & Logic-to-Silicon: Cách V2 xóa sạch 87 lỗi Slew và giảm 57.9% Clock Power

Nếu chỉ sửa RTL mà giữ nguyên tệp `tinytapeout_g7/src/config.json` của V1, bạn mới chỉ khai thác được **một nửa** tiềm năng PPA. Bốn điều chỉnh vật lý có cơ sở phân tích báo cáo trong `config.json` của V2 mới là đòn kết liễu đưa chip tới **0 vi phạm tuyệt đối trên cả 9 góc PVT**:

### 1. Chuyển `SYNTH_STRATEGY` từ `"DELAY 4"` sang `"AREA 0"`

| Thông số ABC (`06-yosys-synthesis`) | V1 (`DELAY 4`) | V2 (`AREA 0`) | Tác động vật lý |
| --- | ---: | ---: | --- |
| Số cổng tổ hợp ABC | `828` gates | **`565` gates** (`-31.8%`) | Giảm mạnh độ phức tạp định tuyến |
| Diện tích tổ hợp ABC | `5,465.24 µm²` | **`3,344.46 µm²`** (`-38.8%`) | Giải phóng `2,120 µm²` vùng core |
| Buffer tổng hợp (`class:buffer`) | `100` cells (`475.5 µm²`) | **`7` cells (`35.0 µm²`)** | Không bơm thừa cell `_2`/`_4` khi clock là `40 ns` |

### 2. Thiết kế lại cây xung nhịp (CTS): Từ `49× clkbuf_16` sang `37× clkbuf_4`

Trong Sky130HD, **`sky130_fd_sc_hd__clkbuf_16` có diện tích `25.02 µm²` — to bằng đúng 1 Flip-Flop `dfrtp_1`!** Ở V1, TritonCTS mặc định rải tới **`49` cell `clkbuf_16`** (`1,226 µm²`) khắp die `161 × 111 µm²` và dồn tới `16` nhánh vào chân gốc `clkbuf_0_clk/X` (`Cap = 0.1777 pF`, vi phạm `max_fanout = 10`). Vì cây clock chuyển mạch 2 lần mỗi chu kỳ `25 MHz` (hệ số hoạt động tối đa), 49 con quái vật `clkbuf_16` này đốt tới **`308.94 µW`** (`56.3%` tổng công suất cả chip!).

V2 cấu hình lại CTS chuẩn xác theo kích thước die nhỏ `1×1`:

```json
"CTS_ROOT_BUFFER": "sky130_fd_sc_hd__clkbuf_4",
"CTS_CLK_BUFFERS": ["sky130_fd_sc_hd__clkbuf_4", "sky130_fd_sc_hd__clkbuf_2"],
"CTS_MAX_CAP": 0.04,
"CTS_CLK_MAX_WIRE_LENGTH": 120,
"CTS_DISTANCE_BETWEEN_BUFFERS": 60,
"CTS_BALANCE_LEVELS": false
```

Kết quả đo trực tiếp từ netlist cuối `final/nl/tt_um_hust_apb_uart.nl.v`:

- **0 cell `clkbuf_16`**; thay bằng `37` CTS buffer + `26` load buffer đều là `clkbuf_4` (`7.51 µm²`/cell, nhỏ hơn **`3.33×`**!).
- Diện tích Clock Buffer giảm **`-63.0%`** (`1,278.7 → 473.0 µm²`).
- Công suất Clock giảm **`-57.9%`** (`308.94 → 130.00 µW`), kéo sụt áp nguồn `VPWR` giảm hơn một nửa (`47.89 → 22.69 µV`).
- Chân gốc `clkbuf_0_clk/X` chỉ còn **Fanout = `4`** (`Cap = 0.0343 pF`) → **`0` vi phạm `max_fanout` trên cả 9 góc PVT**!

### 3. Phát hiện và khóa chặt "cạm bẫy `clkdlybuf*`" của OpenROAD Resizer

Khi mổ tệp `max.rpt` ở các vòng đầu, ta phát hiện một hành vi cực kỳ nguy hiểm của OpenROAD Resizer trên Sky130HD: **công cụ tự ý chọn cell trễ 4 tầng `sky130_fd_sc_hd__clkdlybuf4s50_1` và `clkdlybuf4s25_1` làm buffer sửa fanout/wire!**

- Bằng chứng trong netlist **V1**: có tới **`22` cell `clkdlybuf4s50_1`** gắn nhãn `fanout*` và **`12` cell `clkdlybuf4s25_1`** gắn nhãn `max_cap*`/`wire*` — tổng **`34` cell trễ rác** làm chậm đường tín hiệu (ở vòng V2-R2 từng có chuỗi 3 cell `clkdlybuf4s50_1` nối tiếp gây trễ tới **`+3.836 ns`**!).
- Cách khóa dứt điểm chỉ bằng **1 dòng** trong `config.json`:
  ```json
  "EXTRA_EXCLUDED_CELLS": ["sky130_fd_sc_hd__clkdlybuf*"]
  ```
  (Vẫn giữ `dlygate4sd3_1` cho bước sửa hold chuyên dụng). Ngay lập tức, toàn bộ `34` cell `clkdlybuf*` biến mất hoàn toàn (**`0` cell**), thay bằng `buf_1/2` và `clkbuf_1/2` sạch sẽ!

### 4. Multi-Corner Resizer (`RSZ_CORNERS`) + Cắt 73.1% số cell sửa Hold

- **Tại sao V1 bị `87` lỗi `max_slew` ở `max_ss_100C_1v60` dù `nom_tt` là `0`?** Vì mặc định `"RSZ_CORNERS": null` khiến OpenROAD `RepairDesign` chỉ tối ưu ở góc `nom_tt_025C_1v80`. Slew của Sky130 ở góc chậm nóng `max_ss_100C_1v60` chậm hơn khoảng **`1.85×`** so với `nom_tt`: một net có slew `0.60 ns` ở `nom_tt` (qua giới hạn `0.75 ns`) sẽ vọt lên `1.11 ns > 0.75 ns` ở `max_ss`!
- V2 bật `"RSZ_CORNERS": ["nom_tt_025C_1v80", "max_ss_100C_1v60", "min_ff_n40C_1v95"]` cùng biên dự phòng `DESIGN_REPAIR_MAX_SLEW_PCT: 45` và `GRT_DESIGN_REPAIR_MAX_SLEW_PCT: 55` để bù phần điện dung RC tăng thêm sau Detailed Routing → **quét sạch `87 → 0` vi phạm `max_slew` trên cả 9/9 góc PVT!**
- Đồng thời, hạ `PL_RESIZER_HOLD_SLACK_MARGIN` từ `0.10 ns` xuống `0.05 ns` (vẫn giữ Hold WS `+0.0577 ns` sạch `0` vi phạm ở góc nhanh lạnh `min_ff_n40C_1v95`) đã cắt số cell `dlygate4sd3_1` từ **`108 → 29` cells (`-73.1%`, tiết kiệm `791 µm²`)**!

### So sánh trực tiếp đường găng Post-P&R R2R (`max_ss_100C_1v60`) của V1 vs V2

Nhìn vào đường găng Register-to-Register xấu nhất sau khi đã trích xuất SPEF ký sinh thật:

- **V1 (`Arrival = 8.667 ns`, `Slack = +32.052 ns`, `Fmax_R2R = 125.8 MHz`):**
  `u_tx_uart.u_baud_gen.cnt[8]` (`dfrtp_1`) → `baud_tick` + logic TX → **`hold159` (`dlygate4sd3_1`, `+1.238 ns`) → `hold160` (`dlygate4sd3_1`, `+1.135 ns`)** → `u_tx_uart.stop_cnt` (`dfrtp_1`). *(Trớ trêu ở chỗ: cả đích đến `stop_cnt` lẫn 2 cell hold `+2.373 ns` này đều bị V2 xóa sổ!)*
- **V2 (`Arrival = 8.300 ns`, `Slack = +32.378 ns`, `Fmax_R2R = 131.2 MHz`):**
  `u_rx_uart.u_rx_baud_gen.cnt[8]` (`dfxtp_1`) → cây phát hiện `0` 3 tầng (`nor4_1 → and4_1 → nand4_1`, **không còn bộ cộng 4-bit!**) → `rx_controller` → chỉ `1` `hold178` (`dlygate4sd3_1`, `+1.175 ns`) → `u_apb_uart.rx_data[7]` (`dfrtp_1`).

<details>
<summary><strong>📊 Nhật ký tiến hóa 5 vòng Physical Design của V2 (R1 → R5 Golden)</strong></summary>

| Vòng chạy | Điều chỉnh cốt lõi trong `config.json` | Stdcell Area ($\mu m^2$) | Util (%) | Power `nom_tt` ($\mu W$) | Wire ($\mu m$) | Max Slew (`max_ss`) | Max Fanout |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **V1 (`main`)** | `DELAY 4`, default CTS `clkbuf_16`, `RSZ=null` | `13,630.6` | `82.64%` | `548.9` | `31,941` | `87` | `1` |
| **V2-R1** | RTL V2 + `AREA 3` + `RSZ=[tt,ss,ff]` + `SLEW=15/10` | `11,278.3` | `68.38%` | `574.1` | `23,050` | `66` | `1` |
| **V2-R2** | `AREA 0` + CTS `clkbuf_8/4/2/1` + `SLEW=35/35` | `9,375.2` | `56.84%` | `429.3` | `21,766` | `52` | `1` |
| **V2-R3** | Cấm `clkdlybuf*` + CTS `clkbuf_4/2` + `SLEW=45/45` | `9,382.8` | `56.89%` | `419.9` | `21,742` | `3` | `1` |
| **V2-R4** | `CTS_ROOT_BUFFER: clkbuf_4` + `SLEW=30/50` | `8,969.9` | `54.39%` | `378.1` | `21,411` | `5` | `1` |
| **V2-R5 (Golden)** | `CTS_MAX_CAP: 0.04`, `WIRE: 120`, `DIST: 60`, `SLEW=45/55` | **`9,145.0`** | **`55.45%`** | **`378.9`** | **`21,429`** | **`0`** | **`0`** |

</details>

---

## 🚀 Trần tốc độ Baud & Kỷ luật kiểm chứng Sign-Off (G1 → G9)

### Hai mốc tốc độ Baud cực đại cần phân biệt rõ

Theo đặc tả `za.html` Mục 5 & Luật lỗi **E5** (cấm `div_int = 0`):

$$\text{Baud} = \frac{f_{\text{pclk}}}{16 \times \left(\text{div\_int} + \frac{\text{div\_frac}}{16}\right)}, \quad \text{với } \text{div\_int} \ge 1$$

1. **Trần đặc tả tại xung nhịp chuẩn Tiny Tapeout (`25 MHz`, `BAUD = 16'h0001`):**
   - `div_int = 1, div_frac = 0` → `baud_tick` phát mỗi chu kỳ `pclk` → `16 pclk/bit = 640.00 ns/bit` → **`1,562,500 bps` (`1.5625 Mbps`)** — gấp `13.56×` tốc độ chuẩn `115,200 bps`!
   - Được xác minh bằng testbench hộp đen mới [`tb/tb_max_baud.v`](../../tb/tb_max_baud.v) (`137/137` checks: kiểm tra E5 từ chối `0x0000`/`0xF000`, đo chính xác `640.00 ns/bit`, loopback 8 byte liên tiếp, ma trận `8E1`/`8O2`/`7E1`/`5N1`, phân số `D=1.5` ở `1.0417 Mbps`, và dung sai đồng hồ ngoài `±2.0%`) đạt **PASS trên cả RTL và Post-P&R SDF 3 góc PVT**!
2. **Trần vật lý trên silicon (`Fmax_R2R / 16`):**
   - Toàn chip `tt_um_hust_apb_uart`: **`8.20 Mbps`** (`max_ss`), **`16.06 Mbps`** (`nom_tt`), **`25.01 Mbps`** (`min_ff`).
   - Lõi IP `apb_uart` độc lập sau P&R: **`11.07 Mbps`** (`max_ss`), **`21.83 Mbps`** (`nom_tt`), **`34.61 Mbps`** (`min_ff`).

### Hai bài học kiểm chứng "đáng tiền" khi tối ưu sâu RTL

Một kỹ sư tối ưu RTL mạnh nhưng không biết kiểm chứng sẽ dễ biến tối ưu thành bug tiềm ẩn. V2 đã vượt qua trọn vẹn **G1 → G9** nhờ 2 kỹ thuật kiểm chứng chuẩn công nghiệp:

1. **Formal Equivalence (LEC) với Miter tuần tự & Mẹo `iopadmap`:**
   - Vì `spi2apb` V2 xóa `apb_start` (đẩy giao dịch APB sớm hơn 1 chu kỳ `pclk`), so sánh tổ hợp 1 chu kỳ không dùng được → V2 chứng minh bằng **SBY Sequential Miter (`abc bmc3`, `depth = 80`)** khẳng định `v1_miso === v2_miso` mọi chu kỳ và mọi giao dịch APB (lệch pha đúng 1 chu kỳ) khớp 100%!
   - Khi xóa `tx_done` FF và nối `tx_done_status = (controller.state == IDLE)`, EQY từng báo phản ví dụ giả vì nó tự tạo 2 cutpoint độc lập ở cả `controller.state` lẫn cổng ra `tx_done_status`. Chỉ cần thêm đúng 1 dòng **`iopadmap -outpad $_BUF_ A:Y o:tx_done_status`** trong [`formal/apb_uart_sky130.eqy.in`](../../formal/apb_uart_sky130.eqy.in) để cô lập chân ra → **`127/127` phân vùng toàn chip & `98/98` phân vùng `apb_uart` Post-P&R EQY đều PASS trong ≤ 10 giây!**
2. **Post-P&R SDF Gate-Level Simulation (`tcheck_set OFF` phẫu thuật cho đúng 5 FF CDC tầng 1):**
   - Tuyệt đối **không dùng `+notimingchecks`** (vì sẽ che giấu lỗi timing thật!). Chỉ tắt `$setup/$hold` cho **đúng 5 FF tầng 1 CDC** (`clk_pipe[0]`, `cs_n_pipe[0]`, `mosi_pipe[0]`, `rx_sync1`, `cts_n_sync1`) vốn nhận tín hiệu bất đồng bộ từ ngoài chip, còn **`153/158` FF đồng bộ giữ nguyên kiểm tra timing đầy đủ** → đạt **`60/60` (`1,689,819` checks) + `6/6` chip-level SDF GLS PASS, `0` lỗi timing**, cộng **`14/14` Tiny Tapeout Precheck PASS** (`0` Magic/KLayout DRC, `0` Antenna, LVS Match)!

---

## 🎓 10 Nguyên tắc vàng của người thầy Synthesis rút ra từ ca tối ưu V1 → V2

Nếu em mang 10 nguyên tắc dưới đây vào bất kỳ dự án FPGA/ASIC hay buổi phỏng vấn kỹ sư thiết kế vi mạch nào, em sẽ luôn nổi bật ở đẳng cấp khác biệt:

1. **Đo "bản đồ mỡ" trước khi sửa một dòng code:** Luôn xuất thống kê diện tích phân cấp (hierarchical area) và đường găng STA trước khi tối ưu để đánh đúng chỗ tốn nhất (`spi2apb`, `tx_uart`, `rx_uart`, `baud_gen`), không tối ưu theo cảm tính.
2. **Đọc đặc tả để tìm các "bất biến phần cứng" (Hardware Invariants):** Luật `prdata[31:16] == 0` cho phép co `spi2apb` `32 → 16b`; luật E3/E4 khóa `TXDATA/CFG` lúc phát cho phép xóa toàn bộ `piso` và `parity_latched`. **80% chiến thắng diện tích đến từ đây.**
3. **Hiểu thư viện Standard Cell mục tiêu (`sky130_fd_sc_hd`):** Biết rằng thư viện không có `edfrtp_1` giải thích tại sao bỏ async reset hợp lý vừa giảm 20% diện tích FF (`dfxtp_1`), vừa mở khóa `edfxtp_1` để xóa sạch 49 bộ mux 2:1 rời và cắt 55% tải cây reset.
4. **An toàn `X`-Safety là kỷ luật sắt:** Chỉ bỏ async reset trên thanh ghi datapath/counter có đường khởi tạo đồng bộ ưu tiên cao nhất trước mọi phép đọc; giữ nguyên async reset cho mọi FSM, CDC, thanh ghi giao tiếp bus và cổng ra.
5. **Kiểm soát mã hóa FSM thay vì phó mặc cho tool:** Yosys có thể lặng lẽ phình FSM binary thành One-Hot làm tốn thêm FF. Thiết kế Smart Binary Encoding (khai thác trực tiếp bit `state[i]` cho ngõ ra) vừa gọn FF vừa rút gọn mạch giải mã xuống 1–2 cổng.
6. **Chuyển tính toán song song thành tích lũy nối tiếp khi giao thức là nối tiếp:** UART thu/phát từng bit một; thay thanh ghi dịch + căn lề + XOR 8-bit song song (`deframe`) bằng bắt bit theo chỉ số `rx_shift[bit_cnt]` + tích lũy parity 1-FF (`rx_par_acc`) nhỏ hơn, sạch hơn và ít lật FF hơn.
7. **Retiming/Pre-register để bẻ gãy đường găng mà không thay đổi hành vi chu kỳ:** Chốt trước `{carry_q, acc_q}` trong `baud_gen` tách bộ cộng 4-bit ra khỏi `baud_tick` — đôi khi **thêm 2 FF lại giúp mạch vừa nhanh hơn vừa nhỏ hơn**.
8. **Không bao giờ gom điều kiện lỗi nặng vào đường enable chung (Path Balancing):** Tách write-enable từng thanh ghi trong `apb_regs` ra khỏi `wr_reg_err` cắt ngay `-1.765 ns` vì giải phóng `TXDATA/CFG/IER` khỏi mạch NOR 12-bit của `BAUD`.
9. **Chọn đúng chiến lược tổng hợp & thiết kế CTS phù hợp quy mô die:** Đừng dùng `DELAY 4` và `clkbuf_16` cho một mạch `25 MHz` trên die `1×1`. Giảm mật độ die từ `82.6% → 55.4%` và thu gọn CTS về `clkbuf_4/2` cắt ngay `57.9%` công suất clock và `-10.5 mm` dây đồng.
10. **Mổ netlist và báo cáo đa góc PVT để bắt bệnh tool P&R:** Luôn bật `RSZ_CORNERS` cho cả `tt/ss/ff`, kiểm tra danh sách cell được chèn để chặn các cell dị biệt (`clkdlybuf*`), và khóa lại toàn bộ công sức bằng bộ ba sign-off: **Formal LEC + Multi-corner STA + Post-P&R SDF GLS**.

<details>
<summary><strong>📋 Checklist thực chiến cho sinh viên trước mỗi vòng tối ưu PPA</strong></summary>

- [ ] Đã kiểm tra mọi bất biến từ đặc tả (`spec`) trước khi xóa bất kỳ FF hay module con nào?
- [ ] Đã phân loại rõ FF nào **bắt buộc giữ async reset** (FSM/CDC/output/regs) và FF nào **được phép bỏ async reset** (datapath/counter có sync init)?
- [ ] Đã kiểm tra netlist sau `06-yosys-synthesis` xem Yosys có tự phồng FSM sang One-Hot hoặc tạo `mux2` rời thừa không?
- [ ] Đã đọc Top-5 đường găng R2R ở góc `ss` để xem có tín hiệu chậm (adder, NOR rộng) nào bị gom nhầm vào đường enable chung không?
- [ ] Đã kiểm tra `SYNTH_STRATEGY` phù hợp với chu kỳ clock mục tiêu (tránh over-constrain bằng `DELAY 4` khi slack còn dư hàng chục `ns`)?
- [ ] Đã soi danh sách cell chèn sau P&R (`clkbuf_16`, `clkdlybuf*`, `dlygate*`) và chạy `RSZ_CORNERS` đủ cả 3 góc `tt / ss / ff`?
- [ ] Đã chứng minh tương đương bằng Formal (`EQY`/`SBY`) và mô phỏng Post-P&R SDF 3 góc (không dùng `+notimingchecks`) trước khi tuyên bố hoàn tất?

</details>

---

*Tài liệu được biên soạn trực tiếp từ mã nguồn đối chiếu git `main@925bb2e` (V1) ↔ `ppa-opt-v2` (V2), tệp Liberty `sky130_fd_sc_hd__tt_025C_1v80.lib`, báo cáo Yosys `stat.rpt`, netlist cổng thực tế, và báo cáo sign-off OpenROAD/OpenSTA 9 góc PVT của dự án `tt_um_hust_apb_uart`.*
