// Determine whether the player wins once have three symbols
module matching_detector(
    input [2:0] reel1, //first reel symbol
    input [2:0] reel2,
    input [2:0] reel3,
    output three_match,
    output two_match,
    output reg [2:0] matching_symbol //symbol that matched
);
assign three_match = (reel1==reel2) && (reel2==reel3);
assign two_match = (reel1==reel2) || (reel2==reel3) || (reel1==reel3);

//select the matching symbol
always @(*) begin
    if (reel1==reel2)
        matching_symbol = reel1;
    else if (reel2==reel3)
        matching_symbol = reel2;
    else if (reel1==reel3)
        matching_symbol = reel1;
    else 
        matching_symbol = 3'b111; //no match
end
endmodule
