
module balance_update(
    input clk,
    input reset,
    input spin_start,
    input result_valid,
    input [7:0] bet_amount,
    input [7:0] payout,

    output reg [7:0] credits
);

    always @(posedge clk or posedge reset) begin

        if (reset)
            credits <= 8'd100;

        else if (spin_start) begin
            if (bet_amount <= credits)
                credits <= credits - bet_amount;
        end

        else if (result_valid) begin
            if ({1'b0, credits} + {1'b0, payout} > 9'd255)
                credits <= 8'd255;
            else
                credits <= credits + payout;
        end

    end

endmodule
