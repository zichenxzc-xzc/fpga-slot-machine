# Slot Machine on FPGA 

A slot machine game for the DE1-SoC board, written in Verilog. Players pick a bet with the switches, spin with a push button, and watch three reels animate on a VGA monitor, with sound effects for spins, wins, jackpots and game over. (ECE241 Digital Systems project, University of Toronto)

## Controls
- **KEY0**: reset
- **KEY1**: spin
- **KEY2**: quit
- **SW[1:0]**: bet size (1 / 5 / 10 / 20 credits)

## Authors
**Zichen Xu**
- Randomness and results: `lfsr.v`, `symbol_generator.v`, `matching_detector.v`, `payout_calculator.v`
- VGA graphics: `slot_machine/vga_demo.v` (top level), `symbol_rom.v`, `digit_font.v`, `char_font.v`, symbol and screen artwork (MIF files)
- ModelSim testbenches for each module (`Testbench/`) and the full-system testbench (`slot_machine/ModelSim/testbench.v`)

**Wanru (Vanessa) Ouyang**
- Game logic: `game_fsm.v`, `bet_credit.v`, `balance_update.v`, `quit_control.v`
- HEX display: `hex_decoder.v`, `game_display.v`
- Sound: `Sound/game_sound.v`, `sound_event_detect.v`, `sound_sequencer.v`, `slot_audio.v`

## Structure
- `*.v` (root): game logic modules (FSM, LFSR, symbol generation, matching, payout, betting)
- `slot_machine/`: Quartus project (`vga_demo.qpf`), VGA top level, fonts, symbol ROMs, MIF images
- `Sound/`: sound event detection, sequencing and playback
- `Testbench/`: ModelSim testbenches for each module

## How to run
1. Open `slot_machine/vga_demo.qpf` in Quartus.
2. Compile and program the DE1-SoC.
3. Connect a VGA monitor and speakers.

## Credits
Provided by the ECE241 course materials / Intel FPGA University Program / Terasic:
- VGA adapter: `slot_machine/vga_adapter/` (`vga_controller.v` modified to output scan coordinates)
- `slot_machine/bmp_to_mif/`: bitmap-to-MIF converter
- Audio cores: `Sound/Altera_UP_*.v`, `Audio_Controller.v`, `Audio_Clock.v`
- Audio codec setup: `Sound/I2C_Controller.v`, `avconf.v` (Terasic)
- Sample image `slot_machine/ModelSim/MIF/checkers_640_9.mif`
