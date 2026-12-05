onerror {resume}
quietly WaveActivateNextPane {} 0


add wave -label reel1 -radix binary /testbench/reel1
add wave -label reel2 -radix binary /testbench/reel2
add wave -label reel3 -radix binary /testbench/reel3

add wave -divider Results
add wave -label three_match -radix binary /testbench/three_match
add wave -label two_match -radix binary /testbench/two_match
add wave -label matching_symbol -radix binary /testbench/matching_symbol

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 110
configure wave -valuecolwidth 60
configure wave -timelineunits ns

update
WaveRestoreZoom {0 ps} {50 ns}
