module digit_font(
    input wire [3:0] digit, //which digit to draw: 0-9, anythign else is blank
    input wire [2:0] row, //which row of it: 0 is top, 6 is bottom
    output wire [4:0] bits //the 5 pixels in that row (1=draw)
);

    reg [34:0] digit_shape;
    always @(*) begin
        case (digit)
            //            row0   row1   row2   row3   row4   row5   row6
            4'd0: digit_shape = {5'b01110,5'b10001,5'b10011,5'b10101,5'b11001,5'b10001,5'b01110};
            4'd1: digit_shape = {5'b00100,5'b01100,5'b00100,5'b00100,5'b00100,5'b00100,5'b01110};
            4'd2: digit_shape = {5'b01110,5'b10001,5'b00001,5'b00010,5'b00100,5'b01000,5'b11111};
            4'd3: digit_shape = {5'b11111,5'b00010,5'b00100,5'b00010,5'b00001,5'b10001,5'b01110};
            4'd4: digit_shape = {5'b00010,5'b00110,5'b01010,5'b10010,5'b11111,5'b00010,5'b00010};
            4'd5: digit_shape = {5'b11111,5'b10000,5'b11110,5'b00001,5'b00001,5'b10001,5'b01110};
            4'd6: digit_shape = {5'b00110,5'b01000,5'b10000,5'b11110,5'b10001,5'b10001,5'b01110};
            4'd7: digit_shape = {5'b11111,5'b00001,5'b00010,5'b00100,5'b01000,5'b01000,5'b01000};
            4'd8: digit_shape = {5'b01110,5'b10001,5'b10001,5'b01110,5'b10001,5'b10001,5'b01110};
            4'd9: digit_shape = {5'b01110,5'b10001,5'b10001,5'b01111,5'b00001,5'b00010,5'b01100};
            default: digit_shape = 35'd0;   // blank
        endcase
    end

    // Row 0 is bits [34:30], row 1 is [29:25], ... row 6 is [4:0]
    assign bits = digit_shape[34 - row*5 -: 5]; //-: 5 means start at this bit and take 5 bits going down
                    //start bit is 34-row*5
endmodule

