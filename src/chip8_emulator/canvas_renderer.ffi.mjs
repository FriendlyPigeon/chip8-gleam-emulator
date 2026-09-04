export function createRenderer(selector, width, height) {
  const canvas = document.querySelector(selector);

  if (!(canvas instanceof HTMLCanvasElement)) {
    throw new Error(`Canvas not found: ${selector}`);
  }

  const context = canvas.getContext("2d");

  if (context === null) {
    throw new Error("Could not create 2D canvas context");
  }

  canvas.width = width;
  canvas.height = height;

  const imageData = context.createImageData(width, height);

  return {
    canvas,
    context,
    imageData,
    pixels: imageData.data,
    width,
    height,
  };
}

export function setPixel(
  renderer,
  x,
  y,
  red,
  green,
  blue,
  alpha,
) {
  if (
    x < 0 ||
    x >= renderer.width ||
    y < 0 ||
    y >= renderer.height
  ) {
    return;
  }

  const offset = (y * renderer.width + x) * 4;

  renderer.pixels[offset] = red;
  renderer.pixels[offset + 1] = green;
  renderer.pixels[offset + 2] = blue;
  renderer.pixels[offset + 3] = alpha;
}

export function render(renderer) {
  renderer.context.putImageData(renderer.imageData, 0, 0);
}
