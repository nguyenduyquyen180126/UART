read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/g5_dft_scan/icg_ab_gate/tt_icg_scan.v"
link_design tt_um_hust_apb_uart
read_sdc "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/sdc/tt_um_v3_prepnr.sdc"
check_setup -verbose
report_checks -path_delay max -digits 3
report_checks -path_delay min -digits 3
report_checks -to [get_ports {uo_out[1]}] -digits 3
report_wns -digits 3
report_power -digits 6
exit
