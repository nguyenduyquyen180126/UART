module icg_miter (
    input  wire [4:0] ui_func,
    input  wire [7:0] uio_in,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    wire [7:0] uo_gold, uo_gate, uio_out_g, uio_out_s, uio_oe_g, uio_oe_s;
    gold_tt u_gold (
        .ui_in  ({3'b000, ui_func}),
        .uo_out (uo_gold),
        .uio_in (uio_in),
        .uio_out(uio_out_g),
        .uio_oe (uio_oe_g),
        .ena    (ena),
        .clk    (clk),
        .rst_n  (rst_n)
    );
    tt_um_hust_apb_uart u_gate (
        .ui_in  ({3'b000, ui_func}),
        .uo_out (uo_gate),
        .uio_in (uio_in),
        .uio_out(uio_out_s),
        .uio_oe (uio_oe_s),
        .ena    (ena),
        .clk    (clk),
        .rst_n  (rst_n)
    );
`ifdef FORMAL
    reg past_valid = 1'b0;
    always @(posedge clk) past_valid <= 1'b1;
    always @(*) begin
        if (!past_valid) assume(!rst_n);
        assert(uo_gold == uo_gate);
    end
`endif
endmodule
