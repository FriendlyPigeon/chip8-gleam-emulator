import gleam/bit_array
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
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
  AddressOutsideRange(Int)
}

pub opaque type RomLoadError {
  RomLoadError
}

pub type Memory {
  Memory(iv.Array(BitArray))
}

fn beginning_bytes() -> List(BitArray) {
  let empty_padding =
    int.range(from: 0x50, to: 0x200, with: [], run: fn(acc, _count) {
      list.prepend(acc, <<0x0:8>>)
    })
  list.append(characters, empty_padding)
}

pub fn load_rom(
  rom_bytes: BitArray,
  loaded_bytes: List(BitArray),
) -> Result(Memory, RomLoadError) {
  case rom_bytes {
    <<>> -> {
      let loaded_bytes = list.reverse(loaded_bytes)
      let remaining_bytes = 0x1000 - 0x200 - list.length(loaded_bytes)

      case remaining_bytes < 0 {
        True -> Error(RomLoadError)
        False -> {
          let ending_bytes =
            int.range(from: 0, to: remaining_bytes, with: [], run: fn(acc, _) {
              list.prepend(acc, <<0x0:8>>)
            })

          Ok(Memory(
            beginning_bytes()
            |> list.append(loaded_bytes)
            |> list.append(ending_bytes)
            |> iv.from_list,
          ))
        }
      }
    }

    <<byte:8-bits, rest:bits>> ->
      load_rom(rest, list.prepend(loaded_bytes, byte))

    _ -> panic as "ROM not byte aligned"
  }
}

pub fn get_word(
  memory: Memory,
  address: Int,
) -> Result(BitArray, MemoryAccessError) {
  let Memory(memory_array) = memory

  iv.slice(memory_array, start: address, size: 2)
  |> result.map(fn(bytes) {
    bytes
    |> iv.to_list
    |> bit_array.concat
  })
  |> result.replace_error(AddressOutsideRange(address))
}

/// Prints all memory as a hexadecimal dump with 16 bytes per row.
///
/// Each row starts with its four-digit hexadecimal address, making the output
/// easy to scan in a terminal and compare against CHIP-8 memory addresses.
pub fn dump_memory(memory: Memory) -> Nil {
  let Memory(memory_array) = memory

  io.println("ADDRESS  00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F")
  dump_rows(iv.to_list(memory_array), 0, [])
}

fn dump_rows(bytes: List(BitArray), address: Int, row: List(String)) -> Nil {
  case bytes {
    [] ->
      case row {
        [] -> Nil
        _ -> print_row(address, row)
      }

    [byte, ..remaining] -> {
      let row = [byte_to_hex(byte), ..row]

      case list.length(row) == 16 {
        True -> {
          print_row(address, row)
          dump_rows(remaining, address + 16, [])
        }
        False -> dump_rows(remaining, address, row)
      }
    }
  }
}

fn print_row(address: Int, reversed_row: List(String)) -> Nil {
  let bytes = reversed_row |> list.reverse |> string.join(" ")
  io.println(address_to_hex(address) <> "  " <> bytes)
}

fn byte_to_hex(byte: BitArray) -> String {
  let assert <<high:4, low:4>> = byte
  nibble_to_hex(high) <> nibble_to_hex(low)
}

fn address_to_hex(address: Int) -> String {
  nibble_to_hex(address / 0x1000 % 0x10)
  <> nibble_to_hex(address / 0x100 % 0x10)
  <> nibble_to_hex(address / 0x10 % 0x10)
  <> nibble_to_hex(address % 0x10)
}

fn nibble_to_hex(nibble: Int) -> String {
  case nibble {
    0 -> "0"
    1 -> "1"
    2 -> "2"
    3 -> "3"
    4 -> "4"
    5 -> "5"
    6 -> "6"
    7 -> "7"
    8 -> "8"
    9 -> "9"
    10 -> "A"
    11 -> "B"
    12 -> "C"
    13 -> "D"
    14 -> "E"
    15 -> "F"
    _ -> panic as "Value is not a hexadecimal nibble"
  }
}
