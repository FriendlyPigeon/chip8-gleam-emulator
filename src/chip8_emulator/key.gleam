pub type Key {
  Key0
  Key1
  Key2
  Key3
  Key4
  Key5
  Key6
  Key7
  Key8
  Key9
  KeyA
  KeyB
  KeyC
  KeyD
  KeyE
  KeyF
}

pub opaque type InvalidKey {
  InvalidKeyString(String)
  InvalidKeyInt(Int)
}

pub fn from_string(key: String) -> Result(Key, InvalidKey) {
  case key {
    "0" -> Ok(Key0)
    "1" -> Ok(Key1)
    "2" -> Ok(Key2)
    "3" -> Ok(Key3)
    "4" -> Ok(Key4)
    "5" -> Ok(Key5)
    "6" -> Ok(Key6)
    "7" -> Ok(Key7)
    "8" -> Ok(Key8)
    "9" -> Ok(Key9)
    "a" -> Ok(KeyA)
    "b" -> Ok(KeyB)
    "c" -> Ok(KeyC)
    "d" -> Ok(KeyD)
    "e" -> Ok(KeyE)
    "f" -> Ok(KeyF)
    _ -> Error(InvalidKeyString(key))
  }
}

pub fn from_int(key: Int) -> Result(Key, InvalidKey) {
  case key {
    0x0 -> Ok(Key0)
    0x1 -> Ok(Key1)
    0x2 -> Ok(Key2)
    0x3 -> Ok(Key3)
    0x4 -> Ok(Key4)
    0x5 -> Ok(Key5)
    0x6 -> Ok(Key6)
    0x7 -> Ok(Key7)
    0x8 -> Ok(Key8)
    0x9 -> Ok(Key9)
    0xA -> Ok(KeyA)
    0xB -> Ok(KeyB)
    0xC -> Ok(KeyC)
    0xD -> Ok(KeyD)
    0xE -> Ok(KeyE)
    0xF -> Ok(KeyF)
    _ -> Error(InvalidKeyInt(key))
  }
}
