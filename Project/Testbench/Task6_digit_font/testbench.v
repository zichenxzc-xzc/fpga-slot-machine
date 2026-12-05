`timescale 1ns / 1ps //Sets the simulation time unit to 1 ns and time precision to 1 ps

// Tests digit_font: goes through every digit 0-9 and every row 0-6.
// Reading "bits" (binary) row by row draws the digit. Example for 1:
//   row0 00100, row1 01100, row2 00100, ... row6 01110
// The last digit tested is 15 (blank), which must give 00000 for all rows.
module testbench;
    reg [3:0] digit;
    reg [2:0] row;
    wire [4:0] bits;
    integer d, r;

    digit_font U1 ( //font under test (combinational, no clock needed)
        .digit(digit),
        .row(row),
        .bits(bits)
    );

    initial begin
        for (d = 0; d <= 9; d = d + 1) begin      //digits 0 to 9
            for (r = 0; r <= 6; r = r + 1) begin  //rows 0 (top) to 6 (bottom)
                digit = d;
                row = r;
                #10;                              //hold each row for 10 ns
            end
        end
        digit = 4'd15;                            //blank digit (used for leading zeros)
        for (r = 0; r <= 6; r = r + 1) begin
            row = r;
            #10;
        end
        $stop;                                    //pause the simulation
    end
endmodule
