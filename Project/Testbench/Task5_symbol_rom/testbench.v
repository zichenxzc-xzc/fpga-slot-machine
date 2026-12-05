`timescale 1ns / 1ps //Sets the simulation time unit to 1 ns and time precision to 1 ps

// Tests symbol_rom with the cherry picture.
// Expected (from cherry_80x80.mif), each value appears ONE clock after its address:
//   address    0 -> 00000000  (corner, transparent: alpha = 00)
//   address 4045 -> FFFF4A4C  (row 50, col 45: red cherry, alpha = FF = opaque)
//   address 4046 -> FFBA3C40  (opaque)
//   address 4047 -> FF702F2F  (opaque)
//   address 3241 -> 00000000  (transparent)
module testbench;
    reg clk;
    reg [12:0] address;
    wire [31:0] pixel;

    symbol_rom #(.MIF_FILE("./MIF/cherry_80x80.mif")) U1 ( //cherry ROM under test
        .clock(clk),
        .address(address),
        .pixel(pixel)
    );

    initial begin
        clk = 0;               //initial setup
        address = 13'd0;       //top-left corner pixel

        #20 address = 13'd4045; //change address just after a rising edge
        #10 address = 13'd4046; //one new address every clock (10 ns)
        #10 address = 13'd4047;
        #10 address = 13'd3241;
        #30 $stop;              //pause the simulation
    end
    always #5 clk = ~clk; //change clock value every 5ns (10 ns period)
endmodule
