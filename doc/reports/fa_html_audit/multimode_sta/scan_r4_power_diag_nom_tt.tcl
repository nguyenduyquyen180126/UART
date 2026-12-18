read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v"
link_design tt_um_hust_apb_uart
read_spef "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/spef/nom/tt_um_hust_apb_uart.nom.spef"
read_sdc "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc"

puts {=== POWER: case_analysis 0 on ui_in[5,7] only (ui_in[6] active) ===}
set_case_analysis 0 [get_ports {ui_in[5] ui_in[7]}]
report_power -digits 6
puts {=== POWER: case_analysis 0 on ui_in[5,6,7] ===}
set_case_analysis 0 [get_ports {ui_in[6]}]
report_power -digits 6

exit
