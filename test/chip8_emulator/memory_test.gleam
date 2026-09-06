import simplifile

import chip8_emulator/memory

pub fn loads_example_rom_into_memory_test() {
  let assert Ok(rom) = simplifile.read_bits(from: "test/roms/1-chip8-logo.ch8")
  echo memory.load_rom(rom, [])
}

pub fn allocates_all_chip8_memory_test() {
  let assert Ok(loaded_memory) = memory.load_rom(<<>>, [])
  let assert Ok(<<0:16>>) = memory.get_word(loaded_memory, 0xFFE)
}
