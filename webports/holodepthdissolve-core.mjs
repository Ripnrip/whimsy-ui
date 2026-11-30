// Port of HoloDepthDissolveCore. Constants match HoloDepthTuning.swift.
// The golden trace matches Tests/HoloDepthCoreTests/Fixtures/golden-trace.txt.

const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / TWO_PI;
const MASK64 = (1n << 64n) - 1n;

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  cardWidth: 300,
  cardHeight: 420,
  cardX: 45,
  cardY: 188,
  cardCorner: 22,
  wordmark: "HOLO",
  caption: "DEPTH",
  hint: "DRAG TO SCRUB",
  wordmarkY: 96,
  captionY: 128,
  hintY: 668,
  readoutY: 708,
  trackY: 640,
  trackHeight: 3,
  cycleDuration: 216 / 60,
  maxFrame: 0.05,
  scrubStep: 0.05,
  defaultSeed: 55,
  collageASeed: 55,
  collageBSeed: 91,
  speckCount: 6,
  radialInner: 0.08,
  radialOuter: 0.62,
  radialWeight: 0.72,
  noiseWeight: 0.28,
  noiseFrequency: 3.4,
  farHalf: 0.2,
  nearHalf: 0.5,
  curlFrequency: 2.6,
  curlEpsilon: 0.02,
  flowX: 0.17,
  flowY: 0.09,
  maxShift: 0.075,
  depthShift: 0.035,
  lift: 0.028,
  spin: 0.045,
  drift: 0.012,
  filmPeak: 0.86,
  filmScroll: 0.23,
  filmFrequency: 2.3,
  mixCenter: 0.5,
  mixHalf: 0.09,
  mixDepth: 0.07,
  maxBlur: 16,
  maxHue: 128,
  backgroundTop: [0.05, 0.05, 0.08],
  backgroundBottom: [0.02, 0.02, 0.04],
  paper: [0.91, 0.89, 0.84],
  ink: [0.9, 0.91, 0.94],
  captionColor: [0.62, 0.66, 0.74],
  track: [1, 1, 1],
  trackFill: [0.78, 0.86, 0.78],
  accessibilityLabel: "Holographic depth dissolve",
};

export const REEL = {
  dt: 1 / 60,
  holdA: 20,
  cycleFrames: 216,
  holdB: 28,
  scrubAt: 0.38,
  scrubFrames: 36,
  reduceLead: 16,
  reduceSpan: 90,
  reduceHold: 24,
};

REEL.playStart = REEL.holdA;
REEL.arriveB = REEL.holdA + REEL.cycleFrames;
REEL.scrubStart = REEL.arriveB + REEL.holdB;
REEL.motionFrames = REEL.scrubStart + REEL.scrubFrames;
REEL.reduceStart = REEL.motionFrames;
REEL.totalFrames = REEL.reduceStart + REEL.reduceLead + REEL.reduceSpan + REEL.reduceHold;
REEL.duration = REEL.totalFrames * REEL.dt;
REEL.frameA = 8;
REEL.frameQuarter = REEL.holdA + 54;
REEL.frameHalf = REEL.holdA + 108;
REEL.frameThreeQuarter = REEL.holdA + 162;
REEL.frameB = REEL.arriveB + REEL.holdB / 2;
REEL.frameScrub = REEL.scrubStart + 12;
REEL.frameReduce = REEL.reduceStart + REEL.reduceLead + REEL.reduceSpan / 2;

export const DEMO_STILLS = [
  { name: "Image A", frame: REEL.frameA },
  { name: "25%", frame: REEL.frameQuarter },
  { name: "50% fluid peak", frame: REEL.frameHalf },
  { name: "75%", frame: REEL.frameThreeQuarter },
  { name: "Image B", frame: REEL.frameB },
  { name: "Scrub", frame: REEL.frameScrub },
  { name: "Reduce Motion", frame: REEL.frameReduce },
];

export const DEMO_DURATION = REEL.duration;

const WARM = [
  { kind: 0, x: 0.05, y: 0.05, w: 0.56, h: 0.42, color: [0.77, 0.36, 0.24] },
  { kind: 1, x: 0.72, y: 0.2, w: 0.16, h: 0.16, color: [0.94, 0.89, 0.78] },
  { kind: 0, x: 0.62, y: 0.28, w: 0.32, h: 0.34, color: [0.11, 0.42, 0.42] },
  { kind: 0, x: 0.05, y: 0.52, w: 0.9, h: 0.42, color: [0.16, 0.18, 0.24] },
  { kind: 0, x: 0.1, y: 0.6, w: 0.3, h: 0.24, color: [0.86, 0.68, 0.32] },
  { kind: 1, x: 0.62, y: 0.74, w: 0.13, h: 0.13, color: [0.89, 0.45, 0.42] },
];

const COOL = [
  { kind: 0, x: 0.06, y: 0.06, w: 0.88, h: 0.32, color: [0.18, 0.22, 0.48] },
  { kind: 0, x: 0.06, y: 0.42, w: 0.4, h: 0.5, color: [0.62, 0.22, 0.42] },
  { kind: 0, x: 0.5, y: 0.42, w: 0.44, h: 0.26, color: [0.2, 0.55, 0.52] },
  { kind: 1, x: 0.74, y: 0.72, w: 0.16, h: 0.16, color: [0.93, 0.84, 0.62] },
  { kind: 0, x: 0.06, y: 0.34, w: 0.88, h: 0.07, color: [0.93, 0.94, 0.95] },
  { kind: 0, x: 0.52, y: 0.72, w: 0.18, h: 0.16, color: [0.36, 0.18, 0.38] },
];

export function fmt(x) {
  if (!Number.isFinite(x)) return "nan";
  const negative = x < 0;
  const rounded = Math.floor(Math.abs(x) * 100000000 + 0.5);
  let whole = Math.floor(rounded / 100000000);
  let frac = Math.round(rounded - whole * 100000000);
  if (frac >= 100000000) {
    frac -= 100000000;
    whole += 1;
  }
  return `${negative ? "-" : ""}${whole}.${String(frac).padStart(8, "0")}`;
}

export function sin(x) {
  if (!Number.isFinite(x)) return 0;
  const k = Math.floor(x * INV_TWO_PI + 0.5);
  let r = x - k * TWO_PI;
  if (r > HALF_PI) r = PI - r;
  else if (r < -HALF_PI) r = -PI - r;
  const r2 = r * r;
  let p = 1 / 355687428096000;
  p = -1 / 1307674368000 + r2 * p;
  p = 1 / 6227020800 + r2 * p;
  p = -1 / 39916800 + r2 * p;
  p = 1 / 362880 + r2 * p;
  p = -1 / 5040 + r2 * p;
  p = 1 / 120 + r2 * p;
  p = -1 / 6 + r2 * p;
  p = 1 + r2 * p;
  return r * p;
}

export function cos(x) {
  return sin(x + HALF_PI);
}

function clamp01(x) {
  return Math.min(1, Math.max(0, x));
}

function seedInt(seed) {
  return Number(BigInt(seed) & 0x7fffffffn);
}

export function hashCell(ix, iy, seed) {
  let n = Math.imul(ix | 0, 374761393);
  n = (n + Math.imul(iy | 0, 668265263)) | 0;
  n = (n + Math.imul(seed | 0, 1442695041)) | 0;
  n = Math.imul(n ^ (n >> 13), 1274126177);
  n = n ^ (n >> 16);
  return ((n >>> 0) & 0xffffff) / 0xffffff;
}

export function noise(x, y, seed) {
  if (!Number.isFinite(x) || !Number.isFinite(y)) return 0;
  const x0 = Math.floor(x);
  const y0 = Math.floor(y);
  const fx = x - x0;
  const fy = y - y0;
  const sx = fx * fx * (3 - 2 * fx);
  const sy = fy * fy * (3 - 2 * fy);
  const v00 = hashCell(x0, y0, seed);
  const v10 = hashCell(x0 + 1, y0, seed);
  const v01 = hashCell(x0, y0 + 1, seed);
  const v11 = hashCell(x0 + 1, y0 + 1, seed);
  const a = v00 + (v10 - v00) * sx;
  const b = v01 + (v11 - v01) * sx;
  return a + (b - a) * sy;
}

export function proceduralDepth(u, v, seed) {
  const uu = Number.isFinite(u) ? clamp01(u) : 0.5;
  const vv = Number.isFinite(v) ? clamp01(v) : 0.5;
  const dx = uu - 0.5;
  const dy = vv - 0.5;
  const radius = Math.sqrt(dx * dx + dy * dy);
  const span = TUNING.radialOuter - TUNING.radialInner;
  const t = span === 0 ? (radius < TUNING.radialInner ? 0 : 1) : clamp01((radius - TUNING.radialInner) / span);
  const radial = 1 - t * t * (3 - 2 * t);
  const n = noise(uu * TUNING.noiseFrequency, vv * TUNING.noiseFrequency, seedInt(seed));
  return clamp01(radial * TUNING.radialWeight + n * TUNING.noiseWeight);
}

export function fluidAmount(progress, depth) {
  const p = Number.isFinite(progress) ? clamp01(progress) : 0;
  const d = Number.isFinite(depth) ? clamp01(depth) : 0;
  const half = TUNING.farHalf + (TUNING.nearHalf - TUNING.farHalf) * d;
  if (half <= 1e-9) return 0;
  const raw = 1 - Math.abs(p - 0.5) / half;
  const t = clamp01(raw);
  return t * t * (3 - 2 * t);
}

export function sourceAmount(progress, depth) {
  const p = Number.isFinite(progress) ? clamp01(progress) : 0;
  const d = Number.isFinite(depth) ? clamp01(depth) : 0;
  const center = TUNING.mixCenter - TUNING.mixDepth * (d - 0.5) * 2;
  const span = TUNING.mixHalf * 2;
  const t = span === 0 ? (p < center - TUNING.mixHalf ? 0 : 1) : clamp01((p - (center - TUNING.mixHalf)) / span);
  return t * t * (3 - 2 * t);
}

function clamped(x, y, radius) {
  const l = Math.sqrt(x * x + y * y);
  if (!(l > radius) || !(l > 0)) return { x, y };
  const s = radius / l;
  return { x: x * s, y: y * s };
}

export function displacement(u, v, time, depth, fluid, seed) {
  const amount = Number.isFinite(fluid) ? Math.max(fluid, 0) : 0;
  if (amount === 0) return { x: 0, y: 0 };
  const uu = Number.isFinite(u) ? clamp01(u) : 0.5;
  const vv = Number.isFinite(v) ? clamp01(v) : 0.5;
  const t = Number.isFinite(time) ? time : 0;
  const cell = seedInt(seed);
  const x = uu * TUNING.curlFrequency + t * TUNING.flowX;
  const y = vv * TUNING.curlFrequency - t * TUNING.flowY;
  const e = TUNING.curlEpsilon;
  const dx = (noise(x + e, y, cell) - noise(x - e, y, cell)) / (2 * e);
  const dy = (noise(x, y + e, cell) - noise(x, y - e, cell)) / (2 * e);
  const curl = clamped(dy, -dx, 1);
  const d = Number.isFinite(depth) ? clamp01(depth) : 0;
  const amp = amount * (TUNING.maxShift + d * TUNING.depthShift);
  let sx = curl.x * amp;
  let sy = curl.y * amp;
  const ox = uu - 0.5;
  const oy = vv - 0.5;
  const reach = Math.sqrt(ox * ox + oy * oy);
  if (reach > 1e-6) {
    sx += (ox / reach) * (TUNING.lift * amount * d);
    sy += (oy / reach) * (TUNING.lift * amount * d);
  }
  const spin = TUNING.spin * amount;
  sx += -(vv - 0.5) * spin;
  sy += (uu - 0.5) * spin;
  sx += TUNING.drift * amount;
  sy += TUNING.drift * 0.35 * amount;
  return { x: sx, y: sy };
}

export function filmColor(u, v, depth, progress, time, seed) {
  const uu = Number.isFinite(u) ? clamp01(u) : 0.5;
  const vv = Number.isFinite(v) ? clamp01(v) : 0.5;
  const t = Number.isFinite(time) ? time : 0;
  const p = Number.isFinite(progress) ? clamp01(progress) : 0;
  const d = Number.isFinite(depth) ? clamp01(depth) : 0;
  const n = noise(
    uu * TUNING.filmFrequency + t * TUNING.filmScroll,
    vv * TUNING.filmFrequency - t * (TUNING.filmScroll * 0.8),
    (seedInt(seed) + 17) | 0,
  );
  const phase = n * TWO_PI + d * 2.2 + p * 1.15 + t * 0.65;
  return [
    clamp01(0.46 + 0.42 * cos(phase)),
    clamp01(0.4 + 0.36 * cos(phase + 2.15)),
    clamp01(0.52 + 0.4 * cos(phase + 4.05)),
  ];
}

export function depthAt(map, u, v) {
  const uu = Number.isFinite(u) ? clamp01(u) : 0;
  const vv = Number.isFinite(v) ? clamp01(v) : 0;
  const x = uu * (map.width - 1);
  const y = vv * (map.height - 1);
  const x0 = Math.min(Math.max(Math.floor(x), 0), map.width - 1);
  const y0 = Math.min(Math.max(Math.floor(y), 0), map.height - 1);
  const x1 = Math.min(x0 + 1, map.width - 1);
  const y1 = Math.min(y0 + 1, map.height - 1);
  const fx = x - x0;
  const fy = y - y0;
  const v00 = map.samples[y0 * map.width + x0];
  const v10 = map.samples[y0 * map.width + x1];
  const v01 = map.samples[y1 * map.width + x0];
  const v11 = map.samples[y1 * map.width + x1];
  const a = v00 + (v10 - v00) * fx;
  const b = v01 + (v11 - v01) * fx;
  return a + (b - a) * fy;
}

export function sample(u, v, progress, time, seed, depthMap = null, reduceMotion = false) {
  const p = Number.isFinite(progress) ? clamp01(progress) : 0;
  const depth = depthMap ? depthAt(depthMap, u, v) : proceduralDepth(u, v, seed);
  if (reduceMotion) {
    return {
      depth,
      fluid: 0,
      offset: { x: 0, y: 0 },
      film: filmColor(u, v, depth, p, 0, seed),
      filmMix: 0,
      sourceB: p,
      photo: 1,
    };
  }
  const opened = fluidAmount(p, depth);
  const mix = opened * TUNING.filmPeak;
  return {
    depth,
    fluid: opened,
    offset: displacement(u, v, time, depth, opened, seed),
    film: filmColor(u, v, depth, p, time, seed),
    filmMix: mix,
    sourceB: sourceAmount(p, depth),
    photo: 1 - mix,
  };
}

function SplitMix(seed) {
  this.state = BigInt(seed) & MASK64;
}

SplitMix.prototype.next = function next() {
  this.state = (this.state + 0x9E3779B97F4A7C15n) & MASK64;
  let z = this.state;
  z = ((z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n) & MASK64;
  z = ((z ^ (z >> 27n)) * 0x94D049BB133111EBn) & MASK64;
  return (z ^ (z >> 31n)) & MASK64;
};

SplitMix.prototype.uniform = function uniform(lo, hi) {
  const unit = Number(this.next() >> 11n) / Number(1n << 53n);
  return lo + (hi - lo) * unit;
};

export function specks(seed) {
  const rng = new SplitMix(seed);
  const tiles = [];
  for (let i = 0; i < TUNING.speckCount; i += 1) {
    const x = rng.uniform(0.1, 0.9);
    const y = rng.uniform(0.1, 0.9);
    const radius = rng.uniform(0.012, 0.034);
    const shade = rng.uniform(0.55, 0.98);
    tiles.push({
      kind: 1,
      x,
      y,
      w: radius,
      h: radius * 0.85,
      color: [shade, shade * 0.96, shade * 0.9],
    });
  }
  return tiles;
}

export function tiles(slot) {
  const base = slot === 0 ? WARM : COOL;
  const seed = slot === 0 ? TUNING.collageASeed : TUNING.collageBSeed;
  return base.concat(specks(seed));
}

export function percent(progress) {
  const p = Number.isFinite(progress) ? clamp01(progress) : 0;
  return Math.floor(p * 100 + 0.5);
}

export function readoutOf(model) {
  if (model.reduceMotion) return "CROSSFADE";
  if (model.progress <= 0.001) return "A";
  if (model.progress >= 0.999) return "B";
  return `${percent(model.progress)}%`;
}

export function HoloDepthModel(options = {}) {
  const progress = Number.isFinite(options.progress) ? clamp01(options.progress) : 0;
  this.progress = progress;
  this.time = Number.isFinite(options.time) && options.time > 0 ? options.time : 0;
  this.reduceMotion = !!options.reduceMotion;
  this.playing = options.playing !== false;
  this.scrubbing = false;
  this.direction = progress >= 1 ? -1 : 1;
  this.seed = options.seed ?? TUNING.defaultSeed;
  this.depthMap = options.depthMap ?? null;
}

HoloDepthModel.prototype.sample = function sampleAt(u, v) {
  return sample(u, v, this.progress, this.time, this.seed, this.depthMap, this.reduceMotion);
};

HoloDepthModel.prototype.setProgress = function setProgress(raw) {
  if (!Number.isFinite(raw)) return;
  this.progress = clamp01(raw);
};

HoloDepthModel.prototype.scrub = function scrub(raw) {
  this.scrubbing = true;
  this.playing = false;
  this.setProgress(raw);
};

HoloDepthModel.prototype.endScrub = function endScrub() {
  this.scrubbing = false;
  this.playing = true;
};

HoloDepthModel.prototype.pause = function pause() {
  this.playing = false;
  this.scrubbing = false;
};

HoloDepthModel.prototype.play = function play() {
  this.playing = true;
  this.scrubbing = false;
};

HoloDepthModel.prototype.step = function step(dt) {
  if (!Number.isFinite(dt) || !(dt > 0)) return;
  const frame = Math.min(dt, TUNING.maxFrame);
  if (!this.reduceMotion) this.time += frame;
  if (!this.playing || this.scrubbing) return;
  const next = this.progress + this.direction * frame / TUNING.cycleDuration;
  if (next >= 1 - 1e-12) {
    this.progress = 1;
    this.direction = -1;
    return;
  }
  if (next <= 1e-12) {
    this.progress = 0;
    this.direction = 1;
    return;
  }
  this.progress = next;
};

export function frameCount(time) {
  if (!Number.isFinite(time) || !(time > 0)) return 0;
  return Math.floor(time / REEL.dt + 0.5);
}

function motionModel(steps) {
  const model = new HoloDepthModel({ progress: 0, seed: TUNING.defaultSeed, playing: false });
  for (let frame = 0; frame < Math.max(0, steps); frame += 1) {
    if (frame === REEL.playStart) model.play();
    if (frame === REEL.arriveB) model.pause();
    if (frame === REEL.scrubStart) model.scrub(REEL.scrubAt);
    model.step(REEL.dt);
  }
  return model;
}

function reduceModel(local) {
  const model = new HoloDepthModel({
    progress: 0,
    seed: TUNING.defaultSeed,
    reduceMotion: true,
    playing: false,
  });
  const travel = Math.min(Math.max(local - REEL.reduceLead, 0), REEL.reduceSpan);
  model.setProgress(travel / REEL.reduceSpan);
  const ticks = Math.min(Math.max(local, 0), 4);
  for (let i = 0; i < ticks; i += 1) model.step(REEL.dt);
  return model;
}

export function modelAtFrame(frame) {
  if (frame >= REEL.reduceStart) return reduceModel(frame - REEL.reduceStart);
  return motionModel(Math.max(0, frame));
}

export function demoAt(time) {
  return modelAtFrame(frameCount(time));
}

function sampleBody(point, progress, time, value, reduce) {
  return [
    fmt(point.x),
    fmt(point.y),
    fmt(progress),
    fmt(time),
    fmt(value.depth),
    fmt(value.fluid),
    fmt(value.offset.x),
    fmt(value.offset.y),
    fmt(value.film[0]),
    fmt(value.film[1]),
    fmt(value.film[2]),
    fmt(value.filmMix),
    fmt(value.sourceB),
    reduce ? "1" : "0",
  ].join(" ");
}

export function goldenTrace() {
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `card ${fmt(TUNING.cardX)} ${fmt(TUNING.cardY)} ${fmt(TUNING.cardWidth)} ${fmt(TUNING.cardHeight)}`,
    `depth ${fmt(TUNING.radialInner)} ${fmt(TUNING.radialOuter)} ${fmt(TUNING.radialWeight)} ${fmt(TUNING.noiseWeight)}`,
    `tent ${fmt(TUNING.farHalf)} ${fmt(TUNING.nearHalf)} ${fmt(TUNING.filmPeak)}`,
    `curl ${fmt(TUNING.curlFrequency)} ${fmt(TUNING.curlEpsilon)} ${fmt(TUNING.maxShift)} ${fmt(TUNING.spin)} ${fmt(TUNING.drift)}`,
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `hash ${fmt(hashCell(0, 0, 55))} ${fmt(hashCell(1, 2, 55))} ${fmt(hashCell(-1, 4, 91))}`,
    `reel ${REEL.totalFrames} ${fmt(REEL.duration)}`,
  ];
  const points = [
    { x: 0.5, y: 0.5 },
    { x: 0.02, y: 0.02 },
    { x: 0.5, y: 0.08 },
  ];
  const progresses = [0, 0.25, 0.5, 0.75, 1];
  const times = [0, 0.4];
  for (const point of points) {
    for (const progress of progresses) {
      for (const time of times) {
        const value = sample(point.x, point.y, progress, time, TUNING.defaultSeed);
        lines.push(`p ${sampleBody(point, progress, time, value, false)}`);
      }
    }
    const reduced = sample(point.x, point.y, 0.5, 1, TUNING.defaultSeed, null, true);
    lines.push(`p ${sampleBody(point, 0.5, 0, reduced, true)}`);
  }
  const map = { width: 2, height: 2, samples: [0, 0.25, 0.75, 1] };
  const custom = sample(0.5, 0.5, 0.25, 0.2, 55, map, false);
  lines.push(`c ${fmt(custom.depth)} ${fmt(custom.fluid)} ${fmt(custom.offset.x)} ${fmt(custom.offset.y)} ${fmt(custom.sourceB)}`);
  for (const slot of [0, 1]) {
    for (const tile of tiles(slot)) {
      lines.push(
        `t ${slot} ${tile.kind} ${fmt(tile.x)} ${fmt(tile.y)} ${fmt(tile.w)} ${fmt(tile.h)} ${fmt(tile.color[0])} ${fmt(tile.color[1])} ${fmt(tile.color[2])}`,
      );
    }
  }
  const frames = DEMO_STILLS.map((still) => still.frame).concat([0, REEL.playStart, REEL.arriveB, REEL.totalFrames - 1]);
  const seen = new Set();
  for (const frame of frames) {
    if (seen.has(frame)) continue;
    seen.add(frame);
    const model = modelAtFrame(frame);
    const center = model.sample(0.5, 0.5);
    const corner = model.sample(0.02, 0.02);
    lines.push(
      `f ${frame} ${fmt(model.progress)} ${fmt(model.time)} ${fmt(center.fluid)} ${fmt(corner.fluid)} ${fmt(center.offset.x)} ${fmt(center.offset.y)} ${fmt(center.sourceB)} ${model.reduceMotion ? 1 : 0} ${model.scrubbing ? 1 : 0}`,
    );
  }
  return `${lines.join("\n")}\n`;
}
