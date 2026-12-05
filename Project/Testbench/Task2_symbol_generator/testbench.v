`timescale 1ns / 1ps

module testbench;
    reg clk;
    reg reset;
    reg spin;
    wire [7:0] random_out;
    wire [2:0] reel1, reel2, reel3;
    wire done;
    wire lfsr_enable;

    //Connect Task 1
    lfsr U1 (
        .clk(clk),
        .reset(reset),
        .enable(lfsr_enable),
        .random_out(random_out)
    );
    //Connect Task 2
    symbol_generator U2 (
        .clk(clk),
        .reset(reset),
        .spin(spin),
        .random_out(random_out),
        .reel1(reel1),
        .reel2(reel2),
        .reel3(reel3),
        .done(done),
        .lfsr_enable(lfsr_enable)
    );
    always #5 clk = ~clk; //clock changes every 5ns

	initial begin
        clk = 0;
        reset = 1;
        spin = 0;

        #10 reset = 0; //after 10ns, reset becomes low, allowing the modules to operate
        #10 spin = 1; //after another 10 ns, spin becomes high to start the spinning process
        #10 spin = 0;

        wait(done==1); //pauses the testbench until all three reels have been generated
        #1; //wait another 1ns
        $display("Reel 1 = %b", reel1);
        $display("Reel 2 = %b", reel2);
        $display("Reel 3 = %b", reel3);
        $display("Done = %b", done);

        #10 $stop;
    end
endmodule
