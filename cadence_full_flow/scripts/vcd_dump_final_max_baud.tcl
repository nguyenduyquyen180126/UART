# Xcelium xmsim -input script to dump final VCD on tb_max_baud.dut (1.5625 Mbps)
database -open waves -vcd -into sim/final_max_baud.vcd
probe -create tb_max_baud.dut -depth all -all -variables -database waves
run
exit
