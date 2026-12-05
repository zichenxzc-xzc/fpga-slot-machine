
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
