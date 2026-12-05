// Symbol Selection for Three Reels
//take the 8-bit random output from lfsr.v and convert it into three slot machine symbols
module symbol_generator(
    input clk,
    input reset,
    input spin, //start spin signal
    input [7:0] random_out, //8-bit LFSR output
    output reg [2:0] reel1, //first reel symbol
    output reg [2:0] reel2, //second reel symbol
    output reg [2:0] reel3, //third reel symbol
    output reg done, //indicate spin is finished
    output lfsr_enable //control LFSR shifting
);

reg [2:0] state; //store current FSM state
reg [2:0] selected_symbol; //store decoded symbol
reg [2:0] gap; //NEW: counts 8 clocks between reels, so all 8 LFSR bits are new before the next grab
//gap is 3 bits to store 0 - 7 (8 nums in total)
parameter IDLE = 3'd0, //waiting for a spin
            REEL1 = 3'd1, //capturing reel 1
            REEL2 = 3'd2,
            REEL3 = 3'd3,
            DONE = 3'd4; //finished

//enable during first or second or third capture
assign lfsr_enable = (state==REEL1) || (state==REEL2) || (state==REEL3);

always @(*) begin //decode random bits into symbols
    case (random_out[2:0]) //check lower three bits of the 8-bit LFSR output
        3'b000, 3'b001, 3'b010: selected_symbol = 3'b000; //cherry
        3'b011, 3'b100: selected_symbol = 3'b001; //lemon
        3'b101, 3'b110: selected_symbol = 3'b010; //bell
        3'b111: selected_symbol = 3'b011; //lucky seven
        default: selected_symbol = 3'b000; //default cherry
    endcase
end

always @(posedge clk) begin
    if (reset) begin 
        state <= IDLE; //return to IDLE
        reel1 <= 3'b000; //clear each reel
        reel2 <= 3'b000;
        reel3 <= 3'b000;
        done <= 0; //clear done signal
        gap <= 0; //NEW: clear wait counter
    end
    else begin
        case (state) //check current state
            IDLE: begin //wait for spin
                done <= 0;
                if (spin) //check spin button
                    state <= REEL1; //start first reel
            end
            REEL1: begin //capture first symbol
                reel1 <= selected_symbol; //save first symbol
                state <= REEL2; //move to second reel
                gap <= 0; //NEW: start counting the wait
            end
            REEL2: begin
                gap <= gap + 1'b1; //NEW: +1 every clk while waiting
                if (gap == 7) begin //NEW: 8 clks after reel 1, LFSR fully changed
                    reel2 <= selected_symbol; 
                    state <= REEL3;
                    gap <= 0; //NEW: restart count for reel 3
                end
            end
            REEL3: begin
                gap <= gap + 1'b1; //NEW: same wait again
                if (gap == 7) begin //NEW: 8 clks after reel 2
                    reel3 <= selected_symbol; 
                    state <= DONE;
                end
            end
            DONE: begin //all reels captured
                done <= 1; //signal completion
                state <= IDLE; //return to idle
            end
            default: state <= IDLE; //recover from invalid state
        endcase
    end
end
endmodule
