onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -label clk -radix binary /testbench/clk
add wave -label reset -radix binary /testbench/reset
add wave -label enable -radix binary /testbench/enable
add wave -label random_out -radix binary /testbench/random_out

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 100
configure wave -valuecolwidth 60
configure wave -timelineunits ns

update
WaveRestoreZoom {0 ps} {200 ns}
