# =============================================================================
# Innovus 21.19 Fast Export for Pegasus LVS Netlist + Port-Labeled Merged GDSII
# Usage: innovus -stylus -no_gui -files scripts/export_lvs_and_gds.tcl -log reports/final/export_lvs_gds.log < /dev/null
# =============================================================================

set_multi_cpu_usage -local_cpu 4
read_db db/final_signoff.db

# Attach well-bias VPB/VNB pins for transistor-level CDL LVS only
connect_global_net VPWR -type pg_pin -pin_base_name VPB -inst_base_name *
connect_global_net VGND -type pg_pin -pin_base_name VNB -inst_base_name *

write_netlist outputs/final/tt_um_hust_apb_uart_lvs.v \
    -phys -include_pg -exclude_leaf_cells -export_top_pg_nets \
    -exclude_insts_of_cells {sky130_fd_sc_hd__fill_1 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_8 sky130_fd_sc_hd__tapvpwrvgnd_1 sky130_fd_sc_hd__diode_2}

write_stream outputs/final/tt_um_hust_apb_uart.gds \
    -map_file scripts/sky130_streamOut.map \
    -lib_name DesignLib \
    -unit 1000 \
    -mode all \
    -merge {/PDK/sky130_fd_sc_hd/gds/sky130_fd_sc_hd.gds}

exit
