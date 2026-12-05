// Determine how many credits the player receives after each spin based on matching_detector.v
// in later module: user_credit_new = credit_previous - bet + payout
module payout_calculator(
    input three_match,
    input two_match,
    input [2:0] matching_symbol,
    input [4:0] bet, //player chooses the bet
    output reg [7:0] payout //8 bits bcs max is 20 bet * 10 reward = 200 credits
);

always @(*) begin
    if (three_match) begin
        if (matching_symbol == 3'b011) //three sevens
            payout = bet * 10;
        else //three other matching symbols
            payout = bet * 5;
    end
    else if (two_match)
        payout = bet * 1;
    else
        payout = 0; //no matching symbols
end
endmodule
