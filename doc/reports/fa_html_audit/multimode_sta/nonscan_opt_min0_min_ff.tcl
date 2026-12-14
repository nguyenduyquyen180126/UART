read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v"
link_design tt_um_hust_apb_uart
read_spef "/home/vietanh/Downloads/code/UART/UART/nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/final/spef/min/tt_um_hust_apb_uart.min.spef"
read_sdc "/home/vietanh/Downloads/code/UART/UART/nonscan_opt_full_flow/tinytapeout_nonscan_opt/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc"

set data_in [get_ports {ena rst_n ui_in[*] uio_in[*]}]
set_input_delay -min 0.0 -clock [get_clocks {clk}] $data_in
set_output_delay -min 0.0 -clock [get_clocks {clk}] [all_outputs]
puts "=== HOLD MIN R2R ==="
report_checks -from [all_registers] -to [all_registers] -path_delay min -digits 4
puts "=== HOLD MIN INPUT -> REG ==="
report_checks -from $data_in -to [all_registers] -path_delay min -digits 4
puts "=== HOLD MIN REG -> OUTPUT ==="
report_checks -from [all_registers] -to [all_outputs] -path_delay min -digits 4
puts "=== HOLD MIN OVERALL ==="
report_checks -path_delay min -digits 4
puts "=== MIN DELAY VIOLATORS ==="
report_check_types -min_delay -recovery -removal -violators -digits 4

exit
