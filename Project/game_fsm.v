
module game_fsm(
    input clk,
    input reset,
    input start,
    input bet_confirmed,
    input spin_done,
    input quit,
    input no_credits,

    output reg spin_start,
    output reg check_result,
    output reg game_over
);

    parameter IDLE = 3'b000,
              BET = 3'b001,
              DEDUCT = 3'b010,
              SPIN = 3'b011,
              RESULT = 3'b100,
              CHECK = 3'b101,
              GAME_OVER = 3'b110;

    reg [2:0] state, next_state;

    // State register
    always @(posedge clk or posedge reset) begin
        if (reset)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Next state logic
    always @(*) begin

        next_state = state;

        case (state)

            IDLE: begin
                if (quit || no_credits)
                    next_state = GAME_OVER;
                else if (start)
                    next_state = BET;
            end

            BET: begin
                if (quit || no_credits)
                    next_state = GAME_OVER;
                else if (bet_confirmed)
                    next_state = DEDUCT;
            end

            DEDUCT: begin
                next_state = SPIN;
            end

            SPIN: begin
                if (quit)
                    next_state = GAME_OVER;
                else if (spin_done)
                    next_state = RESULT;
            end

            RESULT: begin
                next_state = CHECK;
            end

            CHECK: begin
                if (quit || no_credits)
                    next_state = GAME_OVER;
                else
                    next_state = BET;
            end

            GAME_OVER: begin
                next_state = GAME_OVER;
            end

            default:
                next_state = IDLE;

        endcase
    end

    // Output logic
    always @(*) begin

        spin_start = 1'b0;
        check_result = 1'b0;
        game_over = 1'b0;

        case (state)

            DEDUCT:
                spin_start = 1'b1;

            RESULT:
                check_result = 1'b1;

            GAME_OVER:
                game_over = 1'b1;

        endcase

    end

endmodule
