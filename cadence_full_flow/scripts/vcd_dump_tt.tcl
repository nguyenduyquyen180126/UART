# Xcelium xmsim -input script to dump VCD on tb_tt_tapeout.dut cleanly
database -open waves -vcd -into sim/postroute_tt_tapeout.vcd
probe -create tb_tt_tapeout.dut -depth all -all -variables -database waves
run
exit
