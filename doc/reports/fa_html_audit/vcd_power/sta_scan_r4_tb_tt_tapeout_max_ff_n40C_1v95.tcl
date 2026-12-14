read_liberty "/home/vietanh/.ciel/ciel/sky130/versions/792ef67037d74c8c51811eab3ce23cf793491296/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__ff_n40C_1v95.lib"
read_verilog "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/nl/tt_um_hust_apb_uart.nl.v"
link_design tt_um_hust_apb_uart
read_spef "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/spef/max/tt_um_hust_apb_uart.max.spef"
read_sdc "/home/vietanh/Downloads/code/UART/UART/scan_dff_full_flow/tinytapeout_scan/runs/wokwi/final/sdc/tt_um_hust_apb_uart.sdc"
set_case_analysis 0 [get_ports {ui_in[5] ui_in[6] ui_in[7]}]
read_vcd -scope "tb_tt_tapeout/dut" "/tmp/fa_html_audit_work/scan_r4_tb_tt_tapeout.vcd"
puts "=== ACTIVITY ANNOTATION ==="
report_activity_annotation
puts "=== VCD POWER (max_ff_n40C_1v95) ==="
report_power -digits 6
exit
