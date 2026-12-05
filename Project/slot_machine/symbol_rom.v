module symbol_rom #(
    parameter MIF_FILE = "./MIF/cherry_80x80.mif"
)( //each copy in vga_demo.v can pass a different file, 
//so one module works for all four symbols
    input wire clock,
    input wire [12:0] address,   // 0 .. 6399 (13 bits can count up to 8191)
    output wire [31:0] pixel      // AARRGGBB
);

    altsyncram symbol_memory ( //Intel's built-in memory block
        .clock0 (clock),
        .address_a (address), //address in
        .q_a (pixel) //data out
    );

    defparam //set memory setting
        symbol_memory.operation_mode = "ROM", //content never change after programming
        symbol_memory.width_a = 32, //32 bits per word, one pixel
        symbol_memory.widthad_a = 13, //13-bit address
        symbol_memory.numwords_a = 6400, //numwords is 6400 words, one per pixel (80x80)
        symbol_memory.address_reg_a = "CLOCK0",
        symbol_memory.outdata_reg_a = "UNREGISTERED", //no extra register on output, 
                                        //so pixel comes out one clock after address
        symbol_memory.clock_enable_input_a = "BYPASS", //no clock-enable signal, so memory runs on every clock
        symbol_memory.clock_enable_output_a = "BYPASS",
        symbol_memory.init_file = MIF_FILE, //fills the ROM from MIF when board is programmed
        symbol_memory.intended_device_family = "Cyclone V",
        symbol_memory.lpm_type = "altsyncram";

endmodule
