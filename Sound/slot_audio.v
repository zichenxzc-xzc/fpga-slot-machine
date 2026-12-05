// WHAT THIS MODULE DOES
//   Plays sound effects for the slot machine (spin, jackpot, game over,
//   win, lose). Each sound is saved in a memory (ROM) on the FPGA.
//   When the game sends a "start" pulse, we read that sound out of its
//   memory one sample at a time and send it to the speaker.
//
// SIMPLE STORY OF ONE SOUND
//   1. We sit and wait (idle).
//   2. A start pulse comes in. We remember which sound it was and begin.
//   3. We send sample 0, then sample 1, then sample 2, ... to the speaker.
//      Each sample is sent 3 times, because the sounds are recorded at
//      16 kHz but the speaker chip runs at 48 kHz (48 / 16 = 3).
//   4. After the last sample, we go back to waiting.
//
// WHO WROTE WHAT
//   Ours:       the playback control, the sound chooser, the ROM wrapper.

module slot_audio #(
    // Number of samples in each sound.
    // Must be the same as DEPTH at the top of that sound's .mif file.
    // (For simulation you can set these to small numbers like 16
    //  so a whole sound finishes quickly.)
    parameter SPIN_WORDS     = 28480,
    parameter JACKPOT_WORDS  = 55680,
    parameter GAMEOVER_WORDS = 11559,
    parameter WIN_WORDS      = 38080,
    parameter LOSE_WORDS     = 12539,

    // How many times we send each sample (controls the speed).
    //   Sound recorded at 16 kHz -> 3 times
    //   Sound recorded at 24 kHz -> 2 times
    //   Sound recorded at 12 kHz -> 4 times
    // Formula: 48000 / (recording rate)
    parameter [3:0] SPIN_DIV     = 4'd3,
    parameter [3:0] JACKPOT_DIV  = 4'd3,
    parameter [3:0] GAMEOVER_DIV = 4'd3,
    parameter [3:0] WIN_DIV      = 4'd3,
    parameter [3:0] LOSE_DIV     = 4'd3
)(
    input CLOCK_50,              // 50 MHz clock from the board
    input reset,                 // reset button (1 = reset)

    // "Start" signals from the game. Each one is a single-clock pulse.
    // If a sound is already playing, new pulses are ignored.
    input spin_start,            // play the spinning sound
    input jackpot_start,         // play the jackpot sound
    input gameover_start,        // play the game over sound
    input win_start,             // play the win sound
    input lose_start,            // play the lose sound

    // NEW: control from sound_sequencer
    input stop,                  // 1-clock pulse: cut off the sound that is playing
    output busy,                 // 1 = a sound is playing right now

    // Pins that connect to the audio chip on the board.
    // We don't touch these; we just pass them to the professor's modules.
    input AUD_ADCDAT,
    inout AUD_BCLK,
    inout AUD_ADCLRCK,
    inout AUD_DACLRCK,
    inout FPGA_I2C_SDAT,

    output AUD_XCK,
    output AUD_DACDAT,
    output FPGA_I2C_SCLK
);

    // SOUND NUMBERS
    // Each sound gets a number so we can remember which one is playing.
    localparam SOUND_SPIN     = 3'd0;
    localparam SOUND_JACKPOT  = 3'd1;
    localparam SOUND_GAMEOVER = 3'd2;
    localparam SOUND_WIN      = 3'd3;
    localparam SOUND_LOSE     = 3'd4;

    // Address of the LAST sample in each sound.
    // Addresses start at 0, so a sound with 100 samples ends at address 99.
    // We use this to know when the sound is over.
    localparam [15:0] SPIN_LAST     = SPIN_WORDS     - 1;
    localparam [15:0] JACKPOT_LAST  = JACKPOT_WORDS  - 1;
    localparam [15:0] GAMEOVER_LAST = GAMEOVER_WORDS - 1;
    localparam [15:0] WIN_LAST      = WIN_WORDS      - 1;
    localparam [15:0] LOSE_LAST     = LOSE_WORDS     - 1;

    // SIGNALS
    wire audio_out_allowed;        // from the audio chip: "I have room, send me a sample"
    wire audio_in_available;       // not used (we never record)
    wire read_audio_in;            // not used (set to 0 below)
    wire write_audio_out;          // to the audio chip: "take this sample now"

    wire [31:0] left_channel_audio_out;   // sample for the left speaker
    wire [31:0] right_channel_audio_out;  // sample for the right speaker

    reg [15:0] addr_cnt;           // which sample we are on (0, 1, 2, ...)
                                   // all 5 memories use this same address
    reg [2:0]  sound_select;       // which sound is playing (see SOUND NUMBERS)
    reg        playback;           // 1 = playing a sound, 0 = waiting
    reg [3:0]  rep_cnt;            // how many times we've sent the current sample
    reg [3:0]  settle_cnt;         // countdown: waiting for the memory to give us the sample

    wire [7:0]  spin_data;         // output of each memory (one sample each)
    wire [7:0]  jackpot_data;
    wire [7:0]  gameover_data;
    wire [7:0]  win_data;
    wire [7:0]  lose_data;

    reg [7:0]  q_data;             // the sample from the sound we picked
    reg [3:0]  div_sel;            // how many times to send each sample (for the picked sound)
    reg [15:0] last_addr;          // address of the last sample (for the picked sound)

    assign read_audio_in = 1'b0;   // we never use the microphone
    assign busy          = playback;  // NEW: tells sound_sequencer a sound is playing

    // Send a sample to the audio chip only when ALL of these are true:
    //   1. playback == 1          -> we are actually playing a sound
    //   2. audio_out_allowed == 1 -> the audio chip has room for it
    //   3. settle_cnt == 0        -> the memory has finished giving us the sample
    assign write_audio_out = playback & audio_out_allowed & (settle_cnt == 4'd0);

    // THE FIVE SOUND MEMORIES
    // Each one holds one sound (loaded from its .mif file).
    // They all get the same address, so they all look up the same
    // sample number at the same time. We only listen to one of them.
    slot_audio_rom #(.INIT_FILE("./MIF/spinning.mif"), .DEPTH(SPIN_WORDS)) spin_memory (
        .address(addr_cnt), .clock(CLOCK_50), .q(spin_data)
    );

    slot_audio_rom #(.INIT_FILE("./MIF/jackpot.mif"), .DEPTH(JACKPOT_WORDS)) jackpot_memory (
        .address(addr_cnt), .clock(CLOCK_50), .q(jackpot_data)
    );

    slot_audio_rom #(.INIT_FILE("./MIF/gameover.mif"), .DEPTH(GAMEOVER_WORDS)) gameover_memory (
        .address(addr_cnt), .clock(CLOCK_50), .q(gameover_data)
    );

    slot_audio_rom #(.INIT_FILE("./MIF/win.mif"), .DEPTH(WIN_WORDS)) win_memory (
        .address(addr_cnt), .clock(CLOCK_50), .q(win_data)
    );

    slot_audio_rom #(.INIT_FILE("./MIF/lose.mif"), .DEPTH(LOSE_WORDS)) lose_memory (
        .address(addr_cnt), .clock(CLOCK_50), .q(lose_data)
    );

    // SOUND CHOOSER
    // Looks at sound_select and picks the matching:
    //   - sample (q_data)
    //   - repeat count (div_sel)
    //   - last address (last_addr)
    // If sound_select is something unexpected, output silence (0).
    always @(*) begin
        case (sound_select)
            SOUND_SPIN:     begin q_data = spin_data;     div_sel = SPIN_DIV;     last_addr = SPIN_LAST;     end
            SOUND_JACKPOT:  begin q_data = jackpot_data;  div_sel = JACKPOT_DIV;  last_addr = JACKPOT_LAST;  end
            SOUND_GAMEOVER: begin q_data = gameover_data; div_sel = GAMEOVER_DIV; last_addr = GAMEOVER_LAST; end
            SOUND_WIN:      begin q_data = win_data;      div_sel = WIN_DIV;      last_addr = WIN_LAST;      end
            SOUND_LOSE:     begin q_data = lose_data;     div_sel = LOSE_DIV;     last_addr = LOSE_LAST;     end
            default:        begin q_data = 8'd0;          div_sel = 4'd1;         last_addr = 16'd0;         end
        endcase
    end

    // PLAYBACK CONTROL (the main logic)
    // It has two modes:
    //   WAITING (playback = 0): wait for a start pulse
    //   PLAYING (playback = 1): send samples to the speaker
    always @(posedge CLOCK_50) begin

        // RESET: stop everything and go back to the beginning.
        if (reset) begin
            addr_cnt     <= 16'd0;
            sound_select <= SOUND_SPIN;
            playback     <= 1'b0;
            rep_cnt      <= 4'd0;
            settle_cnt   <= 4'd0;
        end

        // WAITING FOR A START PULSE 
        else if (!playback) begin
            // Get ready so playback always starts from the first sample.
            addr_cnt   <= 16'd0;   // start at sample 0
            rep_cnt    <= 4'd0;    // haven't sent anything yet
            settle_cnt <= 4'd4;    // wait 4 clocks so the memory can output sample 0
                                   // (the memory is slow: the data shows up a
                                   //  couple of clocks after the address is set)

            // Check the start signals in priority order.
            // If two arrive at the same time, the higher one wins:
            //   game over > jackpot > win > lose > spin
            if (gameover_start) begin
                sound_select <= SOUND_GAMEOVER;   // remember which sound
                playback     <= 1'b1;             // start playing
            end
            else if (jackpot_start) begin
                sound_select <= SOUND_JACKPOT;
                playback     <= 1'b1;
            end
            else if (win_start) begin
                sound_select <= SOUND_WIN;
                playback     <= 1'b1;
            end
            else if (lose_start) begin
                sound_select <= SOUND_LOSE;
                playback     <= 1'b1;
            end
            else if (spin_start) begin
                sound_select <= SOUND_SPIN;
                playback     <= 1'b1;
            end
        end

        // STOP REQUEST (NEW)
        // The sequencer wants to cut off the current sound. Go back to waiting;
        // the waiting branch above resets the counters on the next clock.
        else if (stop) begin
            playback <= 1'b0;
        end

        // PLAYING A SOUND 
        // For every sample we do this:
        //   1. Wait for the memory to give us the sample (settle_cnt counts down)
        //   2. Wait until the audio chip has room (audio_out_allowed)
        //   3. Send the sample (write_audio_out is 1 at this moment)
        //   4. Send it again until we've sent it DIV times (rep_cnt)
        //   5. Move to the next sample (addr_cnt + 1) and go back to step 1
        else begin
            if (settle_cnt != 4'd0) begin
                settle_cnt <= settle_cnt - 4'd1;   // still waiting for the memory
            end
            else if (audio_out_allowed) begin
                // The sample is being sent to the audio chip on this clock.
                if (rep_cnt == div_sel - 4'd1) begin   // was this the last time for this sample?
                    rep_cnt    <= 4'd0;                // yes: reset the repeat counter
                    settle_cnt <= 4'd4;                // and wait for the next sample from memory
                    if (addr_cnt == last_addr)
                        playback <= 1'b0;              // that was the last sample: sound is done
                    else
                        addr_cnt <= addr_cnt + 16'd1;  // otherwise go to the next sample
                end
                else begin
                    rep_cnt <= rep_cnt + 4'd1;         // no: send the same sample once more
                end
            end
            // If audio_out_allowed is 0, we do nothing and just wait
            // (the audio chip is full, so we can't send yet).
        end
    end

    // OUTPUT TO THE SPEAKER
    // The audio chip wants 32 bits, but our samples are 16 bits.
    // So we put the sample in the top 16 bits and fill the bottom with 0.
    // Left and right get the same sample, so the sound is mono.
    assign left_channel_audio_out  = {q_data, 24'b0};
    assign right_channel_audio_out = {q_data, 24'b0};

    // PROFESSOR'S AUDIO CONTROLLER
    Audio_Controller Audio_Controller (
        .CLOCK_50(CLOCK_50),
        .reset(reset),

        .clear_audio_in_memory(),
        .read_audio_in(read_audio_in),

        .clear_audio_out_memory(),
        .left_channel_audio_out(left_channel_audio_out),
        .right_channel_audio_out(right_channel_audio_out),
        .write_audio_out(write_audio_out),

        .AUD_ADCDAT(AUD_ADCDAT),

        .AUD_BCLK(AUD_BCLK),
        .AUD_ADCLRCK(AUD_ADCLRCK),
        .AUD_DACLRCK(AUD_DACLRCK),

        .audio_in_available(audio_in_available),
        .left_channel_audio_in(),
        .right_channel_audio_in(),

        .audio_out_allowed(audio_out_allowed),

        .AUD_XCK(AUD_XCK),
        .AUD_DACDAT(AUD_DACDAT)
    );

    // PROFESSOR'S AUDIO CODEC CONFIGURATION
    avconf #(.USE_MIC_INPUT(1)) avc (
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK),
        .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
        .CLOCK_50(CLOCK_50),
        .reset(reset)
    );

endmodule


// SOUND MEMORY (ROM) MODULE
//
// One copy of this module = one sound stored in memory.
// We make 5 copies, one for each sound.
//
// Two settings change for each copy:
//   INIT_FILE -> which .mif file holds the sound data
//   DEPTH     -> how many samples are in that file
//
// Important: this memory is not instant. After we give it an address,
// the sample shows up about 2 clock cycles later. That is why the
// main module waits (settle_cnt) before using the data.
module slot_audio_rom #(
    parameter INIT_FILE = "./MIF/spinning.mif",   // name of the .mif file to load
    parameter DEPTH     = 32000          // must equal DEPTH in the MIF file
)(
    input  [15:0] address,               // which sample to read (from slot_audio)
    input         clock,
    output [7:0]  q                      // the sample at that address (8-bit, saves memory)
);

    // Works out how many address bits we need to cover DEPTH samples.
    // Example: 32000 samples needs 15 bits (because 2^15 = 32768).
    function integer clog2;
        input [31:0] value;
        reg   [31:0] v;
        begin
            v = value - 1;
            for (clog2 = 0; v > 0; clog2 = clog2 + 1)
                v = v >> 1;
        end
    endfunction

    localparam ADDR_BITS = clog2(DEPTH);                      // e.g. 32000 -> 15 bits

    // The address coming in is 16 bits, but a smaller memory only needs
    // some of them, so we keep just the lower ADDR_BITS bits.
    wire [ADDR_BITS-1:0] rom_address = address[ADDR_BITS-1:0]; // keep only needed bits
    wire [7:0]           ram_output;

    assign q = ram_output;

    // The actual memory block. We only read from it (ROM), so the write
    // pins are tied to 0, and the unused pins are tied to fixed values.
    altsyncram ram_component (
        .address_a(rom_address),
        .clock0(clock),
        .data_a(8'b0),                  // unused: this is a ROM
        .wren_a(1'b0),                   // never write
        .q_a(ram_output),

        .aclr0(1'b0),
        .aclr1(1'b0),
        .address_b(1'b1),
        .addressstall_a(1'b0),
        .addressstall_b(1'b0),
        .byteena_a(1'b1),
        .byteena_b(1'b1),
        .clock1(1'b1),
        .clocken0(1'b1),
        .clocken1(1'b1),
        .clocken2(1'b1),
        .clocken3(1'b1),
        .data_b(1'b1),
        .eccstatus(),
        .q_b(),
        .rden_a(1'b1),
        .rden_b(1'b1),
        .wren_b(1'b0)
    );

    // Memory settings: read-only, 16-bit samples, DEPTH samples,
    // filled with the data from the .mif file.
    defparam
        ram_component.address_aclr_a         = "NONE",
        ram_component.clock_enable_input_a   = "BYPASS",
        ram_component.clock_enable_output_a  = "BYPASS",
        ram_component.init_file              = INIT_FILE,   // the .mif to load
        ram_component.intended_device_family = "Cyclone V",
        ram_component.lpm_hint               = "ENABLE_RUNTIME_MOD=NO",
        ram_component.lpm_type               = "altsyncram",
        ram_component.numwords_a             = DEPTH,       // exact size, NOT 65536
        ram_component.operation_mode         = "ROM",
        ram_component.outdata_aclr_a         = "NONE",
        ram_component.outdata_reg_a          = "CLOCK0",    // output register: 2-clock latency
        ram_component.ram_block_type         = "M10K",
        ram_component.widthad_a              = ADDR_BITS,   // address bits for DEPTH
        ram_component.width_a                = 8,           // 8-bit samples
        ram_component.width_byteena_a        = 1;

endmodule
