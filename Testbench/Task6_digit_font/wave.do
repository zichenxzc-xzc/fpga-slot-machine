onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -label digit -radix unsigned /testbench/digit
add wave -label row -radix unsigned /testbench/row
add wave -label bits -radix binary /testbench/bits

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 100
configure wave -valuecolwidth 60
configure wave -timelineunits ns

update
WaveRestoreZoom {0 ps} {800 ns}
