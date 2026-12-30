// Port of LiquidPillarsCore. Constants match LiquidPillarsTuning.swift.
// The golden trace matches Tests/LiquidPillarsCoreTests/Fixtures/golden-trace.txt.

const MASK = (1n << 64n) - 1n;

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  maxFrame: 0.1,
  substep: 1 / 240,
  stageInsetX: 24,
  stageTop: 248,
  stageHeight: 420,
  headerY: 118,
  captionY: 152,
  paletteY: 704,
  minPillars: 3,
  maxPillars: 9,
  defaultPillars: 7,
  minSpacing: 4,
  maxSpacing: 18,
  defaultSpacing: 10,
  softRectRadius: 14,
  minWaveSpeed: 0,
  maxWaveSpeed: 2.5,
  defaultWaveSpeed: 0.65,
  minViscosity: 0.1,
  maxViscosity: 1,
  defaultViscosity: 0.45,
  minSpecular: 0.2,
  maxSpecular: 1,
  defaultSpecular: 0.72,
  minIridescence: 0,
  maxIridescence: 1,
  defaultIridescence: 0.65,
  minRippleStrength: 0,
  maxRippleStrength: 1.5,
  defaultRippleStrength: 0.85,
  noiseScale: 0.009,
  warpAmount: 1.55,
  octaveCount: 4,
  normalEpsilon: 1.6,
  heightScale: 11,
  rippleSpeed: 148,
  rippleWidth: 22,
  rippleWave: 0.092,
  rippleLife: 2.8,
  ripplePrune: 0.018,
  maxRipples: 12,
  rippleImpulse: 1,
  lightX: -0.35,
  lightY: -0.55,
  lightZ: 0.76,
  hairline: 0.7,
  shadowLift: 10,
  cellSize: 2,
  breatheScale: 0.12,
  stillTime: 0,
  wordmark: "LIQUID",
  caption: "PILLARS",
  obsidian: [0x07 / 255, 0x08 / 255, 0x0b / 255],
  midnight: [0.04, 0.06, 0.12],
  graphite: [0.1, 0.11, 0.13],
  glow: [0.28, 0.32, 0.48],
};

export const PALETTES = ["mercury", "chromeGold", "obsidianViolet", "cobaltSilk", "thermal", "pearl"];
export const PROFILES = ["uniform", "arch", "wave", "cascade"];

const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / (2 * Math.PI);

function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}
function clamp01(x) {
  return clamp(x, 0, 1);
}
function lerp(a, b, t) {
  return a + (b - a) * t;
}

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
  if (x === 0) return 0;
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
  if (x === 0) return 1;
  return sin(x + HALF_PI);
}

function u64(n) {
  return BigInt.asUintN(64, BigInt(n));
}

export function hash2(ix, iy) {
  let n = (u64(ix) * 0x9e3779b97f4a7c15n) & MASK;
  n ^= (u64(iy) * 0xbf58476d1ce4e5b9n) & MASK;
  n ^= n >> 30n;
  n = (n * 0xbf58476d1ce4e5b9n) & MASK;
  n ^= n >> 27n;
  n = (n * 0x94d049bb133111ebn) & MASK;
  n ^= n >> 31n;
  return Number(n >> 11n) / Number(1n << 53n);
}

export function fade(t) {
  return t * t * t * (t * (t * 6 - 15) + 10);
}

export function valueNoise(x, y) {
  if (!Number.isFinite(x) || !Number.isFinite(y)) return 0;
  const x0 = Math.floor(x);
  const y0 = Math.floor(y);
  const fx = fade(x - x0);
  const fy = fade(y - y0);
  const v00 = hash2(x0, y0);
  const v10 = hash2(x0 + 1, y0);
  const v01 = hash2(x0, y0 + 1);
  const v11 = hash2(x0 + 1, y0 + 1);
  const a = lerp(v00, v10, fx);
  const b = lerp(v01, v11, fx);
  return lerp(a, b, fy);
}

export function fbm(x, y) {
  let sum = 0;
  let amp = 0.5;
  let freq = 1;
  let norm = 0;
  for (let i = 0; i < TUNING.octaveCount; i += 1) {
    sum += amp * valueNoise(x * freq, y * freq);
    norm += amp;
    amp *= 0.5;
    freq *= 2;
  }
  return norm > 0 ? sum / norm : 0;
}

export function defaultConfig() {
  return {
    palette: "mercury",
    pillarCount: 7,
    apertureProfile: "uniform",
    pillarSpacing: 10,
    cornerStyle: "pill",
    waveSpeed: 0.65,
    viscosity: 0.45,
    specularSharpness: 0.72,
    iridescence: 0.65,
    rippleStrength: 0.85,
    backgroundTone: "obsidian",
    reducedMotion: "breathe",
  };
}

export function clampConfig(config) {
  const cfg = { ...defaultConfig(), ...config };
  cfg.pillarCount = Math.min(Math.max(cfg.pillarCount | 0, TUNING.minPillars), TUNING.maxPillars);
  const finite = (value, lo, hi, fallback) => (Number.isFinite(value) ? clamp(value, lo, hi) : fallback);
  cfg.pillarSpacing = finite(cfg.pillarSpacing, TUNING.minSpacing, TUNING.maxSpacing, TUNING.defaultSpacing);
  cfg.waveSpeed = finite(cfg.waveSpeed, TUNING.minWaveSpeed, TUNING.maxWaveSpeed, TUNING.defaultWaveSpeed);
  cfg.viscosity = finite(cfg.viscosity, TUNING.minViscosity, TUNING.maxViscosity, TUNING.defaultViscosity);
  cfg.specularSharpness = finite(cfg.specularSharpness, TUNING.minSpecular, TUNING.maxSpecular, TUNING.defaultSpecular);
  cfg.iridescence = finite(cfg.iridescence, TUNING.minIridescence, TUNING.maxIridescence, TUNING.defaultIridescence);
  cfg.rippleStrength = finite(cfg.rippleStrength, TUNING.minRippleStrength, TUNING.maxRippleStrength, TUNING.defaultRippleStrength);
  return cfg;
}

export function paletteStops(palette) {
  switch (palette) {
    case "chromeGold":
      return [
        [0.12, 0.12, 0.14],
        [0.7, 0.72, 0.76],
        [0.86, 0.68, 0.28],
        [0.96, 0.82, 0.42],
        [0.98, 0.96, 0.9],
      ];
    case "obsidianViolet":
      return [
        [0.06, 0.05, 0.1],
        [0.18, 0.16, 0.38],
        [0.42, 0.24, 0.68],
        [0.62, 0.42, 0.86],
        [0.86, 0.78, 0.96],
      ];
    case "cobaltSilk":
      return [
        [0.05, 0.1, 0.24],
        [0.12, 0.32, 0.72],
        [0.28, 0.58, 0.86],
        [0.62, 0.78, 0.92],
        [0.9, 0.94, 0.98],
      ];
    case "thermal":
      return [
        [0.08, 0.1, 0.28],
        [0.42, 0.12, 0.48],
        [0.86, 0.32, 0.18],
        [0.96, 0.68, 0.22],
        [0.98, 0.92, 0.7],
      ];
    case "pearl":
      return [
        [0.16, 0.16, 0.18],
        [0.72, 0.7, 0.68],
        [0.86, 0.78, 0.8],
        [0.92, 0.88, 0.9],
        [0.98, 0.97, 0.96],
      ];
    default:
      return [
        [0.08, 0.09, 0.22],
        [0.7, 0.73, 0.8],
        [0.38, 0.3, 0.62],
        [0.74, 0.5, 0.24],
        [0.94, 0.95, 0.97],
      ];
  }
}

function mixStops(stops, t) {
  const u = clamp01(t) * (stops.length - 1);
  const i = Math.min(Math.floor(u), stops.length - 2);
  const f = u - i;
  const a = stops[i];
  const b = stops[i + 1];
  return [lerp(a[0], b[0], f), lerp(a[1], b[1], f), lerp(a[2], b[2], f)];
}

export function rippleSample(x, y, time, ripple, config) {
  const age = time - ripple.birth;
  if (!(age >= 0) || !Number.isFinite(age)) return 0;
  const dx = x - ripple.x;
  const dy = y - ripple.y;
  const radius = Math.sqrt(dx * dx + dy * dy);
  const front = radius - TUNING.rippleSpeed * age;
  const width = TUNING.rippleWidth * (0.75 + 0.5 * config.viscosity);
  const envelope = Math.exp(-(front * front) / (2 * width * width));
  const decay = Math.exp(-age * (0.55 + config.viscosity * 1.7));
  const wave = sin(front * TUNING.rippleWave);
  return ripple.amplitude * config.rippleStrength * envelope * decay * wave;
}

export function rippleDisplacement(x, y, time, ripples, config) {
  const cfg = clampConfig(config);
  const now = Number.isFinite(time) ? time : 0;
  let sum = 0;
  for (const ripple of ripples) sum += rippleSample(x, y, now, ripple, cfg);
  return sum;
}

export function height(x, y, time, ripples, config) {
  const cfg = clampConfig(config);
  const t = (Number.isFinite(time) ? time : 0) * cfg.waveSpeed;
  const sx = (Number.isFinite(x) ? x : 0) * TUNING.noiseScale;
  const sy = (Number.isFinite(y) ? y : 0) * TUNING.noiseScale;
  const qx = fbm(sx + t * 0.31, sy + t * 0.11);
  const qy = fbm(sx + 5.2 + t * 0.17, sy + 1.3 - t * 0.23);
  const warp = TUNING.warpAmount;
  const rx = fbm(sx + warp * qx + 1.7, sy + warp * qy + 9.2);
  const ry = fbm(sx + warp * qx + 8.3, sy + warp * qy + 2.8);
  let h = fbm(sx + warp * rx + t * 0.08, sy + warp * ry - t * 0.05);
  h = (h - 0.5) * 2;
  h += rippleDisplacement(x, y, time, ripples, cfg);
  return h;
}

export function sampleField(x, y, time, ripples, config) {
  const cfg = clampConfig(config);
  const eps = TUNING.normalEpsilon;
  const h = height(x, y, time, ripples, cfg);
  const hL = height(x - eps, y, time, ripples, cfg);
  const hR = height(x + eps, y, time, ripples, cfg);
  const hD = height(x, y - eps, time, ripples, cfg);
  const hU = height(x, y + eps, time, ripples, cfg);
  const scale = TUNING.heightScale;
  let nx = (hL - hR) * scale;
  let ny = (hD - hU) * scale;
  let nz = 1;
  const length = Math.sqrt(nx * nx + ny * ny + nz * nz);
  if (length > 1e-12) {
    nx /= length;
    ny /= length;
    nz /= length;
  } else {
    nx = 0;
    ny = 0;
    nz = 1;
  }
  let lx = TUNING.lightX;
  let ly = TUNING.lightY;
  let lz = TUNING.lightZ;
  const llen = Math.sqrt(lx * lx + ly * ly + lz * lz);
  lx /= llen;
  ly /= llen;
  lz /= llen;
  const hx = lx;
  const hy = ly;
  const hz = lz + 1;
  const hlen = Math.sqrt(hx * hx + hy * hy + hz * hz);
  const ndoth = Math.max(0, (nx * hx + ny * hy + nz * hz) / hlen);
  const shininess = 10 + cfg.specularSharpness * 86;
  const tight = ndoth ** shininess;
  const broad = ndoth ** Math.max(4, shininess * 0.28);
  const specular = clamp01(0.72 * tight + 0.38 * broad);
  const fresnel = clamp01(1 - nz) ** 1.35;
  const palette = paletteStops(cfg.palette);
  const tone = clamp01(0.5 + 0.5 * h);
  let color = mixStops(palette, tone);
  const iri = cfg.iridescence * (0.35 + 0.65 * fresnel);
  const shift = [
    clamp01(color[2] * 0.55 + palette[3][0] * 0.45),
    clamp01(color[0] * 0.35 + palette[2][1] * 0.65),
    clamp01(color[1] * 0.4 + palette[1][2] * 0.6),
  ];
  color = [lerp(color[0], shift[0], iri), lerp(color[1], shift[1], iri), lerp(color[2], shift[2], iri)];
  const specBoost = specular * (0.45 + 0.55 * cfg.specularSharpness);
  color = [clamp01(color[0] + specBoost * 0.92), clamp01(color[1] + specBoost * 0.94), clamp01(color[2] + specBoost * 0.98)];
  return { height: h, nx, ny, nz, specular, red: color[0], green: color[1], blue: color[2] };
}

function profileMetrics(profile, index, count, t, mid) {
  switch (profile) {
    case "arch": {
      const u = mid === 0 ? 0 : (index - mid) / mid;
      const arch = 1 - u * u;
      return { height: 0.7 + 0.3 * arch, align: 0.5, offset: 0 };
    }
    case "wave": {
      const wave = 0.5 + 0.5 * sin(t * TWO_PI);
      return { height: 0.72 + 0.28 * wave, align: 0.5, offset: 0.04 * sin(t * PI) };
    }
    case "cascade": {
      const drop = index / Math.max(count - 1, 1);
      return { height: 0.96 - 0.28 * drop, align: 0, offset: 0.22 * drop };
    }
    default:
      return { height: 1, align: 0.5, offset: 0 };
  }
}

export function pillarFrames(size, config) {
  const cfg = clampConfig(config);
  const width = Number.isFinite(size.x) && size.x > 1 ? size.x : TUNING.sceneWidth;
  const heightPx = Number.isFinite(size.y) && size.y > 1 ? size.y : TUNING.sceneHeight;
  const count = cfg.pillarCount;
  const spacing = cfg.pillarSpacing;
  const inset = TUNING.stageInsetX;
  const available = Math.max(width - inset * 2, count * 8);
  const pillarWidth = Math.max((available - spacing * (count - 1)) / count, 6);
  const bandTop = TUNING.stageTop * (heightPx / TUNING.sceneHeight);
  const bandHeight = TUNING.stageHeight * (heightPx / TUNING.sceneHeight);
  const bandBottom = bandTop + bandHeight;
  const frames = [];
  const mid = (count - 1) / 2;
  for (let index = 0; index < count; index += 1) {
    const t = count === 1 ? 0.5 : index / (count - 1);
    const metrics = profileMetrics(cfg.apertureProfile, index, count, t, mid);
    const pillarHeight = bandHeight * metrics.height;
    const y = bandTop + (bandHeight - pillarHeight) * metrics.align + bandHeight * metrics.offset;
    const clampedY = clamp(y, bandTop, Math.max(bandTop, bandBottom - pillarHeight));
    const x = inset + index * (pillarWidth + spacing);
    const radius = cfg.cornerStyle === "softRect"
      ? Math.min(TUNING.softRectRadius, pillarWidth / 2, pillarHeight / 2)
      : Math.min(pillarWidth, pillarHeight) / 2;
    frames.push({
      x,
      y: clampedY,
      width: pillarWidth,
      height: pillarHeight,
      cornerRadius: radius,
      midX: x + pillarWidth / 2,
      midY: clampedY + pillarHeight / 2,
      maxX: x + pillarWidth,
      maxY: clampedY + pillarHeight,
    });
  }
  return frames;
}

export function makeRippleField() {
  return { ripples: [], time: 0 };
}

export function injectRipple(field, x, y, amplitude = 1, time = field.time) {
  field.ripples.push({ x, y, birth: time, amplitude });
  if (field.ripples.length > TUNING.maxRipples) {
    field.ripples.splice(0, field.ripples.length - TUNING.maxRipples);
  }
}

export function pruneRipples(field, viscosity) {
  const visc = clamp(Number.isFinite(viscosity) ? viscosity : TUNING.defaultViscosity, TUNING.minViscosity, TUNING.maxViscosity);
  field.ripples = field.ripples.filter((ripple) => {
    const age = field.time - ripple.birth;
    if (age < 0) return true;
    if (age > TUNING.rippleLife) return false;
    const decay = Math.exp(-age * (0.55 + visc * 1.7));
    return Math.abs(ripple.amplitude) * decay >= TUNING.ripplePrune;
  });
}

export function stepRipples(field, dt, viscosity) {
  if (!(dt > 0) || !Number.isFinite(dt)) return;
  field.time += Math.min(dt, TUNING.maxFrame);
  pruneRipples(field, viscosity);
}

export function makeDamped(value = 0, target = 0, viscosity = TUNING.defaultViscosity) {
  return {
    value,
    target,
    viscosity: clamp(Number.isFinite(viscosity) ? viscosity : TUNING.defaultViscosity, TUNING.minViscosity, TUNING.maxViscosity),
  };
}

export function stepDamped(damped, dt) {
  if (!(dt > 0) || !Number.isFinite(dt)) return;
  const rate = 22 * (1.18 - damped.viscosity);
  const clamped = Math.min(dt, TUNING.maxFrame);
  const alpha = 1 - Math.exp(-rate * clamped);
  damped.value += (damped.target - damped.value) * alpha;
}

export function background(tone) {
  if (tone === "midnight") return TUNING.midnight;
  if (tone === "graphite") return TUNING.graphite;
  return TUNING.obsidian;
}

export function goldenTrace() {
  const size = { x: TUNING.sceneWidth, y: TUNING.sceneHeight };
  const lines = [
    "v1",
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `hash ${fmt(hash2(3, 7))} ${fmt(hash2(-2, 11))}`,
    `noise ${fmt(valueNoise(1.25, 4.5))} ${fmt(fbm(0.4, 1.1))}`,
  ];
  for (const palette of PALETTES) {
    const config = { ...defaultConfig(), palette };
    const sample = sampleField(96, 360, 1.25, [], config);
    lines.push(
      `p ${palette} ${fmt(sample.height)} ${fmt(sample.nx)} ${fmt(sample.ny)} ${fmt(sample.nz)} ${fmt(sample.specular)} ${fmt(sample.red)} ${fmt(sample.green)} ${fmt(sample.blue)}`,
    );
  }
  for (const profile of PROFILES) {
    for (const count of [3, 7, 9]) {
      const config = { ...defaultConfig(), apertureProfile: profile, pillarCount: count };
      const frames = pillarFrames(size, config);
      const first = frames[0];
      const last = frames[frames.length - 1];
      lines.push(
        `l ${profile} ${count} ${fmt(first.x)} ${fmt(first.y)} ${fmt(first.width)} ${fmt(first.height)} ${fmt(first.cornerRadius)} ${fmt(last.x)} ${fmt(last.y)} ${fmt(last.height)}`,
      );
    }
  }
  const field = makeRippleField();
  injectRipple(field, 110, 420, 1, 0);
  const config = defaultConfig();
  const early = sampleField(180, 420, 0.45, field.ripples, config);
  stepRipples(field, 0.1, config.viscosity);
  const later = Math.abs(rippleSample(180, 420, 0.9, { x: 110, y: 420, birth: 0, amplitude: 1 }, config));
  lines.push(`r ${fmt(early.height)} ${fmt(early.specular)} ${fmt(later)} ${field.ripples.length}`);
  const damped = makeDamped(0, 1, 0.45);
  for (let i = 0; i < 30; i += 1) stepDamped(damped, 1 / 60);
  lines.push(`d ${fmt(damped.value)} ${fmt(damped.target)}`);
  const clamped = clampConfig({ ...defaultConfig(), pillarCount: 40 });
  lines.push(`c ${clamped.pillarCount} ${fmt(clamped.waveSpeed)}`);
  return `${lines.join("\n")}\n`;
}

export const DEMO_DURATION = 4.2;
export const DEMO_STILLS = [
  { name: "Mercury hero", kind: "hero" },
  { name: "Drag ripple", kind: "ripple" },
  { name: "Chrome Gold Wave", kind: "gold" },
  { name: "Cobalt Silk Arch", kind: "cobalt" },
  { name: "Obsidian Violet Cascade", kind: "violet" },
  { name: "Settings panel", kind: "settings" },
];
