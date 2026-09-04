import simplifile

import chip8_emulator/chip8

pub fn emulator_load_rom_test() {
  let initial_emulator = chip8.init()
  let assert Ok(rom) = simplifile.read_bits(from: "test/roms/1-chip8-logo.ch8")
  let assert Ok(emulator_with_loaded_rom) = chip8.load_rom(initial_emulator, rom)
  echo emulator_with_loaded_rom
}
