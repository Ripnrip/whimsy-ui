// WebGPU stable-fluids field. The grid is y-down, matching CSS pixels,
// so pointer splats are uploaded without a flip. WebGL2 flips instead.

const MAX_SPLATS = 16;

const WGSL = /* wgsl */ `
struct Params {
  simSize: vec2f,
  viewSize: vec2f,
  advectDt: f32,
  decay: f32,
  confinement: f32,
  splatCount: f32,
  mode: f32,
  maxAbs: f32,
  nonNegative: f32,
  gain: f32,
  glitch: f32,
  time: f32,
  colorCount: f32,
  scan: f32,
  palette0: vec4f,
  palette1: vec4f,
  palette2: vec4f,
}

struct Splat {
  pos: vec2f,
  vel: vec2f,
  dye: vec2f,
  radius: f32,
  pad: f32,
}

struct Splats {
  items: array<Splat, 16>,
}

@group(0) @binding(0) var fieldTex: texture_2d<f32>;
@group(0) @binding(1) var velTex: texture_2d<f32>;
@group(0) @binding(2) var extraTex: texture_2d<f32>;
@group(0) @binding(3) var<uniform> u: Params;
@group(0) @binding(4) var<uniform> splats: Splats;

struct VSOut {
  @builtin(position) pos: vec4f,
}

@vertex
fn vs(@builtin(vertex_index) i: u32) -> VSOut {
  var positions = array<vec2f, 3>(
    vec2f(-1.0, -1.0),
    vec2f(3.0, -1.0),
    vec2f(-1.0, 3.0)
  );
  var out: VSOut;
  out.pos = vec4f(positions[i], 0.0, 1.0);
  return out;
}

fn load2(tex: texture_2d<f32>, c: vec2i, size: vec2i) -> vec2f {
  let cc = clamp(c, vec2i(0), size - vec2i(1));
  return textureLoad(tex, cc, 0).xy;
}

fn bilinear(tex: texture_2d<f32>, cell: vec2f, size: vec2f) -> vec2f {
  let p = clamp(cell, vec2f(0.0), size - vec2f(1.0));
  let base = floor(p);
  let f = p - base;
  let ip = vec2i(base);
  let s = vec2i(size);
  let c00 = load2(tex, ip, s);
  let c10 = load2(tex, ip + vec2i(1, 0), s);
  let c01 = load2(tex, ip + vec2i(0, 1), s);
  let c11 = load2(tex, ip + vec2i(1, 1), s);
  return mix(mix(c00, c10, f.x), mix(c01, c11, f.x), f.y);
}

fn bayerValue(x: i32, y: i32) -> i32 {
  var v: i32 = 0;
  var xc: i32 = x & 7;
  var yc: i32 = y & 7;
  var size: i32 = 8;
  var mult: i32 = 1;
  for (var i = 0; i < 3; i++) {
    size = size >> 1;
    let xb = select(0i, 1i, xc >= size);
    let yb = select(0i, 1i, yc >= size);
    let code = select(select(3i, 1i, xb == 1), select(0i, 2i, xb == 1), yb == 0);
    v = v + code * mult;
    mult = mult * 4;
    xc = xc - xb * size;
    yc = yc - yb * size;
  }
  return v;
}

fn curlAt(c: vec2i) -> f32 {
  let s = vec2i(u.simSize);
  let vL = load2(velTex, c - vec2i(1, 0), s).y;
  let vR = load2(velTex, c + vec2i(1, 0), s).y;
  let uB = load2(velTex, c - vec2i(0, 1), s).x;
  let uT = load2(velTex, c + vec2i(0, 1), s).x;
  return 0.5 * ((vR - vL) - (uT - uB));
}

fn hash11(pIn: f32) -> f32 {
  var p = fract(pIn * 0.1031);
  p = p * (p + 33.33);
  p = p * (p + p);
  return fract(p);
}

fn tonemap(eIn: f32) -> f32 {
  let e = max(eIn, 0.0) * u.gain;
  return e / (1.0 + e);
}

@fragment
fn fsSplat(in: VSOut) -> @location(0) vec4f {
  let size = u.simSize;
  let cell = in.pos.xy - vec2f(0.5);
  var acc = textureLoad(fieldTex, vec2i(in.pos.xy), 0).xy;
  let shortSide = min(size.x, size.y);
  for (var i = 0u; i < 16u; i++) {
    if (f32(i) >= u.splatCount) { break; }
    let sp = splats.items[i];
    let center = sp.pos * (size - vec2f(1.0));
    let rad = max(sp.radius * shortSide, 0.75);
    let d = cell - center;
    let w = exp(-dot(d, d) / (rad * rad));
    if (u.mode < 0.5) { acc = acc + sp.vel * w; }
    else { acc = acc + sp.dye * w; }
  }
  return vec4f(acc, 0.0, 1.0);
}

@fragment
fn fsAdvect(in: VSOut) -> @location(0) vec4f {
  let size = u.simSize;
  let cell = in.pos.xy - vec2f(0.5);
  let vel = textureLoad(velTex, vec2i(in.pos.xy), 0).xy;
  var value = bilinear(fieldTex, cell - vel * u.advectDt, size) * u.decay;
  if (u.nonNegative > 0.5) { value = clamp(value, vec2f(0.0), vec2f(u.maxAbs)); }
  else { value = clamp(value, vec2f(-u.maxAbs), vec2f(u.maxAbs)); }
  return vec4f(value, 0.0, 1.0);
}

@fragment
fn fsDiv(in: VSOut) -> @location(0) vec4f {
  let c = vec2i(in.pos.xy);
  let s = vec2i(u.simSize);
  let uL = load2(velTex, c - vec2i(1, 0), s).x;
  let uR = load2(velTex, c + vec2i(1, 0), s).x;
  let vB = load2(velTex, c - vec2i(0, 1), s).y;
  let vT = load2(velTex, c + vec2i(0, 1), s).y;
  return vec4f(0.5 * (uR - uL + vT - vB), 0.0, 0.0, 1.0);
}

@fragment
fn fsJacobi(in: VSOut) -> @location(0) vec4f {
  let c = vec2i(in.pos.xy);
  let s = vec2i(u.simSize);
  let L = load2(fieldTex, c - vec2i(1, 0), s).x;
  let R = load2(fieldTex, c + vec2i(1, 0), s).x;
  let B = load2(fieldTex, c - vec2i(0, 1), s).x;
  let T = load2(fieldTex, c + vec2i(0, 1), s).x;
  let div = load2(extraTex, c, s).x;
  return vec4f((L + R + B + T - div) * 0.25, 0.0, 0.0, 1.0);
}

@fragment
fn fsGrad(in: VSOut) -> @location(0) vec4f {
  let c = vec2i(in.pos.xy);
  let size = u.simSize;
  let s = vec2i(size);
  let L = load2(fieldTex, c - vec2i(1, 0), s).x;
  let R = load2(fieldTex, c + vec2i(1, 0), s).x;
  let B = load2(fieldTex, c - vec2i(0, 1), s).x;
  let T = load2(fieldTex, c + vec2i(0, 1), s).x;
  var vel = textureLoad(velTex, c, 0).xy - 0.5 * vec2f(R - L, T - B);
  let uv = (vec2f(c) + vec2f(0.5)) / size;
  let edge = smoothstep(0.0, 0.02, uv.x) * smoothstep(0.0, 0.02, uv.y)
    * smoothstep(0.0, 0.02, 1.0 - uv.x) * smoothstep(0.0, 0.02, 1.0 - uv.y);
  vel = clamp(vel * edge, vec2f(-180.0), vec2f(180.0));
  return vec4f(vel, 0.0, 1.0);
}

@fragment
fn fsVort(in: VSOut) -> @location(0) vec4f {
  let c = vec2i(in.pos.xy);
  let curl = curlAt(c);
  let eta = 0.5 * vec2f(
    abs(curlAt(c + vec2i(1, 0))) - abs(curlAt(c - vec2i(1, 0))),
    abs(curlAt(c + vec2i(0, 1))) - abs(curlAt(c - vec2i(0, 1)))
  );
  let mag = length(eta) + 1e-5;
  let vel = textureLoad(velTex, c, 0).xy + u.confinement * u.advectDt * vec2f(eta.y, -eta.x) * curl / mag;
  return vec4f(clamp(vel, vec2f(-180.0), vec2f(180.0)), 0.0, 1.0);
}

@fragment
fn fsDisplay(in: VSOut) -> @location(0) vec4f {
  var cell = in.pos.xy - vec2f(0.5);
  if (u.glitch > 0.001) {
    let band = floor(in.pos.y / 18.0);
    let tick = floor(u.time * 6.0);
    let h = hash11(band * 0.73 + tick * 1.7);
    if (h > 0.92) {
      cell.x = cell.x + (hash11(band * 4.2 + tick) - 0.5) * 22.0 * u.glitch;
      let tear = hash11(band + tick * 2.1);
      if (tear > 0.7) {
        cell.y = cell.y + (tear - 0.5) * 6.0 * u.glitch;
      }
    }
  }
  let dyeCell = cell * (u.simSize / u.viewSize);
  let dye = bilinear(fieldTex, dyeCell, u.simSize);
  let x = i32(in.pos.x);
  let y = i32(in.pos.y);
  let thresh = (f32(bayerValue(x, y)) + 0.5) / 64.0;
  var col = u.palette0.rgb;
  if (u.colorCount < 2.5) {
    if (tonemap(dye.x + dye.y) >= thresh) { col = u.palette1.rgb; }
  } else {
    let rOn = tonemap(dye.x) >= thresh;
    let gOn = tonemap(dye.y) >= thresh;
    if (rOn && gOn) {
      let share = dye.y / (dye.x + dye.y + 1e-4);
      let mixT = (f32(bayerValue(x + 3, y + 5)) + 0.5) / 64.0;
      col = select(u.palette1.rgb, u.palette2.rgb, share >= mixT);
    } else if (rOn) {
      col = u.palette1.rgb;
    } else if (gOn) {
      col = u.palette2.rgb;
    }
  }
  if (u.scan > 0.5 && (y - 3 * (y / 3)) == 2) { col = u.palette0.rgb; }
  return vec4f(col, 1.0);
}
`;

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

async function shaderModule(device, code) {
  const module = device.createShaderModule({ code });
  const info = await module.getCompilationInfo();
  const errors = info.messages.filter((message) => message.type === "error");
  if (errors.length) {
    throw new Error(errors.map((message) => message.message).join("\n"));
  }
  return module;
}

export async function createGPU(canvas) {
  if (!navigator.gpu) throw new Error("WebGPU is not available.");
  const adapter = await Promise.race([
    navigator.gpu.requestAdapter(),
    new Promise((_, reject) => {
      setTimeout(() => reject(new Error("WebGPU adapter request timed out")), 2500);
    }),
  ]);
  if (!adapter) throw new Error("No WebGPU adapter.");
  const device = await adapter.requestDevice();
  device.addEventListener("uncapturederror", (event) => {
    console.error(`WebGPU: ${event.error?.message || event.error}`);
  });
  const module = await shaderModule(device, WGSL);
  const format = navigator.gpu.getPreferredCanvasFormat();
  const context = canvas.getContext("webgpu");
  if (!context) throw new Error("Could not create a WebGPU canvas context.");
  context.configure({ device, format, alphaMode: "opaque" });

  const bindGroupLayout = device.createBindGroupLayout({
    entries: [
      { binding: 0, visibility: GPUShaderStage.FRAGMENT, texture: { sampleType: "float" } },
      { binding: 1, visibility: GPUShaderStage.FRAGMENT, texture: { sampleType: "float" } },
      { binding: 2, visibility: GPUShaderStage.FRAGMENT, texture: { sampleType: "float" } },
      { binding: 3, visibility: GPUShaderStage.FRAGMENT, buffer: { type: "uniform" } },
      { binding: 4, visibility: GPUShaderStage.FRAGMENT, buffer: { type: "uniform" } },
    ],
  });
  const layout = device.createPipelineLayout({ bindGroupLayouts: [bindGroupLayout] });
  const simFormat = "rgba16float";
  async function pipeline(entry, targetFormat) {
    return device.createRenderPipelineAsync({
      layout,
      vertex: { module, entryPoint: "vs" },
      fragment: { module, entryPoint: entry, targets: [{ format: targetFormat }] },
      primitive: { topology: "triangle-list" },
    });
  }
  const pipelines = {
    splat: await pipeline("fsSplat", simFormat),
    advect: await pipeline("fsAdvect", simFormat),
    divergence: await pipeline("fsDiv", simFormat),
    jacobi: await pipeline("fsJacobi", simFormat),
    gradient: await pipeline("fsGrad", simFormat),
    vorticity: await pipeline("fsVort", simFormat),
    display: await pipeline("fsDisplay", format),
  };

  const paramsData = new Float32Array(32);
  const paramsBuf = device.createBuffer({
    size: paramsData.byteLength,
    usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST,
  });
  const splatData = new Float32Array(MAX_SPLATS * 8);
  const splatBuf = device.createBuffer({
    size: splatData.byteLength,
    usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST,
  });

  const state = {
    simW: 0,
    simH: 0,
    viewW: 0,
    viewH: 0,
    vel: null,
    dye: null,
    pressure: null,
    div: null,
    dummy: device.createTexture({
      size: [1, 1],
      format: simFormat,
      usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.RENDER_ATTACHMENT,
    }),
  };

  function makeTex(w, h) {
    return device.createTexture({
      size: [w, h],
      format: simFormat,
      usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.RENDER_ATTACHMENT,
    });
  }

  function destroyTex(tex) {
    if (tex) tex.destroy();
  }

  function clearTex(tex) {
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginRenderPass({
      colorAttachments: [{
        view: tex.createView(),
        loadOp: "clear",
        storeOp: "store",
        clearValue: { r: 0, g: 0, b: 0, a: 0 },
      }],
    });
    pass.end();
    device.queue.submit([encoder.finish()]);
  }

  function alloc(simW, simH) {
    for (const pair of [state.vel, state.dye, state.pressure]) {
      if (!pair) continue;
      destroyTex(pair.read);
      destroyTex(pair.write);
    }
    destroyTex(state.div);
    const pair = () => {
      const read = makeTex(simW, simH);
      const write = makeTex(simW, simH);
      clearTex(read);
      clearTex(write);
      return { read, write };
    };
    state.vel = pair();
    state.dye = pair();
    state.pressure = pair();
    state.div = makeTex(simW, simH);
    clearTex(state.div);
    state.simW = simW;
    state.simH = simH;
  }

  function writeParams(extra) {
    paramsData.fill(0);
    paramsData[0] = state.simW;
    paramsData[1] = state.simH;
    paramsData[2] = state.viewW;
    paramsData[3] = state.viewH;
    paramsData[4] = extra.advectDt || 0;
    paramsData[5] = extra.decay ?? 1;
    paramsData[6] = extra.confinement || 0;
    paramsData[7] = extra.splatCount || 0;
    paramsData[8] = extra.mode || 0;
    paramsData[9] = extra.maxAbs ?? 1;
    paramsData[10] = extra.nonNegative || 0;
    paramsData[11] = extra.gain ?? 1;
    paramsData[12] = extra.glitch || 0;
    paramsData[13] = extra.time || 0;
    paramsData[14] = extra.colorCount || 3;
    paramsData[15] = extra.scan ?? 1;
    const colors = extra.colors || [[0, 0, 0], [1, 0, 1], [0, 1, 1]];
    for (let i = 0; i < 3; i += 1) {
      const color = colors[Math.min(i, colors.length - 1)];
      paramsData[16 + i * 4] = color[0];
      paramsData[17 + i * 4] = color[1];
      paramsData[18 + i * 4] = color[2];
      paramsData[19 + i * 4] = 1;
    }
    device.queue.writeBuffer(paramsBuf, 0, paramsData);
  }

  function run(pipeline, dest, field, vel, extra, extraParams) {
    writeParams(extraParams);
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginRenderPass({
      colorAttachments: [{
        view: dest.createView(),
        loadOp: "clear",
        storeOp: "store",
        clearValue: { r: 0, g: 0, b: 0, a: 1 },
      }],
    });
    const bind = device.createBindGroup({
      layout: bindGroupLayout,
      entries: [
        { binding: 0, resource: (field || state.dummy).createView() },
        { binding: 1, resource: (vel || state.dummy).createView() },
        { binding: 2, resource: (extra || state.dummy).createView() },
        { binding: 3, resource: { buffer: paramsBuf } },
        { binding: 4, resource: { buffer: splatBuf } },
      ],
    });
    pass.setPipeline(pipeline);
    pass.setBindGroup(0, bind);
    pass.draw(3);
    pass.end();
    device.queue.submit([encoder.finish()]);
  }

  function swap(pair) {
    const tmp = pair.read;
    pair.read = pair.write;
    pair.write = tmp;
  }

  function uploadSplats(batch) {
    splatData.fill(0);
    for (let i = 0; i < batch.length; i += 1) {
      const s = batch[i];
      const o = i * 8;
      splatData[o] = s.x;
      splatData[o + 1] = s.y;
      splatData[o + 2] = s.vx || 0;
      splatData[o + 3] = s.vy || 0;
      splatData[o + 4] = s.dyeR || 0;
      splatData[o + 5] = s.dyeG || 0;
      splatData[o + 6] = s.radius || 0.05;
    }
    device.queue.writeBuffer(splatBuf, 0, splatData);
  }

  function splat(pair, mode, splats) {
    for (let offset = 0; offset < splats.length; offset += MAX_SPLATS) {
      const batch = splats.slice(offset, offset + MAX_SPLATS);
      uploadSplats(batch);
      run(pipelines.splat, pair.write, pair.read, state.dummy, state.dummy, {
        mode,
        splatCount: batch.length,
      });
      swap(pair);
    }
  }

  const api = {
    name: "webgpu",
    simSize() {
      return { w: state.simW, h: state.simH };
    },
    resize(cssW, cssH, dpr) {
      const viewW = Math.max(1, Math.round(cssW * dpr));
      const viewH = Math.max(1, Math.round(cssH * dpr));
      canvas.width = viewW;
      canvas.height = viewH;
      context.configure({ device, format, alphaMode: "opaque" });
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
      run(pipelines.advect, state.vel.write, state.vel.read, state.vel.read, state.dummy, {
        advectDt,
        decay: velDecay,
        maxAbs: 180,
        nonNegative: 0,
      });
      swap(state.vel);
      if (opts.confinement > 0) {
        run(pipelines.vorticity, state.vel.write, state.dummy, state.vel.read, state.dummy, {
          advectDt,
          confinement: opts.confinement,
        });
        swap(state.vel);
      }
      run(pipelines.divergence, state.div, state.dummy, state.vel.read, state.dummy, {});
      clearTex(state.pressure.read);
      clearTex(state.pressure.write);
      const iterations = Math.max(1, opts.pressureIterations | 0);
      for (let i = 0; i < iterations; i += 1) {
        run(pipelines.jacobi, state.pressure.write, state.pressure.read, state.dummy, state.div, {});
        swap(state.pressure);
      }
      run(pipelines.gradient, state.vel.write, state.pressure.read, state.vel.read, state.dummy, {});
      swap(state.vel);
      run(pipelines.advect, state.dye.write, state.dye.read, state.vel.read, state.dummy, {
        advectDt,
        decay: dyeDecay,
        maxAbs: 3,
        nonNegative: 1,
      });
      swap(state.dye);
    },
    draw(opts) {
      const colors = opts.colors;
      const encoder = device.createCommandEncoder();
      writeParams({
        colors,
        colorCount: colors.length,
        glitch: opts.glitch || 0,
        time: opts.time || 0,
        gain: opts.gain || 1,
        scan: opts.scan ?? 1,
      });
      const pass = encoder.beginRenderPass({
        colorAttachments: [{
          view: context.getCurrentTexture().createView(),
          loadOp: "clear",
          storeOp: "store",
          clearValue: { r: 0, g: 0, b: 0, a: 1 },
        }],
      });
      const bind = device.createBindGroup({
        layout: bindGroupLayout,
        entries: [
          { binding: 0, resource: state.dye.read.createView() },
          { binding: 1, resource: state.dummy.createView() },
          { binding: 2, resource: state.dummy.createView() },
          { binding: 3, resource: { buffer: paramsBuf } },
          { binding: 4, resource: { buffer: splatBuf } },
        ],
      });
      pass.setPipeline(pipelines.display);
      pass.setBindGroup(0, bind);
      pass.draw(3);
      pass.end();
      device.queue.submit([encoder.finish()]);
    },
  };

  device.pushErrorScope("validation");
  api.resize(64, 48, 1);
  api.step({
    splats: [{ x: 0.4, y: 0.35, vx: 12, vy: -8, dyeR: 0.8, dyeG: 0.3, radius: 0.1 }],
    advectDt: 1 / 60,
    decayDt: 1 / 60,
    confinement: 6,
    pressureIterations: 4,
    velDissipation: 0.2,
    dyeDissipation: 0.2,
  });
  api.draw({
    colors: [[0, 0, 0], [1, 0, 0.8], [0.2, 1, 0.9]],
    glitch: 0,
    time: 0,
    gain: 1.6,
    scan: 1,
  });
  let err = null;
  try {
    err = await device.popErrorScope();
  } catch (error) {
    throw new Error(`self-test pop: ${error.message}`);
  }
  if (err) throw new Error(`self-test: ${err.message}`);
  return api;
}
