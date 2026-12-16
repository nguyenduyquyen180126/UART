##############################################################################################################
#####  
#####                                       Pegasus LVS COMPARISON
#####  
#####  Version                       :   24.11-s021
#####  NVN Run Start                 :   Wed Dec 16 20:20:14 2026
#####  Comparison Report File        :   tt_um_hust_apb_uart.lvsrpt.cls
#####  Top Cell                      :   tt_um_hust_apb_uart  <vs>  tt_um_hust_apb_uart
#####  
#####                                :      @     @
#####                                :       @   @ 
#####                                :        @ @  
#####  Run Result                    :     MISMATCH
#####                                :        @ @  
#####                                :       @   @ 
#####                                :      @     @
#####  
#####  Run Summary                   :   [ERROR] Parameter Mismatches
#####                                :   [WARN]  Top Cell Has Extra Pins
#####                                :   [INFO]  Some Sections Have Been Truncated
#####                                :   [INFO]  Connectivity Matches
#####                                :   [INFO]  Unconnected Corresponding Top Cell Pin(s) Exists
#####  
#####  Layout Design                 :   outputs/final/tt_um_hust_apb_uart.gds (GDSII)
#####  Layout File                   :   tt_um_hust_apb_uart.net (cdl)
#####  Schematic File                :   /PDK/sky130_fd_sc_hd/cdl/sky130_fd_sc_hd.cdl (cdl)
#####  Schematic File                :   outputs/final/tt_um_hust_apb_uart_lvs.v (verilog)
#####  Rules File                    :   /home/tanh_k67/uart_cadence_full_flow/scripts/pegasus_lvs_extra.pvl
#####  Pin Swap File                 :   tt_um_hust_apb_uart.lvsrpt.cps
#####  
#####  NVN CPU Time                  :   0h 0m 1s - (1s)                 
#####  NVN Exec Time                 :   0h 0m 1s - (1s)                 
#####  NVN Peak Memory Usage         :   524.54MB
#####  
##############################################################################################################


##############################################################################################################
#
#                                            CELL MATCH STATISTICS                                            
#
##############################################################################################################

Cell Statistic Descriptions                  | Count
---------------------------------------------+----------
Cells matched                                |         0
Cells expanded                               |         0
Cells not run                                |         0
Cells which mismatch                         |         1
---------------------------------------------+----------
Total                                        |         1


Cell Statistic Detail                        | Count
---------------------------------------------+----------
Cells with parameter mismatches              |         1
Cells with mismatched instance subtypes      |         0
Cells that have been blackboxed              |         0


##############################################################################################################
#
#                                             CELL MATCH SUMMARY                                              
#
##############################################################################################################

                    | Initial Pins |  Compare Pins  |           | 
Cell                | lay  :  sch  |  lay  :  sch   | Status    | Detail
--------------------+------+-------+-------+--------+-----------+---------------------------------------------
tt_um_hust_apb_uart |   45 :    45 |    29 :     29 | mismatch  | extra pins, parameter mismatches, truncated


##############################################################################################################
#
#                                                  LVS RULES                                                  
#
##############################################################################################################

Command Line LVS Rule Values
----------------------------

    layout_primary                          tt_um_hust_apb_uart {-top_cell tt_um_hust_apb_uart}
    layout_path                             outputs/final/tt_um_hust_apb_uart.gds {-gds
                                            outputs/final/tt_um_hust_apb_uart.gds}
    layout_format                           GDSII {-gds outputs/final/tt_um_hust_apb_uart.gds}
    schematic_primary                       tt_um_hust_apb_uart {-source_top_cell tt_um_hust_apb_uart}
    schematic_path                          outputs/final/tt_um_hust_apb_uart_lvs.v {-source_verilog
                                            outputs/final/tt_um_hust_apb_uart_lvs.v}
    schematic_format                        VERILOG {-source_verilog outputs/final/tt_um_hust_apb_uart_lvs.v}
    schematic_path                          /PDK/sky130_fd_sc_hd/cdl/sky130_fd_sc_hd.cdl {-source_verilog
                                            outputs/final/tt_um_hust_apb_uart_lvs.v}
    schematic_format                        CDL {-source_verilog outputs/final/tt_um_hust_apb_uart_lvs.v}

LVS Rules Given in the Rules File
---------------------------------

    layout_path                             ./sky130_fd_sc_ls__bufinv_16.gds
    layout_format                           gdsii
    layout_primary                          sky130_fd_sc_ls__bufinv_16
    lvs_black_box                           cap_vpp_02p4x04p6_m1m2_noshield -grey
    lvs_black_box                           cap_vpp_04p4x04p6_m1m2_noshield -grey
    lvs_black_box                           cap_vpp_04p4x04p6_m1m2m3_shieldl1 -grey
    lvs_black_box                           cap_vpp_08p6x07p8_m1m2_noshield -grey
    lvs_black_box                           cap_vpp_08p6x07p8_m1m2m3_shieldl1 -grey
    lvs_black_box                           cap_vpp_08p6x07p8_m1m2m3_shieldl1m5_floatm4 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_l1m1m2_shieldpom3 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_l1m1m2m3_shieldm4 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_l1m1m2m3_shieldpom4 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_l1m1m2m3m4_shieldm5 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_l1m1m2m3m4_shieldpom5 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_m1m2_noshield -grey
    lvs_black_box                           cap_vpp_11p5x11p7_m1m2m3_shieldl1 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_m1m2m3m4_shieldl1m5 -grey
    lvs_black_box                           cap_vpp_11p5x11p7_m1m2m3m4_shieldm5 -grey
                                             
    lvs_cdn_flow_options                    -cdl_use_scale
    lvs_reduce_split_gates                  no  
    lvs_recognize_gates                     -none
    lvs_reduce                              yes -parallel_mos
    lvs_reduce                              yes -series_mos
    lvs_check_property                      MP L l
    lvs_check_property                      MP W w
    lvs_check_property                      MN L l
    lvs_check_property                      MN W w
    lvs_check_property                      R W W
    lvs_check_property                      R L L
    lvs_check_property                      C L L
    lvs_check_property                      C W W
    lvs_report_file                         tt_um_hust_apb_uart.lvsrpt
    lvs_short_equivalent_nodes              yes
    lvs_map_device                          M ( special_nfet_01v8 ) MN ( nfet_01v8 ) -source 
    lvs_generic_device                      C ( cap_vpp_02p4x04p6_m1m2_noshield ) [ PLUS = C0 MINUS = C1 BULK
                                            = B ] -source
    lvs_generic_device                      C ( cap_vpp_04p4x04p6_m1m2_noshield ) [ PLUS = C0 MINUS = C1 BULK
                                            = B ] -source
    lvs_generic_device                      C ( cap_vpp_04p4x04p6_m1m2m3_shieldl1 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_08p6x07p8_m1m2_noshield ) [ PLUS = C0 MINUS = C1 BULK
                                            = B ] -source
    lvs_generic_device                      C ( cap_vpp_08p6x07p8_m1m2m3_shieldl1 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_08p6x07p8_m1m2m3_shieldl1m5_floatm4 ) [ PLUS = C0
                                            MINUS = C1 BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_l1m1m2_shieldpom3 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_l1m1m2m3_shieldm4 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_l1m1m2m3_shieldpom4 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_l1m1m2m3m4_shieldm5 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_l1m1m2m3m4_shieldpom5 ) [ PLUS = C0 MINUS =
                                            C1 BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_m1m2_noshield ) [ PLUS = C0 MINUS = C1 BULK
                                            = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_m1m2m3_shieldl1 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_m1m2m3m4_shieldl1m5 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    lvs_generic_device                      C ( cap_vpp_11p5x11p7_m1m2m3m4_shieldm5 ) [ PLUS = C0 MINUS = C1
                                            BULK = B ] -source
    text_depth                              -primary

Default LVS Rule Values
-----------------------

    lvs_abort                               -softchk no
    lvs_abort                               -supply_error no
    lvs_abort                               -check_device_for_property_rule no
    lvs_abort                               -missing_hcell no
    lvs_abort                               -erc_error yes
    lvs_abort                               -inconsistent_reduction yes
    layout_case_sensitive                   no
    // layout_cpf_file                       
    // schematic_cpf_file                    
    schematic_case_sensitive                no
    // hcell_file                            
    // hcell                                 
    // lvs_exclude_hcell                     
    // lvs_gen_hcells                        
    // lvs_delete_cell                       
    lvs_push_devices                        yes
    lvs_push_devices_properties             no
    lvs_netlist                             yes -substrate_comment
    lvs_netlist                             yes -box_contents
    lvs_netlist                             yes -unnamed_box_pins
    lvs_netlist                             no -allow_inconsistent_model
    lvs_netlist                             yes -properties_comment
    // lvs_write_netlist                     
    // lvs_write_netlist_reduced             
    // lvs_delete_cell_pin                   
    // lvs_interposer                        
    lvs_spice                               yes -allow_floating_pins
    lvs_spice                               yes -allow_duplicate_subcircuit_names
    lvs_spice                               no  -conditional_ldd
    lvs_spice                               no  -prefer_pins
    lvs_spice                               no  -override_globals
    lvs_spice                               no  -redefine_param
    lvs_spice                               no  -replicate_devices
    lvs_spice                               no  -replicate_devices_enhanced
    lvs_spice                               yes -slash_is_space
    lvs_spice                               yes -keep_back_slash
    lvs_spice                               no  -allow_unquoted_strings
    lvs_spice                               no  -allow_inline_parameters
    lvs_spice                               no  -calculate_mos_area
    lvs_spice                               no  -strict_wl
    lvs_spice                               no  -cull_primitive_subcircuits
    lvs_spice                               no  -ignore_option_scale
    lvs_spice                               no  -show_neg_param_warning
    lvs_spice                               no  -scale_x_parameters
    lvs_spice                               yes -strict_subckts_order
    lvs_spice                               no  -ignore_higher_include_for_inst_master
    lvs_spice                               no  -ignore_black_box_connect
    // lvs_spice_option                      
    lvs_reverse_wl                          no
    // lvs_spice_multiplier_name             
                                             
    lvs_compare_case                        no
    lvs_cname                               no  -cell
    lvs_cname                               yes -pin
    lvs_cname                               yes -net
    lvs_cname                               no  -instance
    lvs_non_user_name                       -port "^[0-9]+$"
    lvs_non_user_name                       -net  "^[0-9]+$"
    // lvs_non_user_name                    -instance 
    lvs_out_of_range_exclude_zero           no
    // lvs_group_models                      
    lvs_strict_subtypes                     no
    lvs_exact_subtypes                      no
    lvs_preserve_box_ports                  no
    // lvs_cpoint                            
    // lvs_power_name                        
    // lvs_ground_name                       
    // lvs_cell_list                         
    // lvs_device_type                       
    lvs_auto_pin_swap                       yes -swap_threshold 4000000
    lvs_swap_non_cpoint_pins                yes
    // lvs_swap_pins                         
    lvs_all_cap_pins_swappable              no
    lvs_builtin_device_pin_swap             yes
    // lvs_join_nets                         
    lvs_ignore_ports                        no
    lvs_compare_port_names                  no
    lvs_find_shorts                         no
    lvs_global_sigs_are_ports               yes
    lvs_discard_pins                        no
    lvs_break_ambig_max                     32
    lvs_filter                              no  -bipolar
    lvs_filter                              no  -capacitors
    lvs_filter                              no  -diodes
    lvs_filter                              no  -mos
    lvs_filter                              no  -resistors
    // lvs_filter_option                     
    // lvs_filter_device                     
    // lvs_filter_device_keep_net            
    lvs_reduction_priority                  -parallel
    lvs_derive_logic                        yes -sram
    lvs_derive_logic                        no  -dram
    lvs_derive_logic                        no  -rom
    // lvs_recognize_gates_tolerance         
    lvs_reduce                              yes -parallel_bipolar
    lvs_reduce                              yes -parallel_caps
    lvs_reduce                              yes -series_caps
    lvs_reduce                              yes -parallel_diodes
    lvs_reduce                              no  -series_diodes
    lvs_reduce                              yes -parallel_resistors
    lvs_reduce                              yes -series_resistors
    // lvs_reduce_device                     
    // lvs_reduce_do_not_merge               
    lvs_expand_on_device_climbing           no
    lvs_expand_unbalanced_cells             yes
    lvs_expand_cell_on_error                no
    // lvs_check_all_properties_by_name      
    // lvs_property_map                      
    // lvs_transfer_property                 
    lvs_report_max                          50 -mismatched_net_limit 100
    lvs_warn_max                            50
    lvs_inconsistent_reduction_threshold    1000000
    // lvs_report_opt                        
    lvs_report_units                        yes
    lvs_keep_data                           no
    lvs_keep_source_cells                   no
    lvs_create_match_db                     no
    unit                                    -length u
    unit                                    -resistance ohm
    unit                                    -capacitance pf
    lvs_verilog_bus_map_by_position         no
    lvs_verilog_keep_backslash              no
    lvs_verilog_detect_buses                no
    lvs_do_not_normalize                    no
    input_scale                             1000
    virtual_connect                         no  -colon
    virtual_connect                         yes -semicolon_as_colon
    virtual_connect                         -depth primary
    // virtual_connect                      -name 
    virtual_connect                         no -report
    virtual_connect                         no -incremental
    lvs_preserve_parameterized_cells        no
    lvs_check_color                         no
    // lvs_schematic_color_path              
    // lvs_assign_conflict_layer             
    // lvs_conflict_layer_check             
    lvs_check_color_label                   no
    // lvs_preserve_cells                    
    port                                    -depth -primary
    lvs_high_shorts_max                     10000000

Effective LVS Rule Values
-------------------------

    lvs_swap_non_cpoint_pins                yes -unbound_pin_threshold 10000
    layout_path                             outputs/final/tt_um_hust_apb_uart.gds
    layout_format                           GDSII
    layout_primary                          tt_um_hust_apb_uart
    lvs_recognize_gates                     -none


##############################################################################################################
#
#                                               CELL COMPARISON                                               
#
##############################################################################################################

                              ##################################################
                              #                                                #
                              #       ------->>> $ MISMATCH $ <<<-------       #
                              #                                                #
                              # tt_um_hust_apb_uart  <vs>  tt_um_hust_apb_uart #
                              #                                                #
                              #              CONNECTIVITY MATCHES              #
                              #              PARAMETER MISMATCHES              #
                              #                   EXTRA PINS                   #
                              #                                                #
                              ##################################################
                              # * Some sections truncated                      #
                              ##################################################

+===[tt_um_hust_apb_uart]=====================================================================================
|                                                 STATISTICS                                                  
+=============================================================================================================


                       |        Original        |        Reduced        |     Unmatched     
Cell                   |    lay     :    sch    |    lay    :    sch    |   lay   :   sch
-----------------------+------------+-----------+-----------+-----------+---------+---------
MP [4 pins]            |            :           |           :           |         :         
 MP(PFET_01V8_HVT)     |     *4,836 :     4,605 |     4,605 :     4,605 |       0 :        0
MN [4 pins]            |            :           |           :           |         :         
 MN(NFET_01V8)         |     *4,834 :     4,655 |     4,605 :     4,605 |       0 :        0
-----------------------+------------+-----------+-----------+-----------+---------+---------
Total                  |      9,670 :     9,260 |     9,210 :     9,210 |       0 :        0
=======================+============+===========+===========+===========+=========+=========
Pins                   |            :           |        29 :        29 |       0 :        0
Nets                   |            :           |     4,776 :     4,776 |       0 :        0
=======================+============+===========+===========+===========+=========+=========

+===[tt_um_hust_apb_uart]=====================================================================================
|                                      DEVICES REMOVED DURING REDUCTION                                       
+=============================================================================================================


                       |     Parallel      |      Series       |     Deleted Nets     
Cell                   |   lay   :   sch   |   lay   :   sch   |    lay    :   sch
-----------------------+---------+---------+---------+---------+-----------+----------
MP [4 pins]            |         :         |         :         |           :          
 MP(PFET_01V8_HVT)     |     231 :       - |       - :       - |         0 :         0
MN [4 pins]            |         :         |         :         |           :          
 MN(NFET_01V8)         |     181 :       2 |      48 :      48 |        48 :        48
-----------------------+---------+---------+---------+---------+-----------+----------

+===[tt_um_hust_apb_uart]=====================================================================================
|                                           INITIAL CORRESPONDENCES                                           
+=============================================================================================================

Type | Name
-----+--------------------------------------------------------------------------------------------------------
Pin  | clk ena<unconnected> rst_n ui_in[0] ui_in[1] ui_in[2] ui_in[3] ui_in[4] ui_in[5] ui_in[6] ui_in[7]
     | uio_in[0]<unconnected> uio_in[1]<unconnected> uio_in[2]<unconnected> uio_in[3]<unconnected>
     | uio_in[4]<unconnected> uio_in[5]<unconnected> uio_in[6]<unconnected> uio_in[7]<unconnected> uo_out[0]
     | uo_out[1] uo_out[2] uo_out[3] uo_out[4] uo_out[5] uo_out[6] uo_out[7] VGND VPWR


+===[tt_um_hust_apb_uart]=====================================================================================
|                                                 EXTRA PINS                                                  
+=============================================================================================================

Side | Pins
-----+--------------------------------------------------------------------------------------------------------
Lay  | uio_out[4] uio_out[3] uio_out[2] uio_out[1] uio_out[0] uio_oe[7] uio_oe[6] uio_oe[5] uio_oe[4]
     | uio_oe[3] uio_oe[2] uio_oe[1] uio_oe[0] uio_out[7] uio_out[6] uio_out[5]


+===[tt_um_hust_apb_uart]=====================================================================================
|                                       MISMATCHED INSTANCE PARAMETERS                                        
+====================================================================================================truncated


                 Merged Instance Detail                  
=========+=====================+=========================
         |                     | 
Side     | Master Instance     | Instances
---------+---------------------+----------------(midl 11)
Lay      | <X522/M13>          | X522/M13
         |                     +-------------------------
         |                     | X522/M11
         |                     +-------------------------
         |                     | X522/M12
         |                     +-------------------------
         |                     | X522/M10
---------+---------------------+----------------(midl 21)
Lay      | <X522/M26>          | X522/M26
         |                     +-------------------------
         |                     | X522/M24
         |                     +-------------------------
         |                     | X522/M27
         |                     +-------------------------
         |                     | X522/M25
---------+---------------------+----------------(midl 37)
Lay      | <X536/M13>          | X536/M13
         |                     +-------------------------
         |                     | X536/M10
         |                     +-------------------------
         |                     | X536/M11
         |                     +-------------------------
         |                     | X536/M12
---------+---------------------+----------------(midl 47)
Lay      | <X536/M24>          | X536/M24
         |                     +-------------------------
         |                     | X536/M26
         |                     +-------------------------
         |                     | X536/M27
         |                     +-------------------------
         |                     | X536/M25


Layout Instance                               | Schematic Instance                                                                  | Parameter Error 
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 1)
X522/M2 @(45.920,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI42 MN(NFET_01V8)        |                 
W: 0.36 u                                     | w: 360000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 2)
X522/M5 @(47.655,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI20 MN(NFET_01V8)        |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 3)
X522/M3 @(46.445,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI655 MN(NFET_01V8)       |                 
W: 0.36 u                                     | w: 360000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 4)
X522/M4 @(47.055,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI654 MN(NFET_01V8)       |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 5)
X522/M0 @(45.015,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI24 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 6)
X522/M9 @(50.465,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI657 MN(NFET_01V8)       |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 7)
X522/M8 @(50.105,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI656 MN(NFET_01V8)       |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 8)
X522/M1 @(45.435,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI23 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+----------(mip 9)
X522/M6 @(48.595,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI46 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 10)
X522/M7 @(49.015,40.695) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI44 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 11)
<X522/M13> @(52.260,40.695) MN(NFET_01V8)     | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI653 MN(NFET_01V8)       |                 
w: 2.6 u                                      | w: 2.6e+06 u                                                                        | 99.9999%        
l: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 12)
X522/M18 @(46.975,42.525) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI662 MP(PFET_01V8_HVT)   |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 13)
X522/M17 @(46.385,42.525) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI664 MP(PFET_01V8_HVT)   |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 14)
X522/M23 @(50.525,41.945) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI659 MP(PFET_01V8_HVT)   |                 
W: 1 u                                        | w: 1e+06 u                                                                          | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 15)
X522/M22 @(50.105,41.945) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI658 MP(PFET_01V8_HVT)   |                 
W: 1 u                                        | w: 1e+06 u                                                                          | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 16)
X522/M19 @(47.655,41.945) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI19 MP(PFET_01V8_HVT)    |                 
W: 1 u                                        | w: 1e+06 u                                                                          | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 17)
X522/M14 @(45.015,42.305) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI22 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 18)
X522/M15 @(45.375,42.305) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI21 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 19)
X522/M20 @(48.595,41.975) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI47 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 20)
X522/M21 @(49.145,41.975) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI45 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 21)
<X522/M26> @(51.840,41.945) MP(PFET_01V8_HVT) | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI660 MP(PFET_01V8_HVT)   |                 
w: 4 u                                        | w: 4e+06 u                                                                          | 99.9999%        
l: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 22)
X522/M16 @(45.905,42.525) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST0/RC_CGIC_INST/MI43 MP(PFET_01V8_HVT)    |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 23)
X721/M1 @(56.035,24.375) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/FE_OFC33_n_473/MMIN0 MN(NFET_01V8)     |                 
W: 0.52 u                                     | w: 520000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 24)
X721/M0 @(55.595,24.375) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/FE_OFC33_n_473/MMIN1 MN(NFET_01V8)     |                 
W: 0.52 u                                     | w: 520000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 25)
X721/M3 @(56.035,25.835) MP(PFET_01V8_HVT)    | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/FE_OFC33_n_473/MMIP0 MP(PFET_01V8_HVT) |                 
W: 0.79 u                                     | w: 790000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 26)
X721/M2 @(55.595,25.835) MP(PFET_01V8_HVT)    | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/FE_OFC33_n_473/MMIP1 MP(PFET_01V8_HVT) |                 
W: 0.79 u                                     | w: 790000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 27)
X536/M2 @(54.820,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI42 MN(NFET_01V8)        |                 
W: 0.36 u                                     | w: 360000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 28)
X536/M5 @(53.085,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI20 MN(NFET_01V8)        |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 29)
X536/M3 @(54.295,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI655 MN(NFET_01V8)       |                 
W: 0.36 u                                     | w: 360000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 30)
X536/M4 @(53.685,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI654 MN(NFET_01V8)       |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 31)
X536/M0 @(55.725,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI24 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 32)
X536/M9 @(50.275,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI657 MN(NFET_01V8)       |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 33)
X536/M8 @(50.635,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI656 MN(NFET_01V8)       |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 34)
X536/M1 @(55.305,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI23 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 35)
X536/M6 @(52.145,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI46 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 36)
X536/M7 @(51.725,51.105) MN(NFET_01V8)        | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI44 MN(NFET_01V8)        |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 37)
<X536/M13> @(48.480,51.105) MN(NFET_01V8)     | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI653 MN(NFET_01V8)       |                 
w: 2.6 u                                      | w: 2.6e+06 u                                                                        | 99.9999%        
l: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 38)
X536/M18 @(53.765,49.275) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI662 MP(PFET_01V8_HVT)   |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 39)
X536/M17 @(54.355,49.275) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI664 MP(PFET_01V8_HVT)   |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 40)
X536/M23 @(50.215,49.855) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI659 MP(PFET_01V8_HVT)   |                 
W: 1 u                                        | w: 1e+06 u                                                                          | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 41)
X536/M22 @(50.635,49.855) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI658 MP(PFET_01V8_HVT)   |                 
W: 1 u                                        | w: 1e+06 u                                                                          | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 42)
X536/M19 @(53.085,49.855) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI19 MP(PFET_01V8_HVT)    |                 
W: 1 u                                        | w: 1e+06 u                                                                          | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 43)
X536/M14 @(55.725,49.495) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI22 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 44)
X536/M15 @(55.365,49.495) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI21 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 45)
X536/M20 @(52.145,49.825) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI47 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 46)
X536/M21 @(51.595,49.825) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI45 MP(PFET_01V8_HVT)    |                 
W: 0.64 u                                     | w: 640000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 47)
<X536/M24> @(49.740,49.855) MP(PFET_01V8_HVT) | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI660 MP(PFET_01V8_HVT)   |                 
w: 4 u                                        | w: 4e+06 u                                                                          | 99.9999%        
l: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 48)
X536/M16 @(54.835,49.275) MP(PFET_01V8_HVT)   | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST1/RC_CGIC_INST/MI43 MP(PFET_01V8_HVT)    |                 
W: 0.42 u                                     | w: 420000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 49)
X1179/M2 @(96.220,23.905) MN(NFET_01V8)       | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/RC_CGIC_INST/MI42 MN(NFET_01V8)        |                 
W: 0.36 u                                     | w: 360000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
----------------------------------------------+-------------------------------------------------------------------------------------+---------(mip 50)
X1179/M5 @(94.485,23.905) MN(NFET_01V8)       | u_dft_core/uart_top/dft_icg_RC_CG_HIER_INST2/RC_CGIC_INST/MI20 MN(NFET_01V8)        |                 
W: 0.65 u                                     | w: 650000 u                                                                         | 99.9999%        
L: 0.15 u                                     | l: 150000 u                                                                         | 99.9999%        
++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
++++++ Section truncated to 50 issues, adjust this using the lvs_report_max rule +++++++++++++++++++++++++++++
++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++




##############################################################################################################
#
#                                                END OF REPORT                                                
#
##############################################################################################################

