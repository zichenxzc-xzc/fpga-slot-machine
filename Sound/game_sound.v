// GAME SOUND (top of the audio side)
// Joins the three audio modules:
//   sound_event_detect -> sound_sequencer -> slot_audio
// Put ONE of these in your top-level module and connect the game signals.
module game_sound #(
    parameter LOOP_SPIN = 1
)(
    input CLOCK_50,
    input reset,                    // active high

    // game signals
    input spin_start,               // game_fsm.spin_start
    input check_result,             // game_fsm.check_result
    input game_over,                // game_fsm.game_over
    input [7:0] payout,             // payout calculator
    input three_match,              // matching detector
    input [2:0] matching_symbol,    // matching detector

    output busy,                    // 1 = a sound is playing (use for an LED)

    // audio chip pins (straight to the DE1-SoC pins)
    input AUD_ADCDAT,
    inout AUD_BCLK,
    inout AUD_ADCLRCK,
    inout AUD_DACLRCK,
    inout FPGA_I2C_SDAT,
    output AUD_XCK,
    output AUD_DACDAT,
    output FPGA_I2C_SCLK
);

    wire ev_spin, ev_win, ev_jackpot, ev_lose, ev_gameover;
    wire a_spin, a_jackpot, a_gameover, a_win, a_lose, a_stop;

    sound_event_detect detect (
        .clk(CLOCK_50), .reset(reset),
        .spin_start(spin_start), .check_result(check_result), .game_over(game_over),
        .payout(payout), .three_match(three_match), .matching_symbol(matching_symbol),
        .ev_spin(ev_spin), .ev_win(ev_win), .ev_jackpot(ev_jackpot),
        .ev_lose(ev_lose), .ev_gameover(ev_gameover)
    );

    sound_sequencer #(.LOOP_SPIN(LOOP_SPIN)) sequencer (
        .clk(CLOCK_50), .reset(reset),
        .ev_spin(ev_spin), .ev_win(ev_win), .ev_jackpot(ev_jackpot),
        .ev_lose(ev_lose), .ev_gameover(ev_gameover),
        .busy(busy),
        .spin_start(a_spin), .jackpot_start(a_jackpot), .gameover_start(a_gameover),
        .win_start(a_win), .lose_start(a_lose), .stop(a_stop)
    );

    slot_audio audio (
        .CLOCK_50(CLOCK_50), .reset(reset),
        .spin_start(a_spin), .jackpot_start(a_jackpot), .gameover_start(a_gameover),
        .win_start(a_win), .lose_start(a_lose),
        .stop(a_stop), .busy(busy),
        .AUD_ADCDAT(AUD_ADCDAT), .AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK),
        .AUD_DACLRCK(AUD_DACLRCK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
        .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT), .FPGA_I2C_SCLK(FPGA_I2C_SCLK)
    );

endmodule
