onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -label clk -radix binary /testbench/clk
add wave -label address -radix unsigned /testbench/address
add wave -label pixel_AARRGGBB -radix hexadecimal /testbench/pixel

TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 120
configure wave -valuecolwidth 80
configure wave -timelineunits ns

update
WaveRestoreZoom {0 ps} {100 ns}
