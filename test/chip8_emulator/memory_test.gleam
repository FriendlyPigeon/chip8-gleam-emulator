import simplifile

import chip8_emulator/memory

pub fn loads_example_rom_into_memory_test() {
  let assert Ok(rom) = simplifile.read_bits(from: "test/roms/1-chip8-logo.ch8")
  echo memory.load_rom(rom, [])
}
