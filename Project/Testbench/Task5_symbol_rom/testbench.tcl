# stop any simulation that is currently running
quit -sim

# copy the MIF folder here, because the ROM loads "./MIF/cherry_80x80.mif"
if {[file exists MIF]} {
    file delete -force -- MIF
}
file copy ../../slot_machine/MIF .

# create the default "work" library
vlib work;

# compile the Verilog source code
vlog ../../slot_machine/symbol_rom.v
# compile the Verilog code of the testbench
vlog testbench.v
# start the Simulator, including the Altera library that contains altsyncram
vsim work.testbench -Lf 220model -Lf altera_mf_ver -Lf verilog
# show waveforms specified in wave.do
do wave.do
# advance the simulation the desired amount of time
run 100 ns
