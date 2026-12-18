read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ss_100C_1v60.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v"
link_design tt_um_hust_apb_uart
read_spef "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/spef/max/tt_um_hust_apb_uart.max.spef"
read_sdc "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc"

set_case_analysis 1 [get_ports {ui_in[7] ui_in[5]}]
puts "=== SCAN SHIFT SETUP MAX (ALL) ==="
report_checks -path_delay max -fields {slew cap input_pins nets fanout} -digits 4
puts {=== SCAN SHIFT SETUP (SI ui_in[6] -> FF, FF -> FF, FF -> SO uo_out[7]) ===}
report_checks -from [get_ports {ui_in[6]}] -path_delay max -digits 4
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay max -digits 4
puts "=== SCAN SHIFT HOLD MIN (ALL) ==="
report_checks -path_delay min -fields {slew cap input_pins nets fanout} -digits 4
puts "=== SCAN SHIFT HOLD R2R ==="
report_checks -from [all_registers] -to [all_registers] -path_delay min -digits 4
puts "=== SCAN SHIFT HOLD FROM SI / TO SO ==="
report_checks -from [get_ports {ui_in[6]}] -path_delay min -digits 4
report_checks -to [get_ports {uo_out[7]}] -path_delay min -digits 4
puts "=== SCAN SHIFT ALL VIOLATORS ==="
report_check_types -max_delay -min_delay -recovery -removal -max_slew -max_capacitance -max_fanout -violators -digits 4
puts "=== SCAN SHIFT POWER ==="
report_power -digits 6

exit
