onerror {resume}
quietly WaveActivateNextPane {} 0

add wave -label three_match -radix binary /testbench/three_match
add wave -label two_match -radix binary /testbench/two_match
add wave -label matching_symbol -radix binary /testbench/matching_symbol
add wave -label bet -radix unsigned /testbench/bet
add wave -label payout -radix unsigned /testbench/payout

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 110
configure wave -valuecolwidth 60
configure wave -timelineunits ns

update
WaveRestoreZoom {0 ps} {60 ns}
