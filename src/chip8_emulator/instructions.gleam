import gleam/int
import chip8_emulator/registers
import gleam/bit_array
import gleam/result

pub type InstructionDecodeError {
  InstructionDecodeError(bytes: BitArray)
  InvalidRegister(register_id: Int)
}

pub type Instruction {
  SYS(address: Int) // 0nnn
  CLS // 00E0
  RET // 00EE
  JP(address: Int) // 1nnn
  CALL(address: Int) // 2nnn
  SEImmediate(register: registers.RegisterIdentifier, byte: Int) // 3xkk
  SNEImmediate(register: registers.RegisterIdentifier, byte: Int) // 4xkk
  SERegister(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 5xy0
  LDImmediate(register: registers.RegisterIdentifier, byte: Int) // 6xkk
  ADDImmediate(register: registers.RegisterIdentifier, byte: Int) // 7xkk
  LDRegister(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy0
  OR(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy1
  AND(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy2
  XOR(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy3
  ADDRegister(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy4
  SUB(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy5
  SHR(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy6
  SUBN(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xy7
  SHL(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 8xyE
  SNERegister(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier) // 9xy0
  LDI(value: Int) // Annn
  JPV0(address: Int) // Bnnn
  RND(register: registers.RegisterIdentifier, byte: Int) // Cxkk
  DRW(register_x: registers.RegisterIdentifier, register_y: registers.RegisterIdentifier, byte_count: Int) // Dxyn
  SKP(register: registers.RegisterIdentifier) // Ex9E
  SKNP(register: registers.RegisterIdentifier) // ExA1
  LDDT(register: registers.RegisterIdentifier) // Fx07
  LDK(register: registers.RegisterIdentifier) // Fx0A
  SetDT(register: registers.RegisterIdentifier) // Fx15
  SetST(register: registers.RegisterIdentifier) // Fx18
  ADDIntoI(register: registers.RegisterIdentifier) // Fx1E
  LDCharacterAddressIntoI(register: registers.RegisterIdentifier) // Fx29
  LoadBCDIntoI(register: registers.RegisterIdentifier) // Fx33
  LoadIntoMemoryUntilX(register: registers.RegisterIdentifier) // Fx55
  LoadIntoRegistersUntilX(register: registers.RegisterIdentifier) // Fx65
  Noop
}

fn get_register_id(id: Int) -> Result(registers.RegisterIdentifier, InstructionDecodeError) {
  case id {
    0x0 -> Ok(registers.V0)
    0x1 -> Ok(registers.V1)
    0x2 -> Ok(registers.V2)
    0x3 -> Ok(registers.V3)
    0x4 -> Ok(registers.V4)
    0x5 -> Ok(registers.V5)
    0x6 -> Ok(registers.V6)
    0x7 -> Ok(registers.V7)
    0x8 -> Ok(registers.V8)
    0x9 -> Ok(registers.V9)
    0xA -> Ok(registers.VA)
    0xB -> Ok(registers.VB)
    0xC -> Ok(registers.VC)
    0xD -> Ok(registers.VD)
    0xE -> Ok(registers.VE)
    0xF -> Ok(registers.VF)
    _ -> Error(InvalidRegister(id))
  }
}

pub fn decode_instruction(bytes: BitArray) -> Result(Instruction, InstructionDecodeError) {
  case bytes {
    <<0x0:4, 0x0:4, 0xE:4, 0x0:4>> -> Ok(CLS)
    <<0x0:4, 0x0:4, 0xE:4, 0xE:4>> -> Ok(RET)
    <<0x0:4, address:12>> -> Ok(SYS(address))
    <<0x1:4, address:12>> -> Ok(JP(address))
    <<0x2:4, address:12>> -> Ok(CALL(address))
    <<0x3:4, vx:4, byte:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(SEImmediate(register_id, byte))
    }
    <<0x4:4, vx:4, byte:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(SNEImmediate(register_id, byte))
    }
    <<0x5:4, vx:4, vy:4, 0x0:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(SERegister(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x6:4, vx:4, byte:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LDImmediate(register_id, byte))
    }
    <<0x7:4, vx:4, byte:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(ADDImmediate(register_id, byte))
    }
    <<0x8:4, vx:4, vy:4, 0x0:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(LDRegister(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x1:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(OR(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x2:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(AND(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x3:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(XOR(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x4:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(ADDRegister(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x5:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(SUB(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x6:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(SHR(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0x7:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(SUBN(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x8:4, vx:4, vy:4, 0xE:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(SHL(register_x: register_x_id, register_y: register_y_id))
    }
    <<0x9:4, vx:4, vy:4, 0x0:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(SNERegister(register_x: register_x_id, register_y: register_y_id))
    }
    <<0xA:4, value:12>> -> Ok(LDI(value))
    <<0xB:4, address:12>> -> Ok(JPV0(address))
    <<0xC:4, vx:4, byte:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(RND(register_id, byte))
    }
    <<0xD:4, vx:4, vy:4, nibble:4>> -> {
      use register_x_id <- result.try(get_register_id(vx))
      use register_y_id <- result.try(get_register_id(vy))
      Ok(DRW(register_x: register_x_id, register_y: register_y_id, byte_count: nibble))
    }
    <<0xE:4, vx:4, 0x9E:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(SKP(register_id))
    }
    <<0xE:4, vx:4, 0xA1:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(SKNP(register_id))
    }
    <<0xF:4, vx:4, 0x07:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LDDT(register_id))
    }
    <<0xF:4, vx:4, 0x0A:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LDK(register_id))
    }
    <<0xF:4, vx:4, 0x15:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(SetDT(register_id))
    }
    <<0xF:4, vx:4, 0x18:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(SetST(register_id))
    }
    <<0xF:4, vx:4, 0x1E:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(ADDIntoI(register_id))
    }
    <<0xF:4, vx:4, 0x29:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LDCharacterAddressIntoI(register_id))
    }
    <<0xF:4, vx:4, 0x33:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LoadBCDIntoI(register_id))
    }
    <<0xF:4, vx:4, 0x55:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LoadIntoMemoryUntilX(register_id))
    }
    <<0xF:4, vx:4, 0x65:8>> -> {
      use register_id <- result.try(get_register_id(vx))
      Ok(LoadIntoRegistersUntilX(register_id))
    }
    <<other:16>> -> Ok(Noop)
    _ -> Error(InstructionDecodeError(bytes))
  }
}
