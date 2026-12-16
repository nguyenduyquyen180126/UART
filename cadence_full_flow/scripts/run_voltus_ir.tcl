# =============================================================================
# Voltus 23.14 Step 12: Static IR-Drop Signoff (Real VCD + Vectorless, TT 25C 1.8V)
# Usage: voltus -stylus -batch -cpus 4 -no_gui -files scripts/run_voltus_ir.tcl -log reports/final/voltus_ir.log
# =============================================================================

file mkdir reports/final outputs/final/pgv_techonly \
    reports/final/voltus_pwr_vcd reports/final/voltus_ir_vcd \
    reports/final/voltus_pwr_vectorless reports/final/voltus_ir_vectorless

set_multi_cpu_usage -local_cpu 4

# --- 1. Load Signoff Physical + MMMC + Netlist + DEF + SPEF ---
read_physical -lefs { \
    /PDK/sky130_fd_sc_hd/techlef/sky130_fd_sc_hd__nom.tlef \
    /PDK/sky130_fd_sc_hd/lef/sky130_fd_sc_hd.lef \
}
read_mmmc scripts/mmmc.tcl
read_netlist outputs/final/tt_um_hust_apb_uart_final.v -top tt_um_hust_apb_uart
init_design
read_def outputs/final/tt_um_hust_apb_uart_final.def
read_spef outputs/final/tt_um_hust_apb_uart_ss.spef.gz -rc_corner rc_max
read_spef outputs/final/tt_um_hust_apb_uart_tt.spef.gz -rc_corner rc_nom
read_spef outputs/final/tt_um_hust_apb_uart_ff.spef.gz -rc_corner rc_min

# --- 2. Build SKY130 Tech-Only PGV Library (VPWR=1.8V, VGND=0V, 25C) ---
set_pg_library_mode \
    -cell_type techonly \
    -extraction_tech_file /PDK/sky130qrc.tch \
    -power_pins {VPWR 1.8} \
    -ground_pins {VGND} \
    -bulk_power_pins {VPB 1.8} \
    -bulk_ground_pins {VNB} \
    -default_power_voltage 1.8 \
    -temperature 25
write_pg_library -out_dir outputs/final/pgv_techonly

set tech_cl [file normalize outputs/final/pgv_techonly/techonly.cl]
if {![file exists $tech_cl]} {
    set cl_cand [lsort [glob -nocomplain outputs/final/pgv_techonly/*.cl]]
    if {[llength $cl_cand] > 0} {
        set tech_cl [file normalize [lindex $cl_cand 0]]
    } else {
        error "No techonly PGV .cl library generated under outputs/final/pgv_techonly"
    }
}
puts "=== Using tech PGV library: $tech_cl ==="
set_db power_grid_libraries [list $tech_cl]

# --- 3. Configure Rail Analysis BEFORE set_pg_nets (avoids view-change reset) ---
set_rail_analysis_config \
    -method static \
    -accuracy xd \
    -analysis_view av_func_tt \
    -power_grid_libraries [list $tech_cl] \
    -temperature 25 \
    -enable_rlrp_analysis true \
    -enable_reff_analysis true

set_pg_nets -net VPWR -voltage 1.8 -threshold 1.62 -force
set_pg_nets -net VGND -voltage 0.0 -threshold 0.18 -force
set_rail_analysis_domain -domain_name PD_ALL -power_nets {VPWR} -ground_nets {VGND} -threshold 0.1
set_power_pads -net VPWR -format xy -file scripts/vpwr_pads.pp
set_power_pads -net VGND -format xy -file scripts/vgnd_pads.pp

# =============================================================================
# Run 1: Real VCD Static IR-Drop (sim/final_tt_tapeout.vcd, tb_tt_tapeout/dut)
# =============================================================================
puts "=== RUN 1/2: Starting Voltus Static Power + IR-Drop (Real VCD) ==="
set_power_output_dir reports/final/voltus_pwr_vcd
set_db power_method static
set_db power_write_static_currents true

read_activity_file -reset
read_activity_file -format VCD -scope tb_tt_tapeout/dut sim/final_tt_tapeout.vcd
propagate_activity
report_power -view av_func_tt -out_file reports/final/voltus_pwr_vcd/power_vcd.rpt

set pti_vcd [lsort [glob -nocomplain reports/final/voltus_pwr_vcd/*.ptiavg]]
puts "=== VCD .ptiavg files: $pti_vcd ==="
if {[llength $pti_vcd] == 0} {
    error "No *.ptiavg generated in reports/final/voltus_pwr_vcd"
}
set_power_data -reset
set_power_data -format current $pti_vcd
report_rail -type domain -output_dir reports/final/voltus_ir_vcd PD_ALL

# =============================================================================
# Run 2: Vectorless Static IR-Drop (av_func_tt default switching activity)
# =============================================================================
puts "=== RUN 2/2: Starting Voltus Static Power + IR-Drop (Vectorless) ==="
set_power_output_dir reports/final/voltus_pwr_vectorless
set_db power_method static
set_db power_write_static_currents true

read_activity_file -reset
propagate_activity
report_power -view av_func_tt -out_file reports/final/voltus_pwr_vectorless/power_vectorless.rpt

set pti_vec [lsort [glob -nocomplain reports/final/voltus_pwr_vectorless/*.ptiavg]]
puts "=== Vectorless .ptiavg files: $pti_vec ==="
if {[llength $pti_vec] == 0} {
    error "No *.ptiavg generated in reports/final/voltus_pwr_vectorless"
}
set_power_data -reset
set_power_data -format current $pti_vec
report_rail -type domain -output_dir reports/final/voltus_ir_vectorless PD_ALL

puts "=== Voltus Static IR-Drop Signoff Completed ==="
exit
