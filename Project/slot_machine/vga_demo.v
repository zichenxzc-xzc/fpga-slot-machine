// Slot machine top level
// KEY0 reset, KEY1 spin, KEY2 quit, SW[1:0] bet (1/5/10/20)
module vga_demo(
    input wire CLOCK_50,                          // 50 MHz board clock
    input wire [9:0] SW,
    input wire [3:0] KEY,                         // keys are active low (pressed = 0)
        //KEY2 freeze everything, game_fsm goes to GAME_OVER, press KEY0 to restart
    output wire [9:0] LEDR,
        //LEDR0 lights ON when reel1 isn't cherry
        //LEDR1 ON when reel2 isn't cherry
        //LEDR2 ON when reel3 isn't cherry
        //LEDR3 ON when the last spin won smth
        //LEDR4 ON when game over
        //LEDR9 ON while a sound is playing
    output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
        //HEX5, 4, 3: credits (hundreds, tens, ones)
        //HEX2, 1: bet (tens, ones)
        //HEX0: last win, ones digit only
    output wire [7:0] VGA_R, VGA_G, VGA_B,
    output wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_CLK,
    // audio codec (WM8731) pins
    input wire AUD_ADCDAT,
    inout wire AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK,
    inout wire FPGA_I2C_SDAT,
    output wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK
);

    // localparam: fixed values used everywhere below. positions measured from background.bmp
    localparam REEL_Y = 9'd193, TEXT_Y = 9'd401;  //reel start at y = 193, numbers at y = 401
    localparam WHITE = 9'h1FF, GOLD = 9'b111110000, BLACK = 9'h000; // 9-bit RRRGGGBBB
    localparam RED = 9'b111000000;  // broke / lost text
    localparam IDLE = 3'd0, LOAD = 3'd1, DRAW = 3'd2, TEXT = 3'd3, WAIT = 3'd4; // drawing FSM states
    localparam REVEAL_DELAY = 26'd50_000_000;  // 1 s at 50 MHz, gap between reels appearing

    //1. INPUTS: clean up the buttons and switches before anything uses them
    reg [3:0] por_count = 0; // power-on reset so credits start at 100
    always @(posedge CLOCK_50)
        if (por_count != 15) por_count <= por_count + 1'b1; // count to 15 then stop
    wire reset = ~KEY[0] | (por_count != 15);   // reset if KEY0 pressed or still powering up

    reg [1:0] k1, k2, s0, s1;  // 2-FF synchronizers
    reg k1_prev;   // KEY1 from last clock, for edge detect
    always @(posedge CLOCK_50) begin
        k1 <= {k1[0], KEY[1]};  k2 <= {k2[0], KEY[2]}; // shift input through 2 FFs
        s0 <= {s0[0], SW[0]};   s1 <= {s1[0], SW[1]};
        k1_prev <= k1[1];
    end
    wire spin_press = k1_prev & ~k1[1];  // is 1 for exactly 1 clk pulse when KEY1 is pressed (spin button)
    wire quit = ~k2[1];    // 1 while KEY2 held
    wire [1:0] bet_select = {s1[1], s0[1]};   // synced SW[1:0]

    //2. GAME LOGIC
    wire [7:0] credits, bet_amount, payout, random_out;
    wire [2:0] reel1, reel2, reel3, matching_symbol;
    wire bet_confirmed, spin_start, check_result, game_over, done;
    wire three_match, two_match, ready;
    wire [9:0] ledr_game;  // LEDs from game_display (LEDR9 is replaced by the sound-busy LED)
    wire spin_accept = spin_press & ready; // ignore presses while busy

    // lock in bet from switches if enough credits
    bet_credit BET(.clk(CLOCK_50), .reset(reset), .bet_select(bet_select), .confirm_bet(spin_accept),
                   .credits(credits), .bet_amount(bet_amount), .bet_confirmed(bet_confirmed));

    // game flow: bet -> deduct -> spin -> result -> check (or game over)
    game_fsm FSM(.clk(CLOCK_50), .reset(reset), .start(spin_accept), .bet_confirmed(bet_confirmed),
                 .spin_done(done), .quit(quit), .no_credits(credits == 0),
                 .spin_start(spin_start), .check_result(check_result), .game_over(game_over));

    // random numbers, shifts every clock so the result depends on exactly when KEY1 is pressed
    lfsr L1(.clk(CLOCK_50), .reset(reset), .enable(1'b1), .random_out(random_out));

    // turn random numbers into 3 symbols, pulse done when finished (lfsr_enable unused, LFSR always runs)
    symbol_generator S1(.clk(CLOCK_50), .reset(reset), .spin(spin_start), .random_out(random_out),
                        .reel1(reel1), .reel2(reel2), .reel3(reel3), .done(done), .lfsr_enable());

    // check for 2 or 3 matching reels
    matching_detector MATCH(.reel1(reel1), .reel2(reel2), .reel3(reel3), .three_match(three_match),
                            .two_match(two_match), .matching_symbol(matching_symbol));

    // how much the player wins
    payout_calculator PAY(.three_match(three_match), .two_match(two_match),
                          .matching_symbol(matching_symbol), .bet(bet_amount[4:0]), .payout(payout));

    // credits: minus bet at spin start, plus payout at result
    balance_update BAL(.clk(CLOCK_50), .reset(reset), .spin_start(spin_start), .result_valid(check_result),
                       .bet_amount(bet_amount), .payout(payout), .credits(credits));

    // a register that saves the payout when the result comes in, for the WIN box
    // it is cleared when a new spin starts, so the WIN box is blank while the reels are spinning
    reg [7:0] last_win;
    always @(posedge CLOCK_50)
        if (reset) last_win <= 0;
        else if (check_result) last_win <= payout; // save it when the result comes in

    // HEX displays + status LEDs
    game_display DISP(.credit(credits), .bet(bet_amount[4:0]), .winnings(last_win),
                      .reel1(reel1), .reel2(reel2), .reel3(reel3), .win(last_win != 0), .game_over(game_over),
                      .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3), .HEX4(HEX4), .HEX5(HEX5),
                      .LEDR(ledr_game));

    // 2b. SOUND
    // The result sound (win / lose / jackpot) is held back until the last reel is on screen,
    // because check_result fires right after the spin, long before the reels are drawn (~2 s).
    // The spin sound keeps looping until then, so it covers the whole reveal.
    reg spin_busy_prev, result_pending;
    wire draw_finished = spin_busy_prev & ~spin_busy;   // reels + numbers fully drawn
    always @(posedge CLOCK_50) begin
        spin_busy_prev <= spin_busy;
        if (reset) result_pending <= 0;
        else if (check_result) result_pending <= 1;      // a spin result is waiting to be heard
        else if (draw_finished) result_pending <= 0;
    end
    wire result_sound = draw_finished & result_pending;  // 1 clk pulse; not fired by the power-on redraw
    wire sound_busy;

    game_sound SOUND(.CLOCK_50(CLOCK_50), .reset(reset),
                     .spin_start(spin_start), .check_result(result_sound), .game_over(game_over),
                     .payout(payout), .three_match(three_match), .matching_symbol(matching_symbol),
                     .busy(sound_busy),
                     .AUD_ADCDAT(AUD_ADCDAT), .AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK),
                     .AUD_DACLRCK(AUD_DACLRCK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
                     .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT), .FPGA_I2C_SCLK(FPGA_I2C_SCLK));

    assign LEDR = {sound_busy, ledr_game[8:0]};

    // 3. symbol ROMs (all share one address)
    reg [12:0] addr;  // pixel number 0..6399 in the 80x80 picture
    wire [31:0] cherry, lemon, bell, seven; // 32-bit AARRGGBB pixel from each ROM
    symbol_rom #(.MIF_FILE("./MIF/cherry_80x80.mif")) R0(.clock(CLOCK_50), .address(addr), .pixel(cherry));
    symbol_rom #(.MIF_FILE("./MIF/lemon_80x80.mif"))  R1(.clock(CLOCK_50), .address(addr), .pixel(lemon));
    symbol_rom #(.MIF_FILE("./MIF/bell_80x80.mif"))   R2(.clock(CLOCK_50), .address(addr), .pixel(bell));
    symbol_rom #(.MIF_FILE("./MIF/seven_80x80.mif"))  R3(.clock(CLOCK_50), .address(addr), .pixel(seven));

    // 4. drawing FSM: the main controller for the screen, it draws one pixel per clock
    // full redraw = 3 reels then numbers; SW change = numbers only
    reg [2:0] state;
    reg [1:0] reel, field, dig, shown_sel; //reel says where we are in a symbol; the other 3 say where we are in the numbers
    reg [6:0] col, row;  // pixel position inside the 80x80 picture
    reg [4:0] dx, ty;   // position inside a 24x28 digit cell
    reg spin_busy, reels_pending, full_draw; // spin running / reels waiting / full redraw
    reg blank;  // 1 = clearing pass, paint all 3 reels white first
    reg [25:0] wait_count;  // 1 sec timer, counts clocks while waiting between reels
    wire [9:0] sx, sy;  // pixel the monitor is showing right now (comes from the VGA adapter, used by section 7)

    reg [1:0] ndig;
    always @(*) begin  // bet has 2 digits, others 3
        if (field == 1) ndig = 2;
        else ndig = 3;
    end

    // game-over screen: which one, and how much money
    wire broke = (credits == 0);  // no money left -> whole screen black
    wire won = (credits >= 100);  // quit with at least the starting 100
    reg [7:0] end_amount;  // $ won or lost
    always @(*) begin
        if (won) end_amount = credits - 8'd100;
        else end_amount = 8'd100 - credits;
    end

    // ok to spin: not drawing, not spinning, not game over
    assign ready = (state == IDLE) & ~spin_busy & ~reels_pending & ~game_over;

    always @(posedge CLOCK_50) begin
        if (reset) begin  // after reset: redraw everything
            state <= LOAD; spin_busy <= 1; full_draw <= 1; reels_pending <= 0;
            reel <= 0; col <= 0; row <= 0; addr <= 0;
            field <= 0; dig <= 0; dx <= 0; ty <= 0;
            shown_sel <= bet_select;
            blank <= 0; wait_count <= 0;
        end else begin
            if (spin_start) spin_busy <= 1; // spin started
            if (done) reels_pending <= 1;  // reels chosen, need drawing

            case (state)
            IDLE:
                if (game_over) state <= IDLE;  // game over: draw nothing more, the adapter shows the end screen on top
                else if (reels_pending) begin  // new reels ready
                    reels_pending <= 0; full_draw <= 1; blank <= 1;  // white pass first
                    reel <= 0; col <= 0; row <= 0; addr <= 0;
                    state <= LOAD;
                end else if (!spin_busy && bet_select != shown_sel) begin // bet switches changed
                    full_draw <= 0; shown_sel <= bet_select; //redraw the numbers
                    field <= 0; dig <= 0; dx <= 0; ty <= 0;
                    state <= TEXT;
                end

            LOAD: state <= DRAW; // wait 1 clk for the ROM to give back the pixel

            DRAW: begin  // pixel is written and we move to the next one
                state <= LOAD;
                addr <= addr + 1'b1;  // next pixel
                col <= col + 1'b1;
                if (col == 79) begin  // end of a row
                    col <= 0;
                    row <= row + 1'b1;
                    if (row == 79) begin  // finished one reel after 80 rows
                        row <= 0; addr <= 0;
                        reel <= reel + 1'b1;
                        if (reel == 2 && blank) begin  // all 3 white -> now draw the real symbols
                            blank <= 0; reel <= 0;
                        end
                        else if (reel == 2) begin  // all 3 done -> numbers
                            shown_sel <= bet_select;
                            field <= 0; dig <= 0; dx <= 0; ty <= 0;
                            state <= TEXT;
                        end
                        else if (!blank) begin  // left/middle symbol shown -> pause/wait
                            wait_count <= 0; state <= WAIT;
                        end
                    end
                end
            end

            WAIT: begin  // nothing drawn, count to 1 s then draw next reel
                wait_count <= wait_count + 1'b1;
                if (wait_count == REVEAL_DELAY) state <= LOAD;
            end

            TEXT: begin   // 1 pixel per clk
            //draw credits, bet, and win numbers one pixel at a time
                dx <= dx + 1'b1; // across the digit cell
                if (dx == 23) begin  // end of this digit's row
                    dx <= 0;
                    dig <= dig + 1'b1; // next digit
                    if (dig == ndig - 1'b1) begin // last digit in this number
                        dig <= 0;
                        ty <= ty + 1'b1; // next row down
                        if (ty == 27) begin  // number finished
                            ty <= 0;
                            field <= field + 1'b1; // credits -> bet -> win
                            if (field == 2) begin  // all numbers drawn
                                state <= IDLE;
                                //when all three are done, go back to IDLE and :
                                if (full_draw) begin spin_busy <= 0; full_draw <= 0; end // ready for next spin
                            end
                        end
                    end
                end
            end
            endcase
        end
    end

    // 5. REEL PIXEL
    // picks WHICH picture and WHERE on screen for the reel being drawn
    reg [2:0] symbol;
    reg [9:0] reel_x;  //left edge x of the current reel
    reg [31:0] image; //the chosen ROM pixel, AARRGGBB
    always @(*) begin 
        case (reel)
            0: begin symbol = reel1; reel_x = 10'd110; end  // reel 0: left window
            1: begin symbol = reel2; reel_x = 10'd280; end  // reel 1: middle window
            default: begin symbol = reel3; reel_x = 10'd450; end // reel 2: right window
        endcase
        case (symbol) // which symbol is on that reel
            1: image = lemon; // 1 = lemon ROM pixel
            2: image = bell;  // 2 = bell ROM pixel
            3: image = seven; // 3 = seven ROM pixel
            default: image = cherry; // 0 = cherry ROM pixel
        endcase
    end

    wire opaque = image[31:24] >= 8'h80; // opaque = 1 if alpha high, meaning the pixel is part of the symbol. low = transparent
                                            // otherwise it's drawn white

    // 6. NUMBER PIXEL
    // works out if the current pixel of a number is gold (digit) or black (background)
    reg [7:0] value, bet_value;  // value = number being drawn, bet_value = bet amount
    reg [9:0] field_x; // x where this number's box starts
    always @(*) begin
        case (shown_sel) // switch setting -> bet amount
            0: bet_value = 1; // SW = 00 -> bet 1
            1: bet_value = 5;  // SW = 01 -> bet 5
            2: bet_value = 10; // SW = 10 -> bet 10
            default: bet_value = 20; // SW = 11 -> bet 20
        endcase
        case (field)  //which box are we drawing
            0: begin value = credits;   field_x = 10'd81;  end // CREDITS box
            1: begin value = bet_value; field_x = 10'd185; end // BET box
            default: begin value = last_win; field_x = 10'd452; end // WIN box
        endcase
    end

    wire [3:0] hundreds = value / 100;    //split number  
    wire [3:0] tens = (value / 10) % 10; 
    wire [3:0] ones = value % 10; 

    reg [3:0] digit; // digit to draw now (digit 15 = blank)
    always @(*) begin  // last position = ones, one before = tens, first of 3 = hundreds
        if (dig == ndig - 1) digit = ones;  // ones, always shown
        else if (dig == ndig - 2) begin  // tens
            if (hundreds == 0 && tens == 0) digit = 15;  // leading zero -> blank
            else digit = tens;
        end
        else begin  // hundreds
            if (hundreds == 0) digit = 15;  // leading zero -> blank
            else digit = hundreds;
        end
    end

    wire [4:0] font_bits;  // the 5 pixels of one font row
    digit_font FONT(.digit(digit), .row(ty[4:2]), .bits(font_bits));   // row = ty/4 (font is 4x bigger)
        //digit_font gives the 5x7 shape
    wire text_on = (dx < 20) && font_bits[3'd4 - dx[4:2]];   // col = dx/4; bit 4 is leftmost; dx 20-23 = gap
        //text_on = 1 if this pixel is part of the digit (gold), otherwise black

    // 7. END SCREEN PIXEL: combinational, w/o clock
    // broke (0 credits): whole screen black, red "YOU ARE BROKE!"
    // quit with >= 100:  solid gold band, black "YOU WIN $X" + "KEEP GAMBLING!"
    // quit with < 100:   solid black band, bigger red "YOU LOST $X"
    // band = rows 112-360, so the title and the CREDITS/BET/WIN numbers keep what they showed
    wire lost = ~won & ~broke;  // quit while behind

    // the $ amount as text with no leading zeros, e.g. "155", "42 ", "7  "
    //end_amount is how much you won or lost, worked out in section 4.
    wire [3:0] e_hund = end_amount / 100;          // digits of the $ amount
    wire [3:0] e_tens = (end_amount / 10) % 10;
    wire [3:0] e_ones = end_amount % 10;
    wire [7:0] H = "0" + e_hund;  // hundreds digit, turn each digit into an ASCII character
    wire [7:0] T = "0" + e_tens;  // tens digit
    wire [7:0] O = "0" + e_ones;  // ones digit
    reg [23:0] amount_str;  // the 3 characters
    reg [1:0] amount_len;   // how many of them are digits so can drop leading zeros and space at end
    always @(*) begin
        if (e_hund != 0) begin amount_str = {H, T, O}; amount_len = 3; end  // e.g. 155
        else if (e_tens != 0) begin amount_str = {T, O, " "}; amount_len = 2; end  // e.g. 42
        else begin amount_str = {O, "  "}; amount_len = 1; end  // e.g. 7
    end

    // settings for each screen; each line is a 14-character string (8 bits per char, first char = highest bits)
    reg [8*14-1:0] line1_str;   // text of line 1
    reg [4:0] line1_len;        // characters really used, for centring
    reg [8:0] line1_y;          // top of line 1
    reg [8:0] end_bg, end_fg;   // band colour / text colour
    reg [5:0] char_w, char_h;   // size of one character: 24x28 normally, 30x35 for the bigger lost text
    always @(*) begin
        if (broke) begin
            line1_str = "YOU ARE BROKE!";  line1_len = 14;  line1_y = 226; //line1_len is how many characters are really used, needed to centre the text
            end_bg = BLACK;  end_fg = RED;  char_w = 24;  char_h = 28; //char_w and h are letter size
        end
        else if (won) begin
            line1_str = {"YOU WIN $", amount_str, "  "};  line1_len = 9 + amount_len;  line1_y = 200;
            end_bg = GOLD;  end_fg = BLACK;  char_w = 24;  char_h = 28;
        end
        else begin  // lost
            line1_str = {"YOU LOST $", amount_str, " "};  line1_len = 10 + amount_len;  line1_y = 219;
            end_bg = BLACK;  end_fg = RED;  char_w = 30;  char_h = 35;
        end
    end

    // which line the current row (sy) is on
    reg on_line1, on_line2;     // inside line 1 / inside line 2
    reg [8*14-1:0] line_str;    // text of that line
    reg [4:0] len;              // its length
    reg [8:0] line_y;           // its top row
    always @(*) begin
        on_line1 = (sy >= line1_y) && (sy < line1_y + char_h); // true if between top of line 1 and the top plus the letter height
        on_line2 = won && (sy >= 244) && (sy < 272);  // true only on the win screen, "KEEP GAMBLING!"
        if (on_line2) begin line_str = "KEEP GAMBLING!"; len = 14; line_y = 244; end
        else begin line_str = line1_str; len = line1_len; line_y = line1_y; end
    end

    wire [9:0] line_x = 10'd320 - len*char_w/2;  // start x so the line is centred, bcs 320 is the middle of the 640-wide screen
    wire in_text = (on_line1 | on_line2) && (sx >= line_x) && (sx < line_x + len*char_w); //true if this pixel is on a text line and between the line's start and end
    wire [9:0] off_x = sx - line_x;  // distance from start of line
    wire [8:0] cy = sy - line_y;     // row inside the line

    // where we are inside the 5x7 font
    reg [4:0] ci, cx;  // which character (0 = first) / column inside that character
    reg [2:0] font_col, font_col_left, font_row;  // font column / font column 2 px to the left (bold) / font row
    always @(*) begin
        if (lost) begin  // bigger: each font pixel is 5x5 on screen, 30 px per character
            ci = off_x / 30;  cx = off_x % 30; //30 is char width
            font_col = cx / 5;  font_col_left = (cx - 2) / 5;  font_row = cy / 5;
        end
        else begin  // normal: each font pixel is 4x4 on screen, 24 px per character
            ci = off_x / 24;  cx = off_x % 24;
            font_col = cx / 4;  font_col_left = (cx - 2) / 4;  font_row = cy / 4;
        end
    end

    wire [7:0] ch = line_str[8*(13 - ci) +: 8];  // ci-th character (+: 8 takes 8 bits upward)
    wire [4:0] end_bits;  // the 5 pixels of one font row
    char_font CHARS(.ch(ch), .row(font_row), .bits(end_bits));

    reg end_text_on;  // 1 = this pixel is part of a letter
    always @(*) begin
        end_text_on = 0;
        if (in_text && font_col < 5 && end_bits[3'd4 - font_col]) end_text_on = 1;  // normal letter pixel (col 5 = gap)
        if (in_text && cx >= 2 && font_col_left < 5 && end_bits[3'd4 - font_col_left]) end_text_on = 1;  // bold: lit 2 px to the left too
    end

    // the adapter draws this ON TOP of the picture while game_over is 1; video memory is never changed,
    // so pressing KEY0 brings back exactly what was on the screen before
    wire overlay_on = game_over & (broke | (sy >= 112 && sy <= 360));  // broke: whole screen, else the band
    reg [8:0] overlay_color;
    always @(*) begin
        if (end_text_on) overlay_color = end_fg;  // letter pixel
        else overlay_color = end_bg;  // band / black screen
    end

    // 8. VGA output: sends the current pixel's position and colour to the VGA adapter
    // The frame buffer is 320x240 (half of the 640x480 screen, each stored pixel is shown 2x2).
    // All positions below are still in screen pixels (0-639 / 0-479) and are halved when written,
    // and only every other pixel/row of the artwork is written, so everything keeps its size.
    reg [8:0] x; // frame buffer column 0-319
    reg [7:0] y; // frame buffer row 0-239
    reg [8:0] color;  // 9-bit colour
    always @(*) begin
        if (state == TEXT) begin  // drawing numbers
            x = (field_x + dig*24 + dx) >> 1;  // box start + 24 per digit + column in digit, halved
            y = (TEXT_Y + ty) >> 1;            // top of numbers + row in digit, halved
            if (text_on) color = GOLD;  // digit pixel
            else color = BLACK;  // background
        end
        else begin  // drawing reels
            x = (reel_x + col) >> 1;  // reel left edge + column in picture, halved
            y = (REEL_Y + row) >> 1;  // reel top + row in picture, halved
            if (blank || !opaque) color = WHITE;  // white pass, or transparent -> white
            else color = {image[23:21], image[15:13], image[7:5]};  // top 3 bits of R, G, B
        end
    end

    // keep only every other column and row (the buffer has half the pixels)
    wire even_px = (state == TEXT) ? (~dx[0] & ~ty[0]) : (~col[0] & ~row[0]);
    wire write_pixel = ((state == DRAW) | (state == TEXT)) & even_px; // = 1 only in DRAW or TEXT, on an even pixel

    // stores (x, y, color) in video memory when write = 1 and drives the monitor
    vga_adapter VGA(.resetn(KEY[0]), .clock(CLOCK_50), .color(color), .x(x), .y(y), .write(write_pixel),
                    .scan_x(sx), .scan_y(sy), .overlay_on(overlay_on), .overlay_color(overlay_color), // end screen on top
                    .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),   // colour outputs and sync signals
                    .VGA_BLANK_N(VGA_BLANK_N), .VGA_CLK(VGA_CLK));  // blanking and pixel clock
    defparam VGA.RESOLUTION = "320x240";  // 640x480 would not leave enough memory for the sounds
    defparam VGA.BACKGROUND_IMAGE = "./MIF/background.mif"; // background loaded when board is programmed

endmodule
