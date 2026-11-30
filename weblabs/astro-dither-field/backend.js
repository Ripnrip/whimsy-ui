import { createGL } from "./renderer-gl.js";
import { createGPU } from "./renderer-gpu.js";

export async function createBackend(canvas, prefer) {
  let surface = canvas;
  if (prefer !== "webgl2" && typeof navigator !== "undefined" && navigator.gpu) {
    try {
      const renderer = await createGPU(surface);
      return { renderer, canvas: surface };
    } catch (error) {
      console.warn("WebGPU field unavailable, using WebGL2.", error);
      if (surface.getContext("webgpu")) {
        const fresh = surface.cloneNode(false);
        surface.replaceWith(fresh);
        surface = fresh;
      }
    }
  }
  return { renderer: createGL(surface), canvas: surface };
}
