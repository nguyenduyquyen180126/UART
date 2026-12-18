`timescale 1ns/1ps

// =============================================================================
// Module: tb_scan_chain
// Description: Black-box DFT Full-Scan Verification Testbench for tt_um_hust_apb_uart.
//   Pins per doc/specs/za.html:
//     ui_in[5] = scan_en, ui_in[6] = scan_in, ui_in[7] = test_mode, uo_out[7] = scan_out.
//   Zero internal DUT hierarchical references -> runs identically in G4/G5 functional GLS
//   and G8 Post-P&R full-timing SDF GLS (nom_tt, max_ss, min_ff).
//   Tests:
//     1) 158-bit Shift-In / Shift-Out integrity (all-0, all-1, 0xAA/0x55, PRBS)
//     2) Capture cycle (test_mode=1, scan_en=0 -> 1 clk) switches to functional D path
//     3) Circular non-destructive scan readback (158 cycles) + functional 1.5625 Mbps resume
//     4) test_mode=0 isolation while toggling scan_en/scan_in during 1.5625 Mbps UART
// =============================================================================
module tb_scan_chain;

    localparam integer PCLK_NS   = 40;
    localparam integer SPI_HALF  = 200;
    localparam integer CHAIN_LEN = 158;

    reg  [7:0] ui_in;
    wire [7:0] uo_out;
    reg  [7:0] uio_in;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;
    reg        ena;
    reg        clk;
    reg        rst_n;

    reg        loopback_en;
    reg        rx_ext;
    reg        cts_n;
    reg        spi_cs_n;
    reg        spi_sclk;
    reg        spi_mosi;
    reg        scan_en;
    reg        scan_in;
    reg        test_mode;

    wire uart_tx    = uo_out[0];
    wire spi_miso   = uo_out[2];
    wire tx_done_w  = uo_out[3];
    wire rx_done_w  = uo_out[4];
    wire scan_out_w = uo_out[7];

    always @(*) begin
        ui_in[0] = loopback_en ? uart_tx : rx_ext;
        ui_in[1] = cts_n;
        ui_in[2] = spi_cs_n;
        ui_in[3] = spi_sclk;
        ui_in[4] = spi_mosi;
        ui_in[5] = scan_en;
        ui_in[6] = scan_in;
        ui_in[7] = test_mode;
    end

    tt_um_hust_apb_uart dut (
        .ui_in  (ui_in),
        .uo_out (uo_out),
        .uio_in (uio_in),
        .uio_out(uio_out),
        .uio_oe (uio_oe),
        .ena    (ena),
        .clk    (clk),
        .rst_n  (rst_n)
    );

    initial begin
        clk = 1'b0;
        forever #(PCLK_NS/2) clk = ~clk;
    end

    integer checks, fails;

    task chk;
        input cond;
        input [8*96-1:0] msg;
        begin
            checks = checks + 1;
            if (cond !== 1'b1) begin
                fails = fails + 1;
                $display("  [FAIL @ %0t] %0s", $time, msg);
            end
        end
    endtask

    task spi_xfer;
        input         rw;
        input  [3:0]  idx;
        input  [31:0] wdata;
        output [31:0] rdata;
        output [7:0]  st;
        reg [55:0] mosi_v, miso_v;
        integer b;
        begin
            mosi_v = {{rw, 3'b000, idx}, 8'h00, wdata, 8'h00};
            miso_v = 56'h0;
            spi_cs_n = 1'b0;
            #(SPI_HALF);
            for (b = 55; b >= 0; b = b - 1) begin
                spi_mosi = mosi_v[b];
                #(SPI_HALF);
                spi_sclk = 1'b1;
                #2;
                miso_v[b] = spi_miso;
                #(SPI_HALF - 2);
                spi_sclk = 1'b0;
            end
            spi_mosi = 1'b0;
            #(SPI_HALF);
            spi_cs_n = 1'b1;
            repeat (6) @(negedge clk);
            rdata = miso_v[39:8];
            st    = miso_v[7:0];
        end
    endtask

    // Shift in 'pat_in' while shifting out previous chain contents into 'pat_out'
    task scan_shift_vec;
        input  [CHAIN_LEN-1:0] pat_in;
        input                  check_x;
        output [CHAIN_LEN-1:0] pat_out;
        integer i;
        begin
            if (clk !== 1'b0) @(negedge clk);
            #2;
            test_mode = 1'b1;
            scan_en   = 1'b1;
            for (i = 0; i < CHAIN_LEN; i = i + 1) begin
                scan_in = pat_in[i];
                #5;
                pat_out[i] = scan_out_w;
                if (check_x && scan_out_w !== 1'b0 && scan_out_w !== 1'b1) begin
                    fails = fails + 1;
                    $display("  [FAIL @ %0t] scan_out X/Z during shift bit %0d: %b", $time, i, scan_out_w);
                end
                @(posedge clk);
                @(negedge clk);
            end
            scan_en = 1'b0;
            scan_in = 1'b0;
        end
    endtask

    reg [CHAIN_LEN-1:0] pat_a, pat_b, pat_c, pat_zeros, pat_ones;
    reg [CHAIN_LEN-1:0] obs_vec, cap_vec;
    reg [31:0] rdata;
    reg [7:0]  st;
    integer    k, wait_cyc;

    initial begin
        clk         = 1'b0;
        rst_n       = 1'b0;
        ena         = 1'b1;
        uio_in      = 8'h00;
        loopback_en = 1'b0;
        rx_ext      = 1'b1;
        cts_n       = 1'b0;
        spi_cs_n    = 1'b1;
        spi_sclk    = 1'b0;
        spi_mosi    = 1'b0;
        scan_en     = 1'b0;
        scan_in     = 1'b0;
        test_mode   = 1'b0;
        checks      = 0;
        fails       = 0;

        pat_zeros = {CHAIN_LEN{1'b0}};
        pat_ones  = {CHAIN_LEN{1'b1}};
        for (k = 0; k < CHAIN_LEN; k = k + 1) begin
            pat_a[k] = k[0];
            pat_b[k] = ~k[0];
            pat_c[k] = ((k * 7 + 3) % 5 < 2) ? 1'b1 : 1'b0;
        end

        repeat (8) @(negedge clk);
        chk(uo_out[7] === 1'b0, "scan_out low during reset with test_mode=0");
        rst_n = 1'b1;
        repeat (6) @(negedge clk);

        $display("=== [1] 158-bit Scan Chain Shift-In / Shift-Out Integrity ===");
        scan_shift_vec(pat_a, 1'b0, obs_vec);
        scan_shift_vec(pat_b, 1'b1, obs_vec);
        chk(obs_vec === pat_a, "158-bit checkerboard 0101... shifted cleanly through all 158 FFs");
        scan_shift_vec(pat_c, 1'b1, obs_vec);
        chk(obs_vec === pat_b, "158-bit checkerboard 1010... shifted cleanly through all 158 FFs");
        scan_shift_vec(pat_ones, 1'b1, obs_vec);
        chk(obs_vec === pat_c, "158-bit pseudo-random vector shifted cleanly through all 158 FFs");
        scan_shift_vec(pat_zeros, 1'b1, obs_vec);
        chk(obs_vec === pat_ones, "158-bit all-ones vector shifted cleanly (no stuck-at-0)");
        scan_shift_vec(pat_zeros, 1'b1, obs_vec);
        chk(obs_vec === pat_zeros, "158-bit all-zeros vector shifted cleanly (no stuck-at-1)");

        $display("=== [2] Scan Capture Cycle (test_mode=1, scan_en=0 -> 1 clk) ===");
        // Chain currently holds all zeros; release scan_en for 1 capture edge with rst_n=1, rx=1, cs_n=1
        if (clk !== 1'b0) @(negedge clk);
        #2;
        test_mode = 1'b1;
        scan_en   = 1'b0;
        @(posedge clk); // 1 Capture cycle
        @(negedge clk);
        scan_shift_vec(pat_zeros, 1'b1, cap_vec);
        chk(cap_vec !== pat_zeros, "Capture cycle loaded live functional D inputs (chain != all-0)");
        chk((^cap_vec) === 1'b0 || (^cap_vec) === 1'b1, "Capture vector contains zero X/Z bits");

        $display("=== [3] Circular Non-Destructive Readback (Exact 158-FF Length) & Functional Resume ===");
        if (clk !== 1'b0) @(negedge clk);
        #2;
        test_mode = 1'b0;
        scan_en   = 1'b0;
        rst_n     = 1'b0;
        repeat (5) @(negedge clk);
        rst_n     = 1'b1;
        repeat (5) @(negedge clk);

        // Configure BAUD=0x0001 (1.5625 Mbps) via SPI
        spi_xfer(1'b1, 4'h5, 32'h0000_0001, rdata, st);
        chk(st === 8'h00, "SPI write BAUD=0x0001 accepted");
        spi_xfer(1'b1, 4'h2, 32'h0000_0003, rdata, st);
        chk(st === 8'h00, "SPI write CFG=8N1 accepted");

        // Circular scan shift: feed scan_out back into scan_in for exactly 158 cycles
        if (clk !== 1'b0) @(negedge clk);
        #2;
        test_mode = 1'b1;
        scan_en   = 1'b1;
        for (k = 0; k < CHAIN_LEN; k = k + 1) begin
            #5;
            scan_in = scan_out_w;
            obs_vec[k] = scan_out_w;
            @(posedge clk);
            @(negedge clk);
        end
        scan_en   = 1'b0;
        scan_in   = 1'b0;
        test_mode = 1'b0;
        repeat (4) @(negedge clk);

        chk(obs_vec !== pat_zeros, "Circular scan read non-zero architectural state");
        spi_xfer(1'b0, 4'h5, 32'h0, rdata, st);
        chk(rdata === 32'h0000_0001 && st === 8'h00,
            "BAUD=0x0001 preserved bit-for-bit after 158-cycle circular scan");

        $display("=== [4] test_mode=0 Isolation Stress During 1.5625 Mbps Loopback ===");
        loopback_en = 1'b1;
        spi_xfer(1'b1, 4'h0, 32'h0000_00C3, rdata, st);
        spi_xfer(1'b1, 4'h3, 32'h0000_0001, rdata, st);
        wait_cyc = 0;
        while ((rx_done_w !== 1'b1 || tx_done_w !== 1'b1) && wait_cyc < 500) begin
            @(negedge clk);
            // Deliberately assert scan_en=1 and toggle scan_in while test_mode=0!
            test_mode = 1'b0;
            scan_en   = 1'b1;
            scan_in   = wait_cyc[0];
            chk(scan_out_w === 1'b0, "scan_out remains forced 0 when test_mode=0");
            wait_cyc = wait_cyc + 1;
        end
        @(negedge clk);
        scan_en = 1'b0;
        scan_in = 1'b0;
        chk(wait_cyc < 500 && rx_done_w === 1'b1 && tx_done_w === 1'b1,
            "1.5625 Mbps UART loopback unaffected by scan_en/scan_in toggling when test_mode=0");
        spi_xfer(1'b0, 4'h1, 32'h0, rdata, st);
        chk(rdata === 32'h0000_00C3, "Received 0xC3 cleanly under test_mode=0 isolation");

        $display("\n======================================================================");
        $display("TB_SCAN_CHAIN SUMMARY: CHECKS=%0d FAIL=%0d", checks, fails);
        $display("======================================================================");
        if (fails != 0)
            $fatal(1, "tb_scan_chain FAILED with %0d error(s)", fails);
        $display("PASS: tb_scan_chain all checks passed!");
        $finish;
    end

    initial begin
        #5_000_000;
        $fatal(1, "tb_scan_chain watchdog timeout");
    end

endmodule
