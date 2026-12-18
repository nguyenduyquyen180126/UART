read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/tinytapeout_v3/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v"
link_design tt_um_hust_apb_uart
read_spef "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/tinytapeout_v3/runs/wokwi/final/spef/nom/tt_um_hust_apb_uart.nom.spef"
read_sdc "/home/vietanh/Downloads/code/UART/UART/opensource_v3_full_flow/tinytapeout_v3/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc"

set_case_analysis 1 [get_ports {ui_in[7] ui_in[5] rst_n}]
puts "=== SCAN SHIFT SETUP MAX ==="
report_checks -from [get_ports {ui_in[6]}] -path_delay max -digits 4
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay max -digits 4
puts "=== SCAN SHIFT HOLD MIN ==="
report_checks -from [get_ports {ui_in[6]}] -path_delay min -digits 4
report_checks -from [all_registers] -to [all_registers] -path_delay min -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay min -digits 4
puts "=== SCAN SHIFT VIOLATORS ==="
report_check_types -max_delay -min_delay -recovery -removal -max_slew -max_capacitance -max_fanout -violators -digits 4

exit
