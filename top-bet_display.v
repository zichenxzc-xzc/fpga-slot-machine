// Top-level module: connect switches, push buttons,
// bet_credit module, and HEX displays
module top_bet_display(
    input CLOCK_50, //50 MHz clock
    input [9:0] SW,
    input [3:0] KEY,
    output reg [6:0] HEX0,
    output reg [6:0] HEX1,
    output [6:0] HEX2,
    output [6:0] HEX3,
    output [6:0] HEX4,
    output [6:0] HEX5
);

    //wires connecting the bet_credit module to HEX display
    wire [7:0] bet_amount;
    wire bet_confirmed;

    reg [1:0] bet_selection;
    reg invalid_switch;

    //Only SW0 and SW1 control bet selection
    //if any of SW2 to SW9 is ON, an error is displayed
    always @(*) begin
        bet_selection = SW[1:0];
        if (SW[9:2] != 8'b00000000)
            invalid_switch = 1'b1;
        else
            invalid_switch = 1'b0;
    end

    // Connect bet_credit selection module
    bet_credit U1(
        .clk(CLOCK_50),
        .reset(~KEY[3]),
        .bet_select(SW[1:0]),
        .confirm_bet(~KEY[0]),
        .credits(8'd255),
        .bet_amount(bet_amount),
        .bet_confirmed(bet_confirmed)
    );

    // Display the confirmed bet amount on HEX0 and HEX1
    always @(*) begin
        //DE1-SoC board's HEX displays are active-low
        HEX0 = 7'b1111111; //initially turn off HEX0 and HEX1
        HEX1 = 7'b1111111;

        if (invalid_switch) begin
            HEX0 = 7'b00000110; //display E if any unused switch is ON
        end
        else begin
            case (bet_amount)
                //8'd: 8-bit decimal number #
                8'd1: HEX0 = 7'b1111001; //display 1
                8'd5: HEX0 = 7'b0010010; //display 5

                8'd10: begin
                    HEX0 = 7'b1000000; //display 0
                    HEX1 = 7'b1111001; //display 1
                end
                8'd20: begin
                    HEX0 = 7'b1000000; //display 0
                    HEX1 = 7'b0100100; //display 2
                end
            endcase
        end
    end
    //turn off the remaining HEX displays
    assign HEX2 = 7'b1111111;
    assign HEX3 = 7'b1111111;
    assign HEX4 = 7'b1111111;
    assign HEX5 = 7'b1111111;

endmodule

//bet selection module: select and confirm the player's bet
module bet_credit(
    input clk,
    input reset,
    input [1:0] bet_select,
    input confirm_bet,
    input [7:0] credits,

    output reg [7:0] bet_amount,
    output reg bet_confirmed
);

    reg [7:0] selected_bet;

    always @(*) begin
        case (bet_select)
            2'b00: selected_bet = 8'd1;
            2'b01: selected_bet = 8'd5;
            2'b10: selected_bet = 8'd10;
            2'b11: selected_bet = 8'd20;
            default: selected_bet = 8'd1;
        endcase
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            bet_amount <= 8'd1;
            bet_confirmed <= 1'b0;
        end
        else begin
            bet_confirmed <= 1'b0;

            if (confirm_bet && selected_bet <= credits) begin
                bet_amount <= selected_bet;
                bet_confirmed <= 1'b1;
            end
        end
    end

endmodule
