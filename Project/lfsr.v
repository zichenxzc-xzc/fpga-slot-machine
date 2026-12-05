//8-bit LFSR to generate pseudo-random numbers
module lfsr(clk, reset, enable, random_out);
    input clk;
    input reset; //load 10110101 as starting value (SEED VALUE), can be any other values too
    input enable; //shift all bits one position to the left
    output reg [7:0] random_out; //8-bit random output

    always @(posedge clk) //update on rising clock edge
    begin
        if (reset) //reset the register
            random_out <= 8'b10110101; //set nonzero starting value
                                    //if all 0, LFSR stays zero forever
        else if (enable) //shift only when enabled thru XOR feedback
            //{} means concatenation
            random_out <= {random_out[6:0], random_out[7]^random_out[5]^random_out[4]^random_out[3]};
    end
endmodule
