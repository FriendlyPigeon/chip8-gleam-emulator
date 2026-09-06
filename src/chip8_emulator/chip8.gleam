import chip8_emulator/instructions
import gleam/dict
import gleam/int
import gleam/list
import iv

import chip8_emulator/key
import chip8_emulator/memory
import chip8_emulator/registers

pub opaque type Chip8 {
  Chip8(
    memory: memory.Memory,
    registers: dict.Dict(
      registers.RegisterIdentifier,
      registers.GeneralPurposeRegister,
    ),
    display_buffer: iv.Array(Int),
    pc: Int,
    sp: Int,
    stack: List(Int),
    delay_register: Int,
    sound_register: Int,
    keys_pressed: dict.Dict(key.Key, Bool),
  )
}

pub fn init() -> Chip8 {
  Chip8(
    memory: memory.Memory(iv.from_list([])),
    registers: dict.from_list([
      #(registers.V0, registers.GeneralPurposeRegister(registers.V0, 0)),
      #(registers.V1, registers.GeneralPurposeRegister(registers.V1, 0)),
      #(registers.V2, registers.GeneralPurposeRegister(registers.V2, 0)),
      #(registers.V3, registers.GeneralPurposeRegister(registers.V3, 0)),
      #(registers.V4, registers.GeneralPurposeRegister(registers.V4, 0)),
      #(registers.V5, registers.GeneralPurposeRegister(registers.V5, 0)),
      #(registers.V6, registers.GeneralPurposeRegister(registers.V6, 0)),
      #(registers.V7, registers.GeneralPurposeRegister(registers.V7, 0)),
      #(registers.V8, registers.GeneralPurposeRegister(registers.V8, 0)),
      #(registers.V9, registers.GeneralPurposeRegister(registers.V9, 0)),
      #(registers.VA, registers.GeneralPurposeRegister(registers.VA, 0)),
      #(registers.VB, registers.GeneralPurposeRegister(registers.VB, 0)),
      #(registers.VC, registers.GeneralPurposeRegister(registers.VC, 0)),
      #(registers.VD, registers.GeneralPurposeRegister(registers.VD, 0)),
      #(registers.VE, registers.GeneralPurposeRegister(registers.VE, 0)),
      #(registers.VF, registers.GeneralPurposeRegister(registers.VF, 0)),
      #(registers.VI, registers.GeneralPurposeRegister(registers.VI, 0)),
    ]),
    display_buffer: iv.initialise(64 * 32, fn(_) { 0 }),
    pc: 0x200,
    sp: 0,
    stack: [],
    delay_register: 0,
    sound_register: 0,
    keys_pressed: dict.from_list([
      #(key.Key0, False),
      #(key.Key1, False),
      #(key.Key2, False),
      #(key.Key3, False),
      #(key.Key4, False),
      #(key.Key5, False),
      #(key.Key6, False),
      #(key.Key7, False),
      #(key.Key8, False),
      #(key.Key9, False),
      #(key.KeyA, False),
      #(key.KeyB, False),
      #(key.KeyC, False),
      #(key.KeyD, False),
      #(key.KeyE, False),
      #(key.KeyF, False),
    ]),
  )
}

pub fn step(emulator: Chip8) -> Chip8 {
  case memory.get_word(emulator.memory, emulator.pc) {
    Ok(word) -> {
      let assert Ok(decoded_instruction) = instructions.decode_instruction(word)
      let advanced_emulator = Chip8(..emulator, pc: emulator.pc + 2)
      execute_instruction(advanced_emulator, decoded_instruction)
    }
    Error(err) -> {
      echo err
      panic as "Program counter step in emulator was out of bounds of memory limit"
    }
  }
}

pub fn run_steps(emulator: Chip8, count: Int) -> Chip8 {
  case count <= 0 {
    True -> emulator
    False -> {
      let new_emulator = step(emulator)
      run_steps(new_emulator, count - 1)
    }
  }
}

pub fn tick_timers(emulator: Chip8, ticks: Int) -> Chip8 {
  let ticks = int.max(ticks, 0)

  Chip8(
    ..emulator,
    delay_register: int.max(0, emulator.delay_register - ticks),
    sound_register: int.max(0, emulator.sound_register - ticks),
  )
}

pub fn sound_active(emulator: Chip8) -> Bool {
  emulator.sound_register > 0
}

pub fn set_key(emulator: Chip8, key_pressed: key.Key) -> Chip8 {
  Chip8(
    ..emulator,
    keys_pressed: dict.insert(emulator.keys_pressed, key_pressed, True),
  )
}

pub fn unset_key(emulator: Chip8, key_released: key.Key) -> Chip8 {
  Chip8(
    ..emulator,
    keys_pressed: dict.insert(emulator.keys_pressed, key_released, False),
  )
}

pub fn get_display_buffer(emulator: Chip8) -> iv.Array(Int) {
  emulator.display_buffer
}

pub fn get_program_counter(emulator: Chip8) -> Int {
  emulator.pc
}

fn execute_instruction(
  emulator: Chip8,
  instruction: instructions.Instruction,
) -> Chip8 {
  //echo instruction
  case instruction {
    instructions.SYS(_address) -> emulator
    instructions.CLS -> emulator
    instructions.RET ->
      case emulator.stack {
        [return_address, ..remaining_stack] ->
          Chip8(
            ..emulator,
            pc: return_address,
            sp: emulator.sp - 1,
            stack: remaining_stack,
          )
        [] -> emulator
      }
    instructions.JP(address) -> Chip8(..emulator, pc: address)
    instructions.CALL(address) ->
      Chip8(
        ..emulator,
        stack: list.prepend(emulator.stack, emulator.pc),
        sp: emulator.sp + 1,
        pc: address,
      )
    instructions.SEImmediate(register, byte) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      case value == byte {
        True -> Chip8(..emulator, pc: emulator.pc + 2)
        False -> emulator
      }
    }
    instructions.SNEImmediate(register, byte) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      case value != byte {
        True -> Chip8(..emulator, pc: emulator.pc + 2)
        False -> emulator
      }
    }
    instructions.SERegister(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      case value_x == value_y {
        True -> Chip8(..emulator, pc: emulator.pc + 2)
        False -> emulator
      }
    }
    instructions.LDImmediate(register, byte) -> {
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register,
          registers.GeneralPurposeRegister(register, byte),
        ),
      )
    }
    instructions.ADDImmediate(register, byte) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register,
          registers.GeneralPurposeRegister(register, value + byte),
        ),
      )
    }
    instructions.LDRegister(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register_x,
          registers.GeneralPurposeRegister(register_x, value_y),
        ),
      )
    }
    instructions.OR(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register_x,
          registers.GeneralPurposeRegister(
            register_x,
            int.bitwise_or(value_x, value_y),
          ),
        ),
      )
    }
    instructions.AND(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register_x,
          registers.GeneralPurposeRegister(
            register_x,
            int.bitwise_and(value_x, value_y),
          ),
        ),
      )
    }
    instructions.XOR(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register_x,
          registers.GeneralPurposeRegister(
            register_x,
            int.bitwise_exclusive_or(value_x, value_y),
          ),
        ),
      )
    }
    instructions.ADDRegister(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      let vf_set = case value_x + value_y {
        val if val > 255 -> 1
        _ -> 0
      }
      Chip8(
        ..emulator,
        registers: dict.insert(
            emulator.registers,
            register_x,
            registers.GeneralPurposeRegister(
              register_x,
              value_x + value_y |> int.bitwise_and(255),
            ),
          )
          |> dict.insert(
            registers.VF,
            registers.GeneralPurposeRegister(registers.VF, vf_set),
          ),
      )
    }
    instructions.SUB(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      let vf_set = case value_x > value_y {
        True -> 1
        False -> 0
      }
      Chip8(
        ..emulator,
        registers: dict.insert(
            emulator.registers,
            register_x,
            registers.GeneralPurposeRegister(register_x, value_x - value_y),
          )
          |> dict.insert(
            registers.VF,
            registers.GeneralPurposeRegister(registers.VF, vf_set),
          ),
      )
    }
    instructions.SHR(register_x, _register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let vf_set = int.bitwise_and(value_x, 1)
      Chip8(
        ..emulator,
        registers: dict.insert(
            emulator.registers,
            register_x,
            registers.GeneralPurposeRegister(register_x, value_x / 2),
          )
          |> dict.insert(
            registers.VF,
            registers.GeneralPurposeRegister(registers.VF, vf_set),
          ),
      )
    }
    instructions.SUBN(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      let vf_set = case value_y > value_x {
        True -> 1
        False -> 0
      }
      Chip8(
        ..emulator,
        registers: dict.insert(
            emulator.registers,
            register_x,
            registers.GeneralPurposeRegister(register_x, value_y - value_x),
          )
          |> dict.insert(
            registers.VF,
            registers.GeneralPurposeRegister(registers.VF, vf_set),
          ),
      )
    }
    instructions.SHL(register_x, _register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let vf_set = case int.bitwise_and(value_x, 0b1000_0000) {
        128 -> 1
        _ -> 0
      }
      Chip8(
        ..emulator,
        registers: dict.insert(
            emulator.registers,
            register_x,
            registers.GeneralPurposeRegister(register_x, value_x * 2),
          )
          |> dict.insert(
            registers.VF,
            registers.GeneralPurposeRegister(registers.VF, vf_set),
          ),
      )
    }
    instructions.SNERegister(register_x, register_y) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, value_y)) =
        dict.get(emulator.registers, register_y)
      let pc_increment = case value_x != value_y {
        True -> 2
        False -> 0
      }
      Chip8(..emulator, pc: emulator.pc + pc_increment)
    }
    instructions.LDI(value) -> {
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          registers.VI,
          registers.GeneralPurposeRegister(registers.VI, value),
        ),
      )
    }
    instructions.JPV0(address) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_v0)) =
        dict.get(emulator.registers, registers.V0)
      Chip8(..emulator, pc: address + value_v0)
    }
    instructions.RND(register, byte) -> {
      let random_num = int.random(256)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register,
          registers.GeneralPurposeRegister(
            register,
            int.bitwise_and(random_num, byte),
          ),
        ),
      )
    }
    instructions.DRW(register_x, register_y, byte_count) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, start_x)) =
        dict.get(emulator.registers, register_x)
      let assert Ok(registers.GeneralPurposeRegister(_, start_y)) =
        dict.get(emulator.registers, register_y)
      let assert Ok(registers.GeneralPurposeRegister(_, load_address)) =
        dict.get(emulator.registers, registers.VI)
      let #(updated_display_buffer, vf) =
        int.range(
          from: 0,
          to: 8,
          with: #(emulator.display_buffer, 0),
          run: fn(acc, sprite_x) {
            int.range(
              from: 0,
              to: byte_count,
              with: acc,
              run: fn(acc2, sprite_y) {
                let #(updating_display_buffer, vf) = acc2
                let screen_x = sprite_x + start_x
                let screen_y = sprite_y + start_y
                let wrapped_x = screen_x % 64
                let wrapped_y = screen_y % 32
                let screen_index = wrapped_y * 64 + wrapped_x
                let memory.Memory(memory_array) = emulator.memory
                let assert Ok(sprite_line_byte) =
                  iv.at(from: memory_array, at: load_address + sprite_y)
                let assert <<sprite_byte:8>> = sprite_line_byte
                let sprite_bit =
                  sprite_byte
                  |> int.bitwise_shift_right(7 - sprite_x)
                  |> int.bitwise_and(1)
                let assert Ok(current_screen_pixel) =
                  iv.at(from: updating_display_buffer, at: screen_index)
                let xored_pixel =
                  int.bitwise_exclusive_or(sprite_bit, current_screen_pixel)
                let vf = case
                  vf == 1 || current_screen_pixel == 1 && sprite_bit == 1
                {
                  True -> 1
                  False -> 0
                }
                #(
                  iv.try_set(
                    in: updating_display_buffer,
                    at: screen_index,
                    to: xored_pixel,
                  ),
                  vf,
                )
              },
            )
          },
        )

      Chip8(
        ..emulator,
        display_buffer: updated_display_buffer,
        registers: dict.insert(
          emulator.registers,
          registers.VF,
          registers.GeneralPurposeRegister(registers.VF, vf),
        ),
      )
    }
    instructions.SKP(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, key_value)) =
        dict.get(emulator.registers, register)
      let assert Ok(key) = key.from_int(key_value)
      let assert Ok(is_key_pressed) = dict.get(emulator.keys_pressed, key)
      case is_key_pressed {
        True -> Chip8(..emulator, pc: emulator.pc + 2)
        False -> emulator
      }
    }
    instructions.SKNP(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, key_value)) =
        dict.get(emulator.registers, register)
      let assert Ok(key) = key.from_int(key_value)
      let assert Ok(is_key_pressed) = dict.get(emulator.keys_pressed, key)
      case is_key_pressed {
        True -> emulator
        False -> Chip8(..emulator, pc: emulator.pc + 2)
      }
    }
    instructions.LDDT(register) -> {
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          register,
          registers.GeneralPurposeRegister(register, emulator.delay_register),
        ),
      )
    }
    instructions.LDK(register) -> {
      todo
    }
    instructions.SetDT(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      Chip8(..emulator, delay_register: value)
    }
    instructions.SetST(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      Chip8(..emulator, sound_register: value)
    }
    instructions.ADDIntoI(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value_x)) =
        dict.get(emulator.registers, register)
      let assert Ok(registers.GeneralPurposeRegister(_, value_i)) =
        dict.get(emulator.registers, registers.VI)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          registers.VI,
          registers.GeneralPurposeRegister(registers.VI, value_x + value_i),
        ),
      )
    }
    instructions.LDCharacterAddressIntoI(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      Chip8(
        ..emulator,
        registers: dict.insert(
          emulator.registers,
          registers.VI,
          registers.GeneralPurposeRegister(registers.VI, value),
        ),
      )
    }
    instructions.LoadBCDIntoI(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, value)) =
        dict.get(emulator.registers, register)
      let assert Ok(registers.GeneralPurposeRegister(_, base_address)) =
        dict.get(emulator.registers, registers.VI)
      let hundreds_digit = value / 100
      let tens_digit = value / 10 % 10
      let ones_digit = value % 10
      let bcd =
        [<<hundreds_digit:8>>, <<tens_digit:8>>, <<ones_digit:8>>]
        |> iv.from_list
      let memory.Memory(memory_array) = emulator.memory
      let assert Ok(updated_memory) =
        memory_array
        |> iv.replace(at: base_address, replace: 3, with: bcd)
      Chip8(..emulator, memory: memory.Memory(updated_memory))
    }
    instructions.LoadIntoMemoryUntilX(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, base_address)) =
        dict.get(emulator.registers, registers.VI)
      let last_register_int = registers.to_int(register)
      let memory.Memory(memory_array) = emulator.memory
      let updated_memory_array =
        int.range(
          from: 0x0,
          to: last_register_int + 1,
          with: memory_array,
          run: fn(mem, address_offset) {
            let assert Ok(current_register) = registers.from_int(address_offset)
            let assert Ok(registers.GeneralPurposeRegister(_, value)) =
              dict.get(emulator.registers, current_register)
            let value_byte = <<value:8>>
            iv.try_set(mem, at: base_address + address_offset, to: value_byte)
          },
        )
      Chip8(..emulator, memory: memory.Memory(updated_memory_array))
    }
    instructions.LoadIntoRegistersUntilX(register) -> {
      let assert Ok(registers.GeneralPurposeRegister(_, base_address)) =
        dict.get(emulator.registers, registers.VI)
      let memory.Memory(memory_array) = emulator.memory
      let last_register_int = registers.to_int(register)
      let updated_registers =
        int.range(
          from: 0x0,
          to: last_register_int + 1,
          with: emulator.registers,
          run: fn(reg, address_offset) {
            let assert Ok(value_byte) =
              iv.at(from: memory_array, at: base_address + address_offset)
            let assert <<value:8>> = value_byte
            let assert Ok(current_register) = registers.from_int(address_offset)
            dict.insert(
              reg,
              current_register,
              registers.GeneralPurposeRegister(current_register, value),
            )
          },
        )
      Chip8(..emulator, registers: updated_registers)
    }
    instructions.Noop -> emulator
  }
}

pub fn load_rom(
  emulator: Chip8,
  rom_bytes: BitArray,
) -> Result(Chip8, memory.RomLoadError) {
  case memory.load_rom(rom_bytes, []) {
    Ok(new_memory) -> {
      Ok(Chip8(..emulator, memory: new_memory))
    }
    Error(err) -> Error(err)
  }
}
