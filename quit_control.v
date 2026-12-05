
module quit_control(
    input quit_button,
    input [7:0] credits,

    output reg game_over
);

    always @(*) begin

        if (quit_button || credits == 8'd0)
            game_over = 1'b1;
        else
            game_over = 1'b0;

    end
endmodule
