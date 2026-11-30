import { createAudio } from "./audio.js";
import { createBackend } from "./backend.js";
import { PALETTES, cssColor } from "./dither.js";

const VEL_DISSIPATION = 0.14;
const DYE_DISSIPATION = 0.48;
const CONFINEMENT = 22;
const PRESSURE_ITERATIONS = 18;

const params = new URLSearchParams(location.search);
const captureMode = params.has("capture");
const prefer = params.get("backend");
const motionQuery = window.matchMedia("(prefers-reduced-motion: reduce)");

const audio = createAudio();
let canvas = document.getElementById("field");
let renderer = null;
let reduce = motionQuery.matches || params.get("reduced") === "1";
let paletteIndex = 0;
let entered = false;
let entering = false;
let clock = 0;
let audioClock = 0;
let reduceAcc = 0;
let currentBands = { low: 0, mid: 0, high: 0 };

const gate = document.getElementById("gate");
const hud = document.getElementById("hud");
const live = document.getElementById("live");
const hint = document.getElementById("hint");
const paletteBtn = document.getElementById("palette-btn");
const toneBtn = document.getElementById("enter-tone");
const micBtn = document.getElementById("enter-mic");

const pointer = {
  down: false,
  id: null,
  x: 0.5,
  y: 0.5,
  lx: 0.5,
  ly: 0.5,
  hold: 0,
};

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

function smooth(hold) {
  const t = clamp((hold - 0.05) / 0.45, 0, 1);
  return t * t * (3 - 2 * t);
}

function uvFromEvent(event) {
  const rect = canvas.getBoundingClientRect();
  return {
    x: clamp((event.clientX - rect.left) / rect.width, 0, 1),
    y: clamp((event.clientY - rect.top) / rect.height, 0, 1),
  };
}

function seedSplats() {
  const splats = [];
  for (let i = 0; i < 18; i += 1) {
    const angle = (i / 18) * Math.PI * 2;
    const ring = 0.11 + (i % 3) * 0.055;
    const tangent = angle + Math.PI / 2;
    splats.push({
      x: 0.5 + Math.cos(angle) * ring * 0.92,
      y: 0.46 + Math.sin(angle) * ring,
      vx: Math.cos(tangent) * 52,
      vy: Math.sin(tangent) * 44,
      dyeR: 0.22 + 0.28 * (0.5 + 0.5 * Math.sin(angle * 3)),
      dyeG: 0.16 + 0.32 * (0.5 + 0.5 * Math.cos(angle * 2)),
      radius: 0.068,
    });
  }
  splats.push({
    x: 0.62,
    y: 0.58,
    vx: -28,
    vy: 18,
    dyeR: 0.28,
    dyeG: 0.55,
    radius: 0.09,
  });
  splats.push({
    x: 0.42,
    y: 0.4,
    vx: 10,
    vy: -6,
    dyeR: 0.7,
    dyeG: 0.34,
    radius: 0.1,
  });
  return splats;
}

function ambient(time) {
  const angle = time * 0.31;
  return [{
    x: 0.5 + Math.cos(angle) * 0.04,
    y: 0.46 + Math.sin(angle) * 0.035,
    vx: Math.cos(angle + Math.PI / 2) * 18,
    vy: Math.sin(angle + Math.PI / 2) * 16,
    dyeR: 0.04,
    dyeG: 0.025,
    radius: 0.16,
  }];
}

function audioSplats(bands, time) {
  if (reduce) {
    return [{
      x: 0.5,
      y: 0.46,
      vx: 0,
      vy: 0,
      dyeR: bands.low * 0.16,
      dyeG: bands.high * 0.1,
      radius: 0.16,
    }];
  }
  const angle = time * 0.47;
  const x = 0.5 + Math.cos(angle) * 0.22;
  const y = 0.48 + Math.sin(angle * 1.17) * 0.18;
  return [
    {
      x,
      y,
      vx: Math.cos(angle + 1.57) * (14 + bands.mid * 74),
      vy: Math.sin(angle + 1.57) * (14 + bands.mid * 74),
      dyeR: 0.14 + bands.low * 1.2,
      dyeG: 0.06 + bands.high * 0.9,
      radius: 0.055 + bands.low * 0.1,
    },
    {
      x: 1 - x,
      y: clamp(1 - y, 0.08, 0.92),
      vx: Math.sin(angle) * bands.mid * 40,
      vy: -Math.cos(angle) * bands.mid * 40,
      dyeR: bands.high * 0.5,
      dyeG: bands.low * 0.75,
      radius: 0.045 + bands.mid * 0.05,
    },
  ];
}

function stepOptions(dt, splats, confinement) {
  return {
    splats,
    advectDt: dt,
    decayDt: dt,
    confinement,
    pressureIterations: PRESSURE_ITERATIONS,
    velDissipation: VEL_DISSIPATION,
    dyeDissipation: DYE_DISSIPATION,
  };
}

function warmup() {
  const dt = 1 / 60;
  const steps = reduce ? 8 : 64;
  renderer.step(stepOptions(dt, seedSplats(), reduce ? 0 : CONFINEMENT));
  for (let i = 0; i < steps; i += 1) {
    renderer.step(stepOptions(dt, reduce ? [] : ambient(i * dt), reduce ? 0 : CONFINEMENT));
  }
}

function paint() {
  const palette = PALETTES[paletteIndex];
  renderer.draw({
    colors: palette.colors,
    glitch: reduce ? 0 : Math.min(1.15, 0.8 + currentBands.high * 0.55),
    time: clock,
    gain: 1.55 + (entered ? currentBands.low * 0.95 : 0),
    scan: 1,
  });
}

function frame(dt, extra = {}) {
  const step = clamp(dt, 0, 0.05);
  if (extra.bands) currentBands = extra.bands;
  else if (entered) currentBands = audio.bands(audioClock, captureMode);
  else currentBands = { low: 0, mid: 0, high: 0 };

  if (reduce && !extra.force) {
    reduceAcc += step;
    if (reduceAcc < 0.7) {
      paint();
      return;
    }
    reduceAcc = 0;
  }

  const simDt = reduce ? 0.045 : step;
  clock += simDt;
  if (entered) {
    audioClock += simDt;
    if (!captureMode) audio.follow(audioClock);
  }

  const splats = [];
  if (!reduce) splats.push(...ambient(clock));
  if (entered) splats.push(...audioSplats(currentBands, audioClock));

  let boost = 1;
  if (pointer.down) {
    pointer.hold += simDt;
    boost = reduce ? 1 : 1 + 1.8 * smooth(pointer.hold);
    const moved = Math.hypot(pointer.x - pointer.lx, pointer.y - pointer.ly) > 0.0008;
    const { w, h } = renderer.simSize();
    const denom = Math.max(simDt, 1 / 120);
    if (moved) {
      const scale = reduce ? 0.15 : 1;
      splats.push({
        x: pointer.x,
        y: pointer.y,
        vx: clamp(((pointer.x - pointer.lx) * w) / denom, -140, 140) * scale,
        vy: clamp(((pointer.y - pointer.ly) * h) / denom, -140, 140) * scale,
        dyeR: 0.72 + currentBands.low * 0.4,
        dyeG: 0.38 + currentBands.high * 0.35,
        radius: 0.05,
      });
    } else if (!reduce) {
      const angle = pointer.hold * 2.6;
      splats.push({
        x: pointer.x,
        y: pointer.y,
        vx: Math.cos(angle) * 24 * boost,
        vy: Math.sin(angle) * 24 * boost,
        dyeR: 0.22,
        dyeG: 0.12,
        radius: 0.055,
      });
    }
    pointer.lx = pointer.x;
    pointer.ly = pointer.y;
  } else {
    pointer.hold = Math.max(0, pointer.hold - simDt * 1.6);
  }

  document.body.classList.toggle("is-holding", pointer.down && !reduce && pointer.hold > 0.08);
  const advectDt = Math.min(0.08, simDt * boost);
  renderer.step({
    ...stepOptions(simDt, splats, reduce ? 0 : CONFINEMENT),
    advectDt,
  });
  paint();
}

function applyPalette() {
  const palette = PALETTES[paletteIndex];
  const root = document.documentElement;
  root.style.setProperty("--neon", cssColor(palette.colors[1]));
  const alt = palette.colors[Math.min(2, palette.colors.length - 1)];
  root.style.setProperty("--neon-2", cssColor(alt));
  const count = palette.colors.length === 2 ? "two colors" : "three colors";
  paletteBtn.textContent = `Palette: ${palette.label}`;
  paletteBtn.setAttribute("aria-label", `Palette: ${palette.label}, ${count}. Activate to swap.`);
}

function setPalette(index) {
  const next = ((index % PALETTES.length) + PALETTES.length) % PALETTES.length;
  const changed = next !== paletteIndex;
  paletteIndex = next;
  applyPalette();
  if (renderer) paint();
  if (changed && entered) live.textContent = `Palette: ${PALETTES[paletteIndex].label}.`;
}

function writeHint() {
  hint.textContent = reduce
    ? "Reduced motion. The frame updates slowly, with no glitch."
    : "Drag to stir. Hold to rush. P swaps palette.";
}

function viewSize() {
  return {
    w: canvas.clientWidth || window.innerWidth,
    h: canvas.clientHeight || window.innerHeight,
    dpr: Math.min(2, window.devicePixelRatio || 1),
  };
}

async function enter(kind, micPromise) {
  if (entered || entering) return;
  entering = true;
  let note = "";
  try {
    if (kind === "mic") await audio.startMic(micPromise);
    else await audio.startTone();
  } catch {
    note = "Microphone unavailable. Using the built-in tone.";
    try { await audio.startTone(); } catch { /* the score still drives the field */ }
  }
  entered = true;
  entering = false;
  audioClock = 0;
  gate.hidden = true;
  hud.hidden = false;
  if (!note) {
    note = audio.mode === "mic"
      ? "Microphone on. Drag to stir. Hold to rush the flow."
      : "Tone on. Drag to stir. Hold to rush the flow.";
  }
  if (reduce) note += " Reduced motion is on, so the frame holds and updates slowly.";
  live.textContent = note;
  writeHint();
  paletteBtn.focus();
  paint();
}

function bindInput() {
  window.addEventListener("pointerdown", (event) => {
    if (!entered) return;
    if (event.target.closest && event.target.closest("button, a")) return;
    pointer.down = true;
    pointer.id = event.pointerId;
    pointer.hold = 0;
    const uv = uvFromEvent(event);
    pointer.x = uv.x;
    pointer.y = uv.y;
    pointer.lx = uv.x;
    pointer.ly = uv.y;
    canvas.setPointerCapture?.(event.pointerId);
  });
  window.addEventListener("pointermove", (event) => {
    if (!pointer.down || event.pointerId !== pointer.id) return;
    const uv = uvFromEvent(event);
    pointer.x = uv.x;
    pointer.y = uv.y;
  });
  const release = (event) => {
    if (!pointer.down) return;
    if (event.pointerId != null && event.pointerId !== pointer.id) return;
    pointer.down = false;
    pointer.id = null;
    document.body.classList.remove("is-holding");
  };
  window.addEventListener("pointerup", release);
  window.addEventListener("pointercancel", release);
  canvas.addEventListener("contextmenu", (event) => event.preventDefault());

  toneBtn.addEventListener("click", () => { void enter("tone"); });
  micBtn.addEventListener("click", () => {
    const pending = audio.requestMic();
    void enter("mic", pending);
  });
  paletteBtn.addEventListener("click", () => setPalette(paletteIndex + 1));

  window.addEventListener("keydown", (event) => {
    const key = event.key.toLowerCase();
    if (key === "p") {
      event.preventDefault();
      setPalette(paletteIndex + 1);
      return;
    }
    if (key === "1" || key === "2" || key === "3") {
      setPalette(Number(key) - 1);
      return;
    }
    const onButton = event.target instanceof HTMLButtonElement;
    if (onButton && (event.key === "Enter" || event.key === " ")) return;
    if (!entered && (event.key === "Enter" || event.key === " ")) {
      event.preventDefault();
      void enter("tone");
    } else if (!entered && key === "m") {
      event.preventDefault();
      const pending = audio.requestMic();
      void enter("mic", pending);
    }
  });

  gate.addEventListener("keydown", (event) => {
    if (event.key !== "Tab" || gate.hidden) return;
    const items = [...gate.querySelectorAll("button:not(:disabled)")];
    if (!items.length) return;
    const first = items[0];
    const last = items[items.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  });
}

function fit(rebuild) {
  const size = viewSize();
  const rebuilt = renderer.resize(size.w, size.h, size.dpr);
  if (rebuilt && rebuild) warmup();
  paint();
}

async function boot() {
  const created = await createBackend(canvas, prefer);
  canvas = created.canvas;
  renderer = created.renderer;
  document.getElementById("backend").textContent = renderer.name;
  applyPalette();
  writeHint();
  fit(false);
  warmup();
  paint();
  bindInput();
  motionQuery.addEventListener("change", () => {
    reduce = motionQuery.matches || params.get("reduced") === "1";
    writeHint();
    paint();
  });
  const observer = new ResizeObserver(() => fit(true));
  observer.observe(document.documentElement);
  window.__lab = {
    get backend() { return renderer.name; },
    get reduced() { return reduce; },
    get entered() { return entered; },
    get palette() { return paletteIndex; },
    get audio() { return audio.mode; },
    frame(dt, extra) { frame(dt ?? 1 / 60, extra || {}); },
    setPalette(index) { setPalette(index); },
  };
  window.__ready = true;
  toneBtn.focus();
  if (!captureMode) {
    let last = performance.now();
    const loop = (now) => {
      const dt = Math.min(0.05, (now - last) / 1000) || 1 / 60;
      last = now;
      frame(dt);
      requestAnimationFrame(loop);
    };
    requestAnimationFrame(loop);
  }
}

boot().catch((error) => {
  const lede = document.getElementById("lede");
  lede.textContent = error?.message || "The fluid field could not start.";
  toneBtn.disabled = true;
  micBtn.disabled = true;
  window.__lab = { error: String(error?.message || error) };
  window.__ready = true;
});
