// SOUND SEQUENCER
// Decides WHEN each sound is allowed to play, so sounds never get lost.
//
// Rules:
//   * spin event      -> start the spin sound (loops until the result arrives,
//                        if LOOP_SPIN = 1, so it always covers the animation)
//   * win/jackpot/lose-> CUT the spin sound right away and play the result sound
//   * game over event -> if a win/lose/jackpot sound is still playing, WAIT for
//                        it to finish, then play game over.
//                        Otherwise (e.g. quit during a spin) play it right away.
//
// To start a sound it does:  S_IDLE -> S_STOP (stop pulse) -> S_START (start pulse)
module sound_sequencer #(
    parameter LOOP_SPIN = 1             // 1 = repeat the spin sound until the result
)(
    input clk,
    input reset,                        // active high

    // events from sound_event_detect (one-clock pulses)
    input ev_spin,
    input ev_win,
    input ev_jackpot,
    input ev_lose,
    input ev_gameover,

    input busy,                         // from slot_audio: a sound is playing

    // to slot_audio
    output spin_start,
    output jackpot_start,
    output gameover_start,
    output win_start,
    output lose_start,
    output stop
);

    // FSM states
    localparam [1:0] S_IDLE  = 2'd0,
                     S_STOP  = 2'd1,    // pulse stop (cuts any sound playing)
                     S_START = 2'd2;    // pulse the start for the chosen sound

    // What kind of sound was launched last
    localparam [1:0] K_NONE = 2'd0, K_SPIN = 2'd1, K_RESULT = 2'd2, K_GAMEOVER = 2'd3;

    // Which sound to start
    localparam [2:0] P_SPIN = 3'd0, P_JACKPOT = 3'd1, P_GAMEOVER = 3'd2,
                     P_WIN  = 3'd3, P_LOSE    = 3'd4;

    reg [1:0] state;
    reg [1:0] cur_kind;                 // kind of the last launched sound
    reg [2:0] sel;                      // sound to start
    reg       spinning;                 // 1 = a spin is in progress (used for looping)

    // Requests: events are remembered here until the FSM is ready for them
    reg req_spin, req_win, req_jackpot, req_lose, req_go;

    wire result_req = req_jackpot | req_win | req_lose;

    always @(posedge clk) begin
        if (reset) begin
            state       <= S_IDLE;
            cur_kind    <= K_NONE;
            sel         <= P_SPIN;
            spinning    <= 1'b0;
            req_spin    <= 1'b0;
            req_win     <= 1'b0;
            req_jackpot <= 1'b0;
            req_lose    <= 1'b0;
            req_go      <= 1'b0;
        end
        else begin
            case (state)
                S_IDLE: begin
                    // 1) a result sound has top priority; it also throws away
                    //    any spin request that has not been played yet
                    if (result_req) begin
                        if (req_jackpot)  sel <= P_JACKPOT;
                        else if (req_win) sel <= P_WIN;
                        else              sel <= P_LOSE;
                        req_jackpot <= 1'b0;
                        req_win     <= 1'b0;
                        req_lose    <= 1'b0;
                        req_spin    <= 1'b0;
                        spinning    <= 1'b0;
                        cur_kind    <= K_RESULT;
                        state       <= S_STOP;
                    end
                    // 2) game over: wait if a result sound is still playing
                    else if (req_go && !(busy && cur_kind == K_RESULT)) begin
                        sel      <= P_GAMEOVER;
                        req_go   <= 1'b0;
                        req_spin <= 1'b0;
                        spinning <= 1'b0;
                        cur_kind <= K_GAMEOVER;
                        state    <= S_STOP;
                    end
                    // 3) a new spin
                    else if (req_spin) begin
                        sel      <= P_SPIN;
                        req_spin <= 1'b0;
                        spinning <= 1'b1;
                        cur_kind <= K_SPIN;
                        state    <= S_STOP;
                    end
                    // 4) spin sound ended but the spin is not over: play it again
                    else if (LOOP_SPIN && spinning && !busy) begin
                        sel   <= P_SPIN;
                        state <= S_START;
                    end
                end

                S_STOP:  state <= S_START;     // stop pulse is high during this state
                S_START: state <= S_IDLE;      // start pulse is high during this state

                default: state <= S_IDLE;
            endcase

            // Remember new events. These come last, so if an event arrives on the
            // same clock a request is being cleared above, the event is NOT lost.
            if (ev_spin)     req_spin    <= 1'b1;
            if (ev_win)      req_win     <= 1'b1;
            if (ev_jackpot)  req_jackpot <= 1'b1;
            if (ev_lose)     req_lose    <= 1'b1;
            if (ev_gameover) req_go      <= 1'b1;
        end
    end

    // Output pulses (high for exactly one clock, depending on the state)
    assign stop           = (state == S_STOP);
    assign spin_start     = (state == S_START) && (sel == P_SPIN);
    assign jackpot_start  = (state == S_START) && (sel == P_JACKPOT);
    assign gameover_start = (state == S_START) && (sel == P_GAMEOVER);
    assign win_start      = (state == S_START) && (sel == P_WIN);
    assign lose_start     = (state == S_START) && (sel == P_LOSE);

endmodule
