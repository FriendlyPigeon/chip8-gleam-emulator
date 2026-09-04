pub type RegisterIdentifier {
  V0
  V1
  V2
  V3
  V4
  V5
  V6
  V7
  V8
  V9
  VA
  VB
  VC
  VD
  VE
  VF
  VI // 16-bit
}

pub type RegisterIdentifierDecodeError {
  RegisterIdentifierOutsideRangeError(invalid_id: Int)
}

pub type GeneralPurposeRegister {
  GeneralPurposeRegister(identifier: RegisterIdentifier, value: Int)
}

pub type SpecialRegister {
  DelayRegister(value: Int)
  SoundRegister(value: Int)
}

pub type PseudoRegister {
  ProgramCounter(address: Int) // 16-bit
  StackPointer(address: Int)
}

pub opaque type Stack {
  Stack(values: List(Int)) // 16, 16-bit values
}

pub fn from_int(id: Int) -> Result(RegisterIdentifier, RegisterIdentifierDecodeError) {
  case id {
    0x0 -> Ok(V0)
    0x1 -> Ok(V1)
    0x2 -> Ok(V2)
    0x3 -> Ok(V3)
    0x4 -> Ok(V4)
    0x5 -> Ok(V5)
    0x6 -> Ok(V6)
    0x7 -> Ok(V7)
    0x8 -> Ok(V8)
    0x9 -> Ok(V9)
    0xA -> Ok(VA)
    0xB -> Ok(VB)
    0xC -> Ok(VC)
    0xD -> Ok(VD)
    0xE -> Ok(VE)
    0xF -> Ok(VF)
    0x10 -> Ok(VI)
    _ -> Error(RegisterIdentifierOutsideRangeError(id))
  }
}

pub fn to_int(id: RegisterIdentifier) -> Int {
  case id {
    V0 -> 0x0
    V1 -> 0x1
    V2 -> 0x2
    V3 -> 0x3
    V4 -> 0x4
    V5 -> 0x5
    V6 -> 0x6
    V7 -> 0x7
    V8 -> 0x8
    V9 -> 0x9
    VA -> 0xA
    VB -> 0xB
    VC -> 0xC
    VD -> 0xD
    VE -> 0xE
    VF -> 0xF
    VI -> 0x10
  }
}
