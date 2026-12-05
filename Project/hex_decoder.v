// Convert a 4-bit binary number into a 7-segment HEX display
// - Receives a 4-bit number (0–9).
// - Uses a case statement to select the correct seven-segment pattern.
// - Displays the number on the HEX display.
// - Displays a blank screen for invalid inputs.
module hex_decoder(
    input [3:0] value,
    output reg [6:0] HEX
);

    always @(*) begin
        case (value)
            4'd0: HEX = 7'b1000000;
            4'd1: HEX = 7'b1111001;
            4'd2: HEX = 7'b0100100;
            4'd3: HEX = 7'b0110000;
            4'd4: HEX = 7'b0011001;
            4'd5: HEX = 7'b0010010;
            4'd6: HEX = 7'b0000010;
            4'd7: HEX = 7'b1111000;
            4'd8: HEX = 7'b0000000;
            4'd9: HEX = 7'b0010000;
            default: HEX = 7'b1111111;
        endcase
    end
endmodule
