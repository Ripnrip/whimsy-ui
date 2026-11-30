// WebGL2 stable-fluids field. Velocity is cells/second in GL y-up space.
// Pointer splats arrive in CSS space (y down) and are flipped here.

import { ADVECT, DISPLAY, DIVERGENCE, GRADIENT, JACOBI, SPLAT, VERT, VORTICITY } from "./shaders.js";

const MAX_SPLATS = 16;

function compile(gl, type, source) {
  const shader = gl.createShader(type);
  gl.shaderSource(shader, source);
  gl.compileShader(shader);
  if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
    const log = gl.getShaderInfoLog(shader) || "shader compile failed";
    gl.deleteShader(shader);
    throw new Error(log);
  }
  return shader;
}

function link(gl, fragment) {
  const program = gl.createProgram();
  const vs = compile(gl, gl.VERTEX_SHADER, VERT);
  const fs = compile(gl, gl.FRAGMENT_SHADER, fragment);
  gl.attachShader(program, vs);
  gl.attachShader(program, fs);
  gl.linkProgram(program);
  gl.deleteShader(vs);
  gl.deleteShader(fs);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    throw new Error(gl.getProgramInfoLog(program) || "program link failed");
  }
  return program;
}

function locs(gl, program, names) {
  const out = {};
  for (const name of names) out[name] = gl.getUniformLocation(program, name);
  return out;
}

function makeTarget(gl, w, h) {
  const tex = gl.createTexture();
  gl.bindTexture(gl.TEXTURE_2D, tex);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA16F, w, h, 0, gl.RGBA, gl.HALF_FLOAT, null);
  const fb = gl.createFramebuffer();
  gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
  gl.drawBuffers([gl.COLOR_ATTACHMENT0]);
  const status = gl.checkFramebufferStatus(gl.FRAMEBUFFER);
  if (status !== gl.FRAMEBUFFER_COMPLETE) {
    throw new Error(`half-float framebuffer incomplete (${status})`);
  }
  gl.clearColor(0, 0, 0, 0);
  gl.clear(gl.COLOR_BUFFER_BIT);
  return { tex, fb, w, h };
}

function destroyTarget(gl, target) {
  if (!target) return;
  gl.deleteFramebuffer(target.fb);
  gl.deleteTexture(target.tex);
}

function simSizeFor(viewW, viewH) {
  const aspect = viewW / Math.max(1, viewH);
  const shortSide = 160;
  let w;
  let h;
  if (aspect >= 1) {
    h = shortSide;
    w = Math.max(48, Math.round(shortSide * aspect));
  } else {
    w = shortSide;
    h = Math.max(48, Math.round(shortSide / aspect));
  }
  const cap = 160000;
  if (w * h > cap) {
    const scale = Math.sqrt(cap / (w * h));
    w = Math.max(48, Math.round(w * scale));
    h = Math.max(48, Math.round(h * scale));
  }
  return { w, h };
}

export function createGL(canvas) {
  const gl = canvas.getContext("webgl2", {
    alpha: false,
    antialias: false,
    depth: false,
    stencil: false,
    premultipliedAlpha: false,
    preserveDrawingBuffer: true,
    powerPreference: "high-performance",
  });
  if (!gl) throw new Error("WebGL2 is not available.");
  if (!gl.getExtension("EXT_color_buffer_float")) {
    throw new Error("This browser cannot draw into half-float buffers.");
  }

  const vao = gl.createVertexArray();
  gl.bindVertexArray(vao);
  gl.disable(gl.DEPTH_TEST);
  gl.disable(gl.BLEND);

  const programs = {
    splat: link(gl, SPLAT),
    advect: link(gl, ADVECT),
    divergence: link(gl, DIVERGENCE),
    jacobi: link(gl, JACOBI),
    gradient: link(gl, GRADIENT),
    vorticity: link(gl, VORTICITY),
    display: link(gl, DISPLAY),
  };
  const loc = {
    splat: locs(gl, programs.splat, ["uField", "uSimSize", "uCount", "uMode", "uPosRad[0]", "uValue[0]"]),
    advect: locs(gl, programs.advect, ["uSrc", "uVel", "uSimSize", "uDt", "uDecay", "uMaxAbs", "uNonNegative"]),
    divergence: locs(gl, programs.divergence, ["uVel", "uSimSize"]),
    jacobi: locs(gl, programs.jacobi, ["uPressure", "uDiv", "uSimSize"]),
    gradient: locs(gl, programs.gradient, ["uVel", "uPressure", "uSimSize"]),
    vorticity: locs(gl, programs.vorticity, ["uVel", "uSimSize", "uDt", "uConfinement"]),
    display: locs(gl, programs.display, [
      "uDye", "uViewSize", "uSimSize", "uPalette", "uColorCount", "uGlitch", "uTime", "uGain", "uScan",
    ]),
  };

  const state = {
    simW: 0,
    simH: 0,
    viewW: 0,
    viewH: 0,
    vel: null,
    dye: null,
    pressure: null,
    div: null,
  };

  function bind(unit, tex) {
    gl.activeTexture(gl.TEXTURE0 + unit);
    gl.bindTexture(gl.TEXTURE_2D, tex);
  }

  function swap(pair) {
    const tmp = pair.read;
    pair.read = pair.write;
    pair.write = tmp;
  }

  function pass(program, target, width, height, setup) {
    gl.useProgram(program);
    gl.bindFramebuffer(gl.FRAMEBUFFER, target ? target.fb : null);
    gl.viewport(0, 0, width, height);
    setup();
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }

  function clearTarget(target) {
    gl.bindFramebuffer(gl.FRAMEBUFFER, target.fb);
    gl.viewport(0, 0, target.w, target.h);
    gl.clearColor(0, 0, 0, 0);
    gl.clear(gl.COLOR_BUFFER_BIT);
  }

  function alloc(simW, simH) {
    for (const pair of [state.vel, state.dye, state.pressure]) {
      if (!pair) continue;
      destroyTarget(gl, pair.read);
      destroyTarget(gl, pair.write);
    }
    destroyTarget(gl, state.div);
    const pair = () => ({ read: makeTarget(gl, simW, simH), write: makeTarget(gl, simW, simH) });
    state.vel = pair();
    state.dye = pair();
    state.pressure = pair();
    state.div = makeTarget(gl, simW, simH);
    state.simW = simW;
    state.simH = simH;
  }

  function splat(pair, mode, splats) {
    const pos = new Float32Array(MAX_SPLATS * 4);
    const val = new Float32Array(MAX_SPLATS * 4);
    for (let offset = 0; offset < splats.length; offset += MAX_SPLATS) {
      const count = Math.min(MAX_SPLATS, splats.length - offset);
      pos.fill(0);
      val.fill(0);
      for (let i = 0; i < count; i += 1) {
        const s = splats[offset + i];
        pos[i * 4] = s.x;
        pos[i * 4 + 1] = 1 - s.y;
        pos[i * 4 + 2] = s.radius;
        val[i * 4] = s.vx || 0;
        val[i * 4 + 1] = -(s.vy || 0);
        val[i * 4 + 2] = s.dyeR || 0;
        val[i * 4 + 3] = s.dyeG || 0;
      }
      pass(programs.splat, pair.write, state.simW, state.simH, () => {
        bind(0, pair.read.tex);
        gl.uniform1i(loc.splat.uField, 0);
        gl.uniform2f(loc.splat.uSimSize, state.simW, state.simH);
        gl.uniform1i(loc.splat.uCount, count);
        gl.uniform1i(loc.splat.uMode, mode);
        gl.uniform4fv(loc.splat["uPosRad[0]"], pos);
        gl.uniform4fv(loc.splat["uValue[0]"], val);
      });
      swap(pair);
    }
  }

  const api = {
    name: "webgl2",
    simSize() {
      return { w: state.simW, h: state.simH };
    },
    resize(cssW, cssH, dpr) {
      const viewW = Math.max(1, Math.round(cssW * dpr));
      const viewH = Math.max(1, Math.round(cssH * dpr));
      canvas.width = viewW;
      canvas.height = viewH;
      state.viewW = viewW;
      state.viewH = viewH;
      const next = simSizeFor(viewW, viewH);
      const rebuilt = next.w !== state.simW || next.h !== state.simH;
      if (rebuilt) alloc(next.w, next.h);
      return rebuilt;
    },
    step(opts) {
      const splats = opts.splats || [];
      if (splats.length) {
        splat(state.vel, 0, splats);
        splat(state.dye, 1, splats);
      }
      const advectDt = opts.advectDt;
      const velDecay = Math.exp(-(opts.velDissipation || 0) * opts.decayDt);
      const dyeDecay = Math.exp(-(opts.dyeDissipation || 0) * opts.decayDt);
      pass(programs.advect, state.vel.write, state.simW, state.simH, () => {
        bind(0, state.vel.read.tex);
        bind(1, state.vel.read.tex);
        gl.uniform1i(loc.advect.uSrc, 0);
        gl.uniform1i(loc.advect.uVel, 1);
        gl.uniform2f(loc.advect.uSimSize, state.simW, state.simH);
        gl.uniform1f(loc.advect.uDt, advectDt);
        gl.uniform1f(loc.advect.uDecay, velDecay);
        gl.uniform1f(loc.advect.uMaxAbs, 180);
        gl.uniform1f(loc.advect.uNonNegative, 0);
      });
      swap(state.vel);

      if (opts.confinement > 0) {
        pass(programs.vorticity, state.vel.write, state.simW, state.simH, () => {
          bind(0, state.vel.read.tex);
          gl.uniform1i(loc.vorticity.uVel, 0);
          gl.uniform2f(loc.vorticity.uSimSize, state.simW, state.simH);
          gl.uniform1f(loc.vorticity.uDt, advectDt);
          gl.uniform1f(loc.vorticity.uConfinement, opts.confinement);
        });
        swap(state.vel);
      }

      pass(programs.divergence, state.div, state.simW, state.simH, () => {
        bind(0, state.vel.read.tex);
        gl.uniform1i(loc.divergence.uVel, 0);
        gl.uniform2f(loc.divergence.uSimSize, state.simW, state.simH);
      });
      clearTarget(state.pressure.read);
      clearTarget(state.pressure.write);
      const iterations = Math.max(1, opts.pressureIterations | 0);
      for (let i = 0; i < iterations; i += 1) {
        pass(programs.jacobi, state.pressure.write, state.simW, state.simH, () => {
          bind(0, state.pressure.read.tex);
          bind(1, state.div.tex);
          gl.uniform1i(loc.jacobi.uPressure, 0);
          gl.uniform1i(loc.jacobi.uDiv, 1);
          gl.uniform2f(loc.jacobi.uSimSize, state.simW, state.simH);
        });
        swap(state.pressure);
      }
      pass(programs.gradient, state.vel.write, state.simW, state.simH, () => {
        bind(0, state.vel.read.tex);
        bind(1, state.pressure.read.tex);
        gl.uniform1i(loc.gradient.uVel, 0);
        gl.uniform1i(loc.gradient.uPressure, 1);
        gl.uniform2f(loc.gradient.uSimSize, state.simW, state.simH);
      });
      swap(state.vel);

      pass(programs.advect, state.dye.write, state.simW, state.simH, () => {
        bind(0, state.dye.read.tex);
        bind(1, state.vel.read.tex);
        gl.uniform1i(loc.advect.uSrc, 0);
        gl.uniform1i(loc.advect.uVel, 1);
        gl.uniform2f(loc.advect.uSimSize, state.simW, state.simH);
        gl.uniform1f(loc.advect.uDt, advectDt);
        gl.uniform1f(loc.advect.uDecay, dyeDecay);
        gl.uniform1f(loc.advect.uMaxAbs, 3);
        gl.uniform1f(loc.advect.uNonNegative, 1);
      });
      swap(state.dye);
    },
    draw(opts) {
      const colors = opts.colors;
      const flat = new Float32Array(9);
      for (let i = 0; i < 3; i += 1) {
        const color = colors[Math.min(i, colors.length - 1)];
        flat[i * 3] = color[0];
        flat[i * 3 + 1] = color[1];
        flat[i * 3 + 2] = color[2];
      }
      pass(programs.display, null, state.viewW, state.viewH, () => {
        bind(0, state.dye.read.tex);
        gl.uniform1i(loc.display.uDye, 0);
        gl.uniform2f(loc.display.uViewSize, state.viewW, state.viewH);
        gl.uniform2f(loc.display.uSimSize, state.simW, state.simH);
        gl.uniform3fv(loc.display.uPalette, flat);
        gl.uniform1f(loc.display.uColorCount, colors.length);
        gl.uniform1f(loc.display.uGlitch, opts.glitch || 0);
        gl.uniform1f(loc.display.uTime, opts.time || 0);
        gl.uniform1f(loc.display.uGain, opts.gain || 1);
        gl.uniform1f(loc.display.uScan, opts.scan ?? 1);
      });
    },
  };

  return api;
}
