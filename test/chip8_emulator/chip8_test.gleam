import gleeunit/should
import simplifile

import chip8_emulator/chip8

pub fn emulator_load_rom_test() {
  let initial_emulator = chip8.init()
  let assert Ok(rom) = simplifile.read_bits(from: "test/roms/1-chip8-logo.ch8")
  let assert Ok(emulator_with_loaded_rom) =
    chip8.load_rom(initial_emulator, rom)

  emulator_with_loaded_rom
  |> chip8.run_steps(100)
  |> chip8.get_program_counter
  |> should.equal(0x24E)
}

pub fn jump_updates_program_counter_test() {
  let assert Ok(emulator) = chip8.load_rom(chip8.init(), <<0x1200:16>>)

  emulator
  |> chip8.step
  |> chip8.get_program_counter
  |> should.equal(0x200)
}

pub fn call_and_return_update_program_counter_test() {
  let rom = <<0x2206:16, 0x1202:16, 0x0000:16, 0x00EE:16>>
  let assert Ok(emulator) = chip8.load_rom(chip8.init(), rom)

  let in_subroutine = chip8.step(emulator)
  in_subroutine
  |> chip8.get_program_counter
  |> should.equal(0x206)

  in_subroutine
  |> chip8.step
  |> chip8.get_program_counter
  |> should.equal(0x202)
}
