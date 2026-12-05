
`timescale 1ns / 1ps

module testbench;

    reg [2:0] reel1, reel2, reel3;

    wire three_match;
    wire two_match;
    wire [2:0] matching_symbol;

    matching_detector U1 (
        .reel1(reel1),
        .reel2(reel2),
        .reel3(reel3),
        .three_match(three_match),
        .two_match(two_match),
        .matching_symbol(matching_symbol)
    );

    initial begin

        // Test 1: Three matching
        reel1 = 3'b000;
        reel2 = 3'b000;
        reel3 = 3'b000;
        #10;

        // Test 2: First two matching
        reel1 = 3'b001;
        reel2 = 3'b001;
        reel3 = 3'b010;
        #10;

        // Test 3: Last two matching
        reel1 = 3'b000;
        reel2 = 3'b010;
        reel3 = 3'b010;
        #10;

        // Test 4: No matching
        reel1 = 3'b000;
        reel2 = 3'b001;
        reel3 = 3'b010;
        #10;

        $stop;
    end

    always @(*) begin
        $display("Reels: %b %b %b | Three: %b | Two: %b | Symbol: %b",
                 reel1, reel2, reel3,
                 three_match, two_match, matching_symbol);
    end

endmodule
