// SOUND EVENT DETECT
// Watches the game signals and makes a ONE-CLOCK pulse for each sound event.
//   spin_start   (from game_fsm, DEDUCT state)  -> ev_spin
//   check_result (from game_fsm, RESULT state)  -> ev_jackpot / ev_win / ev_lose
//   game_over    (from game_fsm, GAME_OVER)     -> ev_gameover
// Every input is edge-detected, so even if a signal stays high for many
// clocks we still only make one pulse.
module sound_event_detect(
    input clk,
    input reset,                    // active high

    input spin_start,               // game_fsm: a spin is starting
    input check_result,             // game_fsm: reels are done, result is valid now
    input game_over,                // game_fsm: game has ended (level)

    input [7:0] payout,             // payout_calculator output
    input three_match,              // matching_detector output
    input [2:0] matching_symbol,    // matching_detector output (011 = seven)

    output reg ev_spin,
    output reg ev_win,
    output reg ev_jackpot,
    output reg ev_lose,
    output reg ev_gameover
);

    localparam [2:0] SYMBOL_SEVEN = 3'b011;     // same encoding as symbol_generator

    reg spin_prev, check_prev, over_prev;       // last clock's inputs (for edge detect)

    wire spin_edge   = spin_start   & ~spin_prev;
    wire check_edge  = check_result & ~check_prev;
    wire over_edge   = game_over    & ~over_prev;

    // Three sevens = jackpot
    wire is_jackpot = three_match & (matching_symbol == SYMBOL_SEVEN);

    always @(posedge clk) begin
        if (reset) begin
            spin_prev   <= 1'b0;
            check_prev  <= 1'b0;
            over_prev   <= 1'b0;
            ev_spin     <= 1'b0;
            ev_win      <= 1'b0;
            ev_jackpot  <= 1'b0;
            ev_lose     <= 1'b0;
            ev_gameover <= 1'b0;
        end
        else begin
            spin_prev  <= spin_start;
            check_prev <= check_result;
            over_prev  <= game_over;

            ev_spin     <= spin_edge;
            ev_jackpot  <= check_edge &  is_jackpot;
            ev_win      <= check_edge & ~is_jackpot & (payout != 8'd0);
            ev_lose     <= check_edge & (payout == 8'd0);
            ev_gameover <= over_edge;
        end
    end

endmodule
