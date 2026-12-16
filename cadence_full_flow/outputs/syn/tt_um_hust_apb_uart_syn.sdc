# ####################################################################

#  Created by Genus(TM) Synthesis Solution 21.19-s055_1 on Wed Dec 16 19:53:46 +07 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design tt_um_hust_apb_uart

create_clock -name "clk" -period 40.0 -waveform {0.0 20.0} [get_ports clk]
set_clock_transition 0.15 [get_clocks clk]
set_load -pin_load 0.0334 [get_ports {uo_out[7]}]
set_load -pin_load 0.0334 [get_ports {uo_out[6]}]
set_load -pin_load 0.0334 [get_ports {uo_out[5]}]
set_load -pin_load 0.0334 [get_ports {uo_out[4]}]
set_load -pin_load 0.0334 [get_ports {uo_out[3]}]
set_load -pin_load 0.0334 [get_ports {uo_out[2]}]
set_load -pin_load 0.0334 [get_ports {uo_out[1]}]
set_load -pin_load 0.0334 [get_ports {uo_out[0]}]
set_load -pin_load 0.0334 [get_ports {uio_out[7]}]
set_load -pin_load 0.0334 [get_ports {uio_out[6]}]
set_load -pin_load 0.0334 [get_ports {uio_out[5]}]
set_load -pin_load 0.0334 [get_ports {uio_out[4]}]
set_load -pin_load 0.0334 [get_ports {uio_out[3]}]
set_load -pin_load 0.0334 [get_ports {uio_out[2]}]
set_load -pin_load 0.0334 [get_ports {uio_out[1]}]
set_load -pin_load 0.0334 [get_ports {uio_out[0]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[7]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[6]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[5]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[4]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[3]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[2]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[1]}]
set_load -pin_load 0.0334 [get_ports {uio_oe[0]}]
group_path -weight 1.000000 -name cg_enable_group_clk -through [list \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST7272/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST7272/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST7272/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST3/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST4/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST5/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST6/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_bit_cnt_inst_dft_icg_RC_CG_HIER_INST12/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST7/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST8/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST9/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST10/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_dft_icg_RC_CG_HIER_INST11/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_rx_uart_u_rx_baud_gen_dft_icg_RC_CG_HIER_INST15/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_controller_dft_icg_RC_CG_HIER_INST17/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_dft_icg_RC_CG_HIER_INST16/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/enable]  \
  [get_pins u_dft_core/uart_top/u_apb_uart_u_tx_uart_u_baud_gen_dft_icg_RC_CG_HIER_INST20/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST/RC_CGIC_INST/GATE]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST7272/enable]  \
  [get_pins u_dft_core/uart_top/dft_icg_RC_CG_DECLONE_HIER_INST7272/RC_CGIC_INST/GATE] ]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[7]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[6]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[5]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[4]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {ui_in[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[7]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[6]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[5]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[4]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_in[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports ena]
set_input_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports rst_n]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[7]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[6]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[5]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[4]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {ui_in[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[7]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[6]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[5]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[4]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_in[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports ena]
set_input_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports rst_n]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uo_out[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_out[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 8.0 [get_ports {uio_oe[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uo_out[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_out[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -min 0.0 [get_ports {uio_oe[0]}]
set_max_fanout 10.000 [current_design]
set_max_transition 0.75 [current_design]
set_max_capacitance 0.2 [current_design]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[7]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[6]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[5]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[4]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[3]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[2]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[1]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {ui_in[0]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[7]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[6]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[5]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[4]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[3]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[2]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[1]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports {uio_in[0]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports ena]
set_driving_cell -lib_cell sky130_fd_sc_hd__inv_2 -library sky130_fd_sc_hd__ss_100C_1v60 -pin "Y" [get_ports rst_n]
set_wire_load_mode "top"
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__decap_12]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__decap_3]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__decap_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__decap_6]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__decap_8]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__diode_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__dlclkp_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__dlclkp_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__dlclkp_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_bleeder_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkbufkapwr_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkbufkapwr_16]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkbufkapwr_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkbufkapwr_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkbufkapwr_8]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkinvkapwr_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkinvkapwr_16]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkinvkapwr_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkinvkapwr_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_clkinvkapwr_8]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_decapkapwr_12]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_decapkapwr_3]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_decapkapwr_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_decapkapwr_6]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_decapkapwr_8]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_inputiso0n_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_inputiso0p_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_inputiso1n_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_inputiso1p_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_inputisolatch_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_isobufsrc_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_isobufsrc_16]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_isobufsrc_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_isobufsrc_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_isobufsrc_8]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_isobufsrckapwr_16]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_hl_isowell_tap_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_hl_isowell_tap_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_hl_isowell_tap_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_isowell_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_isowell_tap_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_isowell_tap_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__lpflow_lsbuf_lh_isowell_tap_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfbbn_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfbbn_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfbbp_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfrbp_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfrbp_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfsbp_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfsbp_2]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfxbp_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdfxbp_2]
set_dont_use false [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdlclkp_1]
set_dont_use false [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdlclkp_2]
set_dont_use false [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sdlclkp_4]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sedfxbp_1]
set_dont_use true [get_lib_cells sky130_fd_sc_hd__ss_100C_1v60/sky130_fd_sc_hd__sedfxbp_2]
set_clock_uncertainty -setup 0.25 [get_clocks clk]
set_clock_uncertainty -hold 0.1 [get_clocks clk]
