`timescale 1ns/1ps
// Tiny Tapeout 1x1 wrapper for SPI-to-APB UART (Cadence Full-Scan DFT + ICG Edition).
// Core 14 RTL modules remain 100% untouched.
`default_nettype none

module uart_dft_core (
    input  wire clk,
    input  wire rst_n,
    input  wire rx,
    input  wire cts_n,
    input  wire spi_cs_n,
    input  wire spi_sclk,
    input  wire spi_mosi,
    output wire tx,
    output wire rts_n,
    output wire spi_miso,
    output wire tx_done_status,
    output wire rx_done_status,
    output wire parity_err_status,
    output wire irq,
    input  wire dft_se,
    input  wire dft_si,
    output wire dft_so
);
    wire _unused_dft = &{dft_se, dft_si, 1'b0};
    assign dft_so = 1'b0;

    top_uart #(
        .CLK_FREQ(25_000_000)
    ) uart_top (
        .pclk             (clk),
        .presetn          (rst_n),
        .spi_cs_n         (spi_cs_n),
        .spi_sclk         (spi_sclk),
        .spi_mosi         (spi_mosi),
        .spi_miso         (spi_miso),
        .cts_n            (cts_n),
        .rx               (rx),
        .tx               (tx),
        .rts_n            (rts_n),
        .irq              (irq),
        .tx_done_status   (tx_done_status),
        .rx_done_status   (rx_done_status),
        .parity_err_status(parity_err_status)
    );
endmodule

module tt_um_hust_apb_uart (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    wire spi_miso;
    wire tx;
    wire rts_n;
    wire irq;
    wire tx_done_status;
    wire rx_done_status;
    wire parity_err_status;

    // Tiny Tapeout DFT pin muxing (doc/specs/za.html):
    //   ui_in[5] = scan_en, ui_in[6] = scan_in, ui_in[7] = test_mode, uo_out[7] = scan_out.
    // test_mode == 0 gates both effective scan_en -> 0 and scan_out -> 0.
    wire scan_en_pin = ui_in[5];
    wire scan_in_pin = ui_in[6];
    wire test_mode   = ui_in[7];
    wire eff_scan_en;
    wire scan_out_raw;
    wire scan_out_gated;

    assign eff_scan_en    = test_mode & scan_en_pin;
    assign scan_out_gated = test_mode & scan_out_raw;

    uart_dft_core u_dft_core (
        .clk              (clk),
        .rst_n            (rst_n),
        .rx               (ui_in[0]),
        .cts_n            (ui_in[1]),
        .spi_cs_n         (ui_in[2]),
        .spi_sclk         (ui_in[3]),
        .spi_mosi         (ui_in[4]),
        .tx               (tx),
        .rts_n            (rts_n),
        .spi_miso         (spi_miso),
        .tx_done_status   (tx_done_status),
        .rx_done_status   (rx_done_status),
        .parity_err_status(parity_err_status),
        .irq              (irq),
        .dft_se           (eff_scan_en),
        .dft_si           (scan_in_pin),
        .dft_so           (scan_out_raw)
    );

    assign uo_out = {
        scan_out_gated,     // [7] DFT scan_out (0 whenever test_mode == 0)
        irq,                // [6]
        parity_err_status,  // [5]
        rx_done_status,     // [4]
        tx_done_status,     // [3]
        spi_miso,           // [2]
        rts_n,              // [1]
        tx                  // [0]
    };
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;

    wire _unused = &{ena, uio_in, 1'b0};
endmodule

`default_nettype wire
