# =============================================================================
# Modus 23.12 Final Post-Layout ATPG + Fault Coverage + Serial Vector Export
# Usage: modus -batch -no_gui -files scripts/run_modus_atpg_final.tcl -log reports/final/modus_final.log
# =============================================================================

set_db workdir outputs/final/modus_work
set WORKDIR [get_db workdir]

set_option stdout summary
set ::env(CDS_LIC_REPORT) yes
source $::env(Install_Dir)/bin/64bit/test_checks.tcl
set STOP_ON_MSG_SEV ERROR
set LOGDIR $WORKDIR/testresults/logs

file delete -force $WORKDIR/tbdata
file delete -force $WORKDIR/testresults
file mkdir $WORKDIR

build_model \
    -cell tt_um_hust_apb_uart \
    -techlib /PDK/sky130_fd_sc_hd/verilog/primitives.v,/PDK/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v \
    -definemacro FUNCTIONAL,UNIT_DELAY=#1 \
    -designsource outputs/final/tt_um_hust_apb_uart_final.v \
    -allowmissingmodules no \
    -messagecounteach 100

check_log log_build_model

build_testmode \
    -testmode FULLSCAN \
    -assignfile outputs/syn/modus_atpg/tt_um_hust_apb_uart.FULLSCAN.pinassign \
    -modedef FULLSCAN

check_log log_build_testmode_FULLSCAN

report_test_structures \
    -testmode FULLSCAN \
    -reportscanchain all

check_log log_report_test_structures_FULLSCAN

verify_test_structures \
    -messagecount TSV-016=10,TSV-024=10,TSV-315=10,TSV-027=10 \
    -testmode FULLSCAN

check_log log_verify_test_structures_FULLSCAN

build_faultmodel -includedynamic no
check_log log_build_faultmodel

create_logic_tests \
    -experiment final_atpg \
    -testmode FULLSCAN

check_log log_create_logic_tests_FULLSCAN_final_atpg

report_fault_statistics -experiment final_atpg -testmode FULLSCAN

write_vectors \
    -inexperiment final_atpg \
    -testmode FULLSCAN \
    -language verilog \
    -scanformat serial

check_log log_write_vectors_FULLSCAN_final_atpg

commit_tests \
    -inexperiment final_atpg \
    -testmode FULLSCAN

check_log log_commit_tests_FULLSCAN_final_atpg

exit
