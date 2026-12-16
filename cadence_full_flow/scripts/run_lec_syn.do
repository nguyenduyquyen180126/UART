// =============================================================================
// Conformal LEC 24.10 - Step 4: Golden RTL vs Post-Synthesis Full-Scan + ICG
// Usage: lec -XL -NOGui -NoColor -LOGfile reports/lec_syn.log -Dofile scripts/run_lec_syn.do
// =============================================================================

set log file reports/lec_syn.log -replace
set dofile abort exit

// Read SKY130 HD functional Verilog cell models for both Golden and Revised
read library -Verilog -define FUNCTIONAL -both \
    /PDK/sky130_fd_sc_hd/verilog/primitives.v \
    /PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v

// Golden: Pure-RTL tt_um_hust_apb_uart + 14 untouched core RTL files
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

// Revised: Genus Post-Synthesis Full-Scan + ICG gate netlist
read design -Verilog2k -revised -root tt_um_hust_apb_uart \
    outputs/syn/tt_um_hust_apb_uart_syn.v

// Constrain test_mode (ui_in[7]) = 0 -> disables scan_en and masks scan_out
add pin constraints 0 ui_in[7] -both

// Enable sequential clock-gating merging so ICG (sdlclkp) matches RTL enable FFs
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
