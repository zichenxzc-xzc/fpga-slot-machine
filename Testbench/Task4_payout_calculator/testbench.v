`timescale 1ns / 1ps

module testbench;
    reg three_match, two_match;
    reg [2:0] matching_symbol;
    reg [4:0] bet;
    wire [7:0] payout;

    payout_calculator U1 (
        .three_match(three_match),
        .two_match(two_match),
        .matching_symbol(matching_symbol),
        .bet(bet),
        .payout(payout)
    );

    initial begin

        // Test 1: Two matching, bet 10 = 10 credits
        three_match = 0;
        two_match = 1;
        matching_symbol = 3'b000;
        bet = 10;
        #10;
        $display("Two matching: Payout = %d", payout);

        // Test 2: Three Bells, bet 5 = 25 credits
        three_match = 1;
        two_match = 1;
        matching_symbol = 3'b010;
        bet = 5;
        #10;
        $display("Three Bells: Payout = %d", payout);

        // Test 3: Three Sevens, bet 10 = 100 credits
        three_match = 1;
        two_match = 1;
        matching_symbol = 3'b011;
        bet = 10;
        #10;
        $display("Three Sevens: Payout = %d", payout);

        // Test 4: No match = 0 credits
        three_match = 0;
        two_match = 0;
        matching_symbol = 3'b111;
        bet = 20;
        #10;
        $display("No match: Payout = %d", payout);

        $stop;
    end
endmodule
