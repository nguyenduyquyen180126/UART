// =============================================================================
// Conformal LEC 24.10 - Step 7: Golden RTL vs Final Post-P&R Signoff Netlist
// Usage: lec -XL -NOGui -NoColor -LOGfile reports/final/lec_final.log -Dofile scripts/run_lec_final.do
// =============================================================================

set log file reports/final/lec_final.log -replace
set dofile abort exit

read library -Verilog -define FUNCTIONAL -both \
    /PDK/sky130_fd_sc_hd/verilog/primitives.v \
    /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v

read design -Verilog2k -golden -root tt_um_hust_apb_uart \
    rtl/bit_cnt.v \
    rtl/tick_cnt.v \
    rtl/rx_baud_gen.v \
    rtl/rx_controller.v \
    rtl/rx_uart.v \
    rtl/tx_bit_cnt.v \
    rtl/tx_tick_cnt.v \
    rtl/tx_baud_gen.v \
    rtl/tx_controller.v \
    rtl/tx_uart.v \
    rtl/apb_regs.v \
    rtl/apb_uart.v \
    rtl/spi2apb.v \
    rtl/top_uart.v \
    rtl/tt_um_hust_apb_uart.v

read design -Verilog2k -revised -root tt_um_hust_apb_uart \
    outputs/final/tt_um_hust_apb_uart_final.v

add pin constraints 0 ui_in[7] -both

set flatten model -gated_clock
set flatten model -seq_constant

set system mode lec

add compared points -all
compare

report design data
report verification
report unmapped points
report compared points
report compare data -class nonequivalent

usage
exit -force
