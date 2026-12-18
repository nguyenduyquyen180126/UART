# Xcelium xmsim -input script to dump final VCD on tb_tt_tapeout.dut
database -open waves -vcd -into sim/final_tt_tapeout.vcd
probe -create tb_tt_tapeout.dut -depth all -all -variables -database waves
run
exit
