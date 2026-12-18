read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/g4_synth_gls/apb_uart_scan_sky130.v"
link_design apb_uart
read_sdc "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/g4_synth_gls/apb_uart_pre_sdf.sdc"
report_checks -to [get_ports {rts_n}] -digits 4
write_sdf -divider . "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/g4_synth_gls/apb_uart_scan_ss.sdf"
exit
