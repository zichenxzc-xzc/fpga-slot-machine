onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -label clk -radix binary /testbench/clk
add wave -label reset -radix binary /testbench/reset
add wave -label spin -radix binary /testbench/spin

add wave -divider LFSR
add wave -label random_out -radix binary /testbench/random_out
add wave -label lfsr_enable -radix binary /testbench/lfsr_enable

add wave -divider Reels
add wave -label reel1 -radix binary /testbench/reel1
add wave -label reel2 -radix binary /testbench/reel2
add wave -label reel3 -radix binary /testbench/reel3
add wave -label done -radix binary /testbench/done

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 100
configure wave -valuecolwidth 60
configure wave -timelineunits ns

update
WaveRestoreZoom {0 ps} {150 ns}
