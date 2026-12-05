// NEW: 5x7 font for the game-over messages
// same idea as digit_font, but takes an ASCII character so text is easy to write ("Y", "O", ...)
module char_font(
    input wire [7:0] ch, //ASCII character, e.g. "A" or "7"; anything not listed is blank
    input wire [2:0] row, //which row of it: 0 is top, 6 is bottom
    output wire [4:0] bits //the 5 pixels in that row (1=draw)
);

    reg [34:0] letter_shape;
    always @(*) begin
        case (ch)
            //           row0     row1     row2     row3     row4     row5     row6
            "A": letter_shape = {5'b01110,5'b10001,5'b10001,5'b11111,5'b10001,5'b10001,5'b10001};
            "B": letter_shape = {5'b11110,5'b10001,5'b10001,5'b11110,5'b10001,5'b10001,5'b11110};
            "E": letter_shape = {5'b11111,5'b10000,5'b10000,5'b11110,5'b10000,5'b10000,5'b11111};
            "G": letter_shape = {5'b01110,5'b10001,5'b10000,5'b10111,5'b10001,5'b10001,5'b01111};
            "I": letter_shape = {5'b01110,5'b00100,5'b00100,5'b00100,5'b00100,5'b00100,5'b01110};
            "K": letter_shape = {5'b10001,5'b10010,5'b10100,5'b11000,5'b10100,5'b10010,5'b10001};
            "L": letter_shape = {5'b10000,5'b10000,5'b10000,5'b10000,5'b10000,5'b10000,5'b11111};
            "M": letter_shape = {5'b10001,5'b11011,5'b10101,5'b10101,5'b10001,5'b10001,5'b10001};
            "N": letter_shape = {5'b10001,5'b11001,5'b10101,5'b10011,5'b10001,5'b10001,5'b10001};
            "O": letter_shape = {5'b01110,5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b01110};
            "P": letter_shape = {5'b11110,5'b10001,5'b10001,5'b11110,5'b10000,5'b10000,5'b10000};
            "R": letter_shape = {5'b11110,5'b10001,5'b10001,5'b11110,5'b10100,5'b10010,5'b10001};
            "S": letter_shape = {5'b01111,5'b10000,5'b10000,5'b01110,5'b00001,5'b00001,5'b11110};
            "T": letter_shape = {5'b11111,5'b00100,5'b00100,5'b00100,5'b00100,5'b00100,5'b00100};
            "U": letter_shape = {5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b10001,5'b01110};
            "W": letter_shape = {5'b10001,5'b10001,5'b10001,5'b10101,5'b10101,5'b10101,5'b01010};
            "Y": letter_shape = {5'b10001,5'b10001,5'b01010,5'b00100,5'b00100,5'b00100,5'b00100};
            "$": letter_shape = {5'b00100,5'b01111,5'b10100,5'b01110,5'b00101,5'b11110,5'b00100};
            "!": letter_shape = {5'b00100,5'b00100,5'b00100,5'b00100,5'b00100,5'b00000,5'b00100};
            default: letter_shape = 35'd0;   // blank (space)
        endcase
    end

    // digits reuse digit_font: "0".."9" are 0x30..0x39, so the low 4 bits are the digit itself
    wire [4:0] digit_bits;
    digit_font DIG(.digit(ch[3:0]), .row(row), .bits(digit_bits));

    wire is_digit = (ch >= "0") && (ch <= "9"); // 1 if ch is a number character
    assign bits = is_digit ? digit_bits : letter_shape[34 - row*5 -: 5]; //same row pick as digit_font
endmodule
