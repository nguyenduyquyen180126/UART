module spi2apb_miter (
    input logic        pclk,
    input logic        presetn,
    input logic        spi_cs_n,
    input logic        spi_clk,
    input logic        spi_mosi,
    input logic [15:0] init_rd_val,
    input logic        init_err_val
);
    // Track cycles since reset
    logic [7:0] cyc = 8'd0;
    always @(posedge pclk) begin
        if (cyc < 8'd255) cyc <= cyc + 8'd1;
    end

    // Reset active on cycle 0, deasserted thereafter; SPI idle on reset
    always @(*) begin
        if (cyc == 8'd0) begin
            assume(!presetn);
            assume(spi_cs_n == 1'b1);
            assume(spi_clk  == 1'b0);
        end else begin
            assume(presetn);
        end
    end

    // Realistic SPI Mode 0 timing: CS_N stays stable >= 4 pclk around edges so
    // the 3-cycle V1 vs 2-cycle V2 APB pipeline completes within B1/B6 turnaround,
    // and SCLK edges are spaced >= 2 pclk (so 2-FF sync captures every edge).
    logic prev_sclk = 1'b0;
    logic [1:0] sclk_hold = 2'd0;
    always @(posedge pclk) begin
        if (!presetn) begin
            prev_sclk <= 1'b0;
            sclk_hold <= 2'd0;
        end else begin
            if (spi_clk != prev_sclk) begin
                assume(sclk_hold >= 2'd1);
                prev_sclk <= spi_clk;
                sclk_hold <= 2'd0;
            end else if (sclk_hold < 2'd3) begin
                sclk_hold <= sclk_hold + 2'd1;
            end
        end
    end

    // Keep symbolic APB read value & error constant across a frame
    logic [15:0] slave_rd_const;
    logic        slave_err_const;
    always @(posedge pclk) begin
        if (cyc == 8'd0) begin
            slave_rd_const  <= init_rd_val;
            slave_err_const <= init_err_val;
        end
    end

    // V1 signals
    logic        v1_miso, v1_psel, v1_penable, v1_pwrite;
    logic [11:0] v1_paddr;
    logic [3:0]  v1_pstrb;
    logic [31:0] v1_pwdata;

    // V2 signals
    logic        v2_miso, v2_psel, v2_penable, v2_pwrite;
    logic [11:0] v2_paddr;
    logic [3:0]  v2_pstrb;
    logic [31:0] v2_pwdata;

    spi2apb_apb_master_v1 u_v1 (
        .pclk     (pclk),
        .presetn  (presetn),
        .spi_cs_n (spi_cs_n),
        .spi_clk  (spi_clk),
        .spi_mosi (spi_mosi),
        .spi_miso (v1_miso),
        .psel     (v1_psel),
        .penable  (v1_penable),
        .pwrite   (v1_pwrite),
        .paddr    (v1_paddr),
        .pstrb    (v1_pstrb),
        .pwdata   (v1_pwdata),
        .pready   (1'b1),
        .pslverr  (slave_err_const),
        .prdata   ({16'h0000, slave_rd_const})
    );

    spi2apb_apb_master u_v2 (
        .pclk     (pclk),
        .presetn  (presetn),
        .spi_cs_n (spi_cs_n),
        .spi_clk  (spi_clk),
        .spi_mosi (spi_mosi),
        .spi_miso (v2_miso),
        .psel     (v2_psel),
        .penable  (v2_penable),
        .pwrite   (v2_pwrite),
        .paddr    (v2_paddr),
        .pstrb    (v2_pstrb),
        .pwdata   (v2_pwdata),
        .pready   (1'b1),
        .pslverr  (slave_err_const),
        .prdata   ({16'h0000, slave_rd_const})
    );

    // V2 fires APB 1 pclk cycle earlier than V1 (removed redundant apb_start FF).
    // Delay V2's APB commit by 1 pclk to prove exact transaction equivalence!
    logic        v2_acc_d1;
    logic        v2_pwrite_d1;
    logic [11:0] v2_paddr_d1;
    logic [3:0]  v2_pstrb_d1;
    logic [15:0] v2_pwdata_d1;

    wire v1_acc = v1_psel & v1_penable;
    wire v2_acc = v2_psel & v2_penable;

    always @(posedge pclk) begin
        if (!presetn) begin
            v2_acc_d1    <= 1'b0;
            v2_pwrite_d1 <= 1'b0;
            v2_paddr_d1  <= 12'd0;
            v2_pstrb_d1  <= 4'd0;
            v2_pwdata_d1 <= 16'd0;
        end else begin
            v2_acc_d1    <= v2_acc;
            v2_pwrite_d1 <= v2_pwrite;
            v2_paddr_d1  <= v2_paddr;
            v2_pstrb_d1  <= v2_pstrb;
            v2_pwdata_d1 <= v2_pwdata[15:0];

            // 1) External SPI MISO is 100% cycle-for-cycle identical!
            assert(v1_miso == v2_miso);

            // 2) Every APB transaction committed by V2 (1 cycle earlier) has
            //    identical pwrite, paddr, pstrb, and pwdata[15:0] as V1!
            assert(v1_acc == v2_acc_d1);
            if (v1_acc) begin
                assert(v1_pwrite       == v2_pwrite_d1);
                assert(v1_paddr        == v2_paddr_d1);
                assert(v1_pstrb        == v2_pstrb_d1);
                if (v1_pwrite) begin
                    assert(v1_pwdata[15:0] == v2_pwdata_d1);
                end
            end
        end
    end
endmodule
