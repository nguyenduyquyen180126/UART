// Complete Sky130A HD Scan-DFF techmap rules (tied functional mode: SCD=0, SCE=0)
// Covers all DFF types emitted by Yosys dfflibmap including clock-enable edfxtp_1 -> sedfxtp_1.

module sky130_fd_sc_hd__dfrtp_1 (input CLK, input D, input RESET_B, output Q);
  sky130_fd_sc_hd__sdfrtp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .RESET_B(RESET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfrtp_2 (input CLK, input D, input RESET_B, output Q);
  sky130_fd_sc_hd__sdfrtp_2 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .RESET_B(RESET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfrtp_4 (input CLK, input D, input RESET_B, output Q);
  sky130_fd_sc_hd__sdfrtp_4 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .RESET_B(RESET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfstp_1 (input CLK, input D, input SET_B, output Q);
  sky130_fd_sc_hd__sdfstp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .SET_B(SET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfstp_2 (input CLK, input D, input SET_B, output Q);
  sky130_fd_sc_hd__sdfstp_2 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .SET_B(SET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfstp_4 (input CLK, input D, input SET_B, output Q);
  sky130_fd_sc_hd__sdfstp_4 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .SET_B(SET_B), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfxtp_1 (input CLK, input D, output Q);
  sky130_fd_sc_hd__sdfxtp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfxtp_2 (input CLK, input D, output Q);
  sky130_fd_sc_hd__sdfxtp_2 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__dfxtp_4 (input CLK, input D, output Q);
  sky130_fd_sc_hd__sdfxtp_4 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .SCD(1'b0), .SCE(1'b0), .Q(Q)
  );
endmodule

module sky130_fd_sc_hd__edfxtp_1 (input CLK, input D, input DE, output Q);
  sky130_fd_sc_hd__sedfxtp_1 _TECHMAP_REPLACE_ (
    .CLK(CLK), .D(D), .DE(DE), .SCD(1'b0), .SCE(1'b0), .Q(Q)
  );
endmodule
