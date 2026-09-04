export function startAnimationLoop(callback) {
  let previous = performance.now();

  function frame(now) {
    const deltaMilliseconds = now - previous;
    previous = now;

    callback(deltaMilliseconds);
    requestAnimationFrame(frame);
  }

  requestAnimationFrame(frame);
}
