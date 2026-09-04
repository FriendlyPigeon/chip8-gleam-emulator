import gleam/result
import gleam/int
import gleam/list
import gleam/bit_array
import iv

const characters = [
  // 0
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0x90:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  // 1
  <<0x20:8>>,
  <<0x60:8>>,
  <<0x20:8>>,
  <<0x20:8>>,
  <<0x70:8>>,
  // 2
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  // 3
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0xF0:8>>,
  // 4
  <<0x90:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0x10:8>>,
  // 5
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0xF0:8>>,
  // 6
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  // 7
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0x20:8>>,
  <<0x40:8>>,
  <<0x40:8>>,
  // 8
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  // 9
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  <<0x10:8>>,
  <<0xF0:8>>,
  // A
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0xF0:8>>,
  <<0x90:8>>,
  <<0x90:8>>,
  // B
  <<0xE0:8>>,
  <<0x90:8>>,
  <<0xE0:8>>,
  <<0x90:8>>,
  <<0xE0:8>>,
  // C
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0x80:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  // D
  <<0xE0:8>>,
  <<0x90:8>>,
  <<0x90:8>>,
  <<0x90:8>>,
  <<0xE0:8>>,
  // E
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  // F
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0xF0:8>>,
  <<0x80:8>>,
  <<0x80:8>>,
]

pub opaque type MemoryAccessError {
  AddressOutsideRange
}

pub opaque type RomLoadError {
  RomLoadError
}

pub type Memory {
  Memory(iv.Array(BitArray))
}

fn beginning_bytes() -> List(BitArray) {
  let empty_padding = int.range(from: 0x50, to: 0x200, with: [], run: fn(acc, _count) {
    list.prepend(acc, <<0x0:8>>)
  })
  list.append(characters, empty_padding)
}

pub fn load_rom(rom_bytes: BitArray, loaded_bytes: List(BitArray)) -> Result(Memory, RomLoadError) {
  case rom_bytes {
    <<>> -> Ok(Memory(list.append(beginning_bytes(), loaded_bytes |> list.reverse) |> iv.from_list))

    <<byte:8-bits, rest:bits>> -> load_rom(rest, list.prepend(loaded_bytes, byte))

    _ -> panic as "ROM not byte aligned"
  }
}

pub fn get_word(memory: Memory, address: Int) -> Result(BitArray, MemoryAccessError) {
  let Memory(memory_array) = memory

  iv.slice(memory_array, start: address, size: 2)
  |> result.map(fn(bytes) {
    bytes
    |> iv.to_list
    |> bit_array.concat
  })
  |> result.replace_error(AddressOutsideRange)
}
