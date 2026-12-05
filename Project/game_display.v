
module game_display(
    input [7:0] credit,
    input [4:0] bet,
    input [7:0] winnings,
    input [2:0] reel1,
    input [2:0] reel2,
    input [2:0] reel3,
    input win,
    input game_over,

    output [6:0] HEX0,
    output [6:0] HEX1,
    output [6:0] HEX2,
    output [6:0] HEX3,
    output [6:0] HEX4,
    output [6:0] HEX5,
    output reg [9:0] LEDR
);

    // Credit: HEX5 HEX4 HEX3
    hex_decoder H0(credit % 10, HEX3);
    hex_decoder H1((credit / 10) % 10, HEX4);
    hex_decoder H2(credit / 100, HEX5);

    // Bet: HEX2 HEX1
    hex_decoder H3(bet % 10, HEX1);
    hex_decoder H4(bet / 10, HEX2);

    // Winnings: HEX0 (ones digit)
    hex_decoder H5(winnings % 10, HEX0);

    // LED indicators
    always @(*) begin
        LEDR = 10'b0;
        LEDR[2:0] = {
            |reel3,
            |reel2,
            |reel1
        };
        LEDR[3] = win;
        LEDR[4] = game_over;
    end

endmodule
