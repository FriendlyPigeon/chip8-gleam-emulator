import iv
import gleam/float
import gleam/dynamic/decode
import gleam/dict
import lustre/event
import chip8_emulator/chip8
import gleam/int
import gleam/option
import lustre
import lustre/attribute
import lustre/element/html
import lustre/effect
import lustre/element

import chip8_emulator/canvas_renderer
import chip8_emulator/key

const timer_step_ms = 16.67
const instructions_per_second = 700.0

type Model {
  Model(
    emulator: chip8.Chip8,
    timer_accumulator_ms: Float,
    instruction_accumulator: Float,
    renderer: option.Option(canvas_renderer.Renderer),
    running: Bool
  )
}

type Message {
  UserPressedKey(String)
  UserReleasedKey(String)
  Frame(Float)
  StepOnce
  TogglePause
  RomChosen
  RomRead(Result(#(String, BitArray), String))
  CanvasReady(canvas_renderer.Renderer)
}

@external(javascript, "./chip8_emulator/timer.ffi.mjs", "startAnimationLoop")
fn start_animation_loop(callback: fn(Float) -> Nil) -> Nil

fn run_animation_loop() -> effect.Effect(Message) {
  effect.from(fn(dispatch) {
    start_animation_loop(fn(delta_ms) {
      dispatch(Frame(delta_ms))
    })
  })
}


fn advance_timers(model: Model, delta_ms: Float) -> Model {
  let elapsed = model.timer_accumulator_ms +. delta_ms
  let ticks = float.truncate(elapsed /. timer_step_ms)

  let remaining =
    elapsed -. int.to_float(ticks) *. timer_step_ms

  Model(
    ..model,
    emulator: chip8.tick_timers(model.emulator, ticks),
    timer_accumulator_ms: remaining
  )
}

fn advance_cpu(model: Model, delta_ms: Float) -> Model {
  let delta_ms = float.min(delta_ms, 100.0)

  let instructions_elapsed = delta_ms *. instructions_per_second /. 1000.0
  let pending = model.instruction_accumulator +. instructions_elapsed
  let step_count = float.truncate(pending)
  let remaining = pending -. int.to_float(step_count)
  let emu = chip8.run_steps(model.emulator, step_count)

  Model(..model,
    emulator: emu,
    instruction_accumulator: remaining
  )
}

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}

fn init(_args) -> #(Model, effect.Effect(Message)) {
  let model = Model(
    emulator: chip8.init(),
    timer_accumulator_ms: 0.0,
    instruction_accumulator: 0.0,
    renderer: option.None,
    running: False
  )
  #(model, effect.batch([
    run_animation_loop(),
    initialize_renderer(),
  ]))
}

fn initialize_renderer() -> effect.Effect(Message) {
  effect.before_paint(fn(dispatch, _root) {
    let renderer =
      canvas_renderer.create(
        "#chip8-canvas",
        64,
        32
      )

    dispatch(CanvasReady(renderer))
  })
}

fn update(model: Model, message: Message) -> #(Model, effect.Effect(Message)) {
  case message {
    UserPressedKey(key) -> {
      #(
        Model(..model, emulator:
          case key.from_string(key) {
            Ok(pressed_key) -> chip8.set_key(model.emulator, pressed_key)
            Error(err) -> model.emulator
          }
        ),
        effect.none()
      )
    }
    UserReleasedKey(key) -> {
      #(
        Model(..model, emulator:
          case key.from_string(key) {
            Ok(released_key) -> chip8.unset_key(model.emulator, released_key)
            Error(err) -> model.emulator
          }
        ),
        effect.none()
      )
    }
    Frame(delta_ms) -> {
      case model.running {
        True -> {
          let model = advance_timers(model, delta_ms) |> advance_cpu(delta_ms)
          render_buffer_to_canvas(model)
          #(
            model,
            effect.none()
          )
        }
        False -> #(model, effect.none())
      }
    }
    StepOnce -> {
      case model.running {
        True -> #(model, effect.none())
        False -> {
          let new_emu = chip8.step(model.emulator)
          #(Model(..model, emulator: new_emu), effect.none())
        }
      }
    }
    TogglePause -> #(Model(..model, running: !model.running), effect.none())
    RomChosen -> #(model, read_selected_rom())
    RomRead(Ok(#(name, bytes))) -> {
      case chip8.load_rom(model.emulator, bytes) {
        Ok(new_emulator) -> #(Model(..model, emulator: new_emulator, running: True), effect.none())
        Error(err) -> {
          echo err
          #(model, effect.none())
        }
      }
    }
    RomRead(Error(reason)) -> {
      echo reason
      #(model, effect.none())
    }
    CanvasReady(renderer) -> {
      #(
        Model(..model, renderer: option.Some(renderer)),
        effect.none()
      )
    }
  }
}

fn view(model: Model) -> element.Element(Message) {
  html.div([], [
    html.canvas([
      attribute.id("chip8-canvas"),
      attribute.width(64),
      attribute.height(32),
      attribute.tabindex(1),
      on_initial_keydown(UserPressedKey),
      event.on_keyup(UserReleasedKey)
    ]),
    html.input([
      attribute.id("rom-file"),
      attribute.type_("file"),
      attribute.accept([".ch8"]),
      event.on("change", decode.success(RomChosen))
    ])
  ])
}

@external(javascript, "./chip8_emulator/rom_loader.ffi.mjs", "readRomFile")
fn read_rom_file(
  element_id: String,
  on_success: fn(String, BitArray) -> Nil,
  on_error: fn(String) -> Nil
) -> Nil

fn read_selected_rom() -> effect.Effect(Message) {
  effect.from(fn(dispatch) {
    read_rom_file(
      "rom-file",
      fn(name, bytes) {
        dispatch(RomRead(Ok(#(name, bytes))))
      },
      fn(reason) {
        dispatch(RomRead(Error(reason)))
      }
    )
  })
}

fn render_buffer_to_canvas(model: Model) {
  let display_buffer = chip8.get_display_buffer(model.emulator)

  int.range(from: 0, to: 64, with: "", run: fn(_acc, x) {
    int.range(from: 0, to: 32, with: "", run: fn(_acc, y) {
      let assert Ok(pixel_filled) = iv.at(from: display_buffer, at: 64 * y + x)
      let pixel_color = case pixel_filled {
        1 -> 0
        0 -> 255
        _ -> 255
      }

      case model.renderer {
        option.Some(renderer) -> {
          canvas_renderer.set_pixel(
            renderer,
            x: x,
            y: y,
            red: pixel_color,
            green: pixel_color,
            blue: pixel_color,
            alpha: 255,
          )
          ""
        }
        option.None -> ""
      }
    })
  })

  let assert option.Some(renderer) = model.renderer
  canvas_renderer.render(renderer)
}

fn on_initial_keydown(message: fn(String) -> msg) {
  event.on("keydown", {
    use key <- decode.field("key", decode.string)
    use repeat <- decode.field("repeat", decode.bool)

    case repeat {
      False -> decode.success(message(key))
      True -> {
        decode.failure(
          message(key),
          expected: "initial keydown"
        )
      }
    }
  })
}
