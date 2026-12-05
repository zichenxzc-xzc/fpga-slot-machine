`timescale 1ns / 1ps //Sets the simulation time unit to 1 ns and time precision to 1 ps

module testbench;
    reg clk;
    reg reset;
    reg enable;
    wire [7:0] random_out;
    lfsr U1 ( //creates an instance of the LFSR module and connects its signals to the testbench
        .clk(clk),
        .reset(reset),
        .enable(enable),
        .random_out(random_out)
    );

	initial begin
        clk = 0; //initial setup
        reset = 1;
        enable = 0;

        #10 reset = 0; //after 10 ns, reset becomes 0, allowing the LFSR to operate
        enable = 1; //enable becomes 1, allowing the LFSR to generate new pseudo-random values
        #150 enable = 0; //after another 150 ns, enable becomes 0, stopping the LFSR from updating
        #20 $stop; //after another 20 ns, pauses the simulation
    end
	always #5 clk = ~clk; //change clock value every 5ns
endmodule
