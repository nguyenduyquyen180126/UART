module eqy_func_top (
    input  wire [4:0] ui_func,
    input  wire       scan_in_unused,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    tt_um_hust_apb_uart dut (
        .ui_in  ({1'b0, scan_in_unused, 1'b0, ui_func}),
        .uo_out (uo_out),
        .uio_in (uio_in),
        .uio_out(uio_out),
        .uio_oe (uio_oe),
        .ena    (ena),
        .clk    (clk),
        .rst_n  (rst_n)
    );
endmodule
