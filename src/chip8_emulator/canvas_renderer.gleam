pub type Renderer

@external(javascript, "./canvas_renderer.ffi.mjs", "createRenderer")
pub fn create(
  selector: String,
  width: Int,
  height: Int,
) -> Renderer

@external(javascript, "./canvas_renderer.ffi.mjs", "setPixel")
pub fn set_pixel(
  renderer: Renderer,
  x x: Int,
  y y: Int,
  red red: Int,
  green green: Int,
  blue blue: Int,
  alpha alpha: Int,
) -> Nil

@external(javascript, "./canvas_renderer.ffi.mjs", "render")
pub fn render(renderer: Renderer) -> Nil
