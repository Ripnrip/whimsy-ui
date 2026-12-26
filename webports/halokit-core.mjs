// Port of HaloKitCore. Constants match HaloTuning.swift.
// goldenTrace() must match Tests/HaloKitCoreTests/Fixtures/golden-trace.txt.

const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / TWO_PI;
const MASK = (1n << 64n) - 1n;

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  columns: 3,
  rows: 3,
  marginX: 18,
  gridTop: 78,
  gapX: 12,
  gapY: 14,
  cellWidth: 110,
  cellHeight: 214,
  controlHeight: 176,
  captionGap: 10,
  minLineWidth: 0.5,
  maxLineWidth: 4,
  defaultLineWidth: 1.5,
  minBloomRadius: 0,
  maxBloomRadius: 36,
  defaultBloomRadius: 12,
  minBloomOpacity: 0,
  maxBloomOpacity: 1,
  defaultBloomOpacity: 0.62,
  minHaloLength: 0.1,
  maxHaloLength: 1,
  defaultHaloLength: 0.34,
  minLights: 1,
  maxLights: 4,
  defaultLights: 1,
  minSpeed: -2,
  maxSpeed: 2,
  defaultSpeed: 0.25,
  minHueShift: -1,
  maxHueShift: 1,
  defaultHueShift: 0,
  minSaturation: 0,
  maxSaturation: 1,
  defaultSaturation: 1,
  minIntensity: 0,
  maxIntensity: 1,
  defaultIdle: 0.18,
  defaultActive: 1,
  minPulsePeriod: 0.5,
  maxPulsePeriod: 8,
  pulsePeriod: 2.4,
  defaultRadius: 22,
  timerDuration: 5,
  stepperFlip: 0.36,
  colorStopCount: 4,
  edgeSamples: 72,
  starCount: 5,
  sliderMax: 100,
  thumbGlow: 0.2,
  surface: [10 / 255, 10 / 255, 12 / 255],
  raised: [18 / 255, 18 / 255, 22 / 255],
  ink: [244 / 255, 241 / 255, 234 / 255],
  mute: [161 / 255, 161 / 255, 170 / 255],
  graphite: [22 / 255, 22 / 255, 26 / 255],
  midnight: [14 / 255, 20 / 255, 32 / 255],
  switchTitle: "Airplane mode",
  searchPrompt: "Search",
  uploadFilename: "OneLight.mov",
  cardTitle: "One Light",
  cardChip: "Collected",
  cardBarcode: "ONE LIGHT",
  focusLabel: "Focus",
  segments: ["Day", "Dusk", "Night"],
};

const CURVES = ["linear", "easeInOut", "pulse", "spring"];
const DIRECTIONS = ["clockwise", "counterClockwise"];
const CORNERS = ["sharp", "rounded", "capsule", "continuous"];
const GROUNDS = ["oled", "graphite", "midnight"];
const PRESETS = ["spectrum", "aurora", "sunset", "ocean", "monoWhite", "candy", "ember"];

export const CAPTIONS = [
  "01 Glow Switch",
  "02 Glow Search",
  "03 Glow Upload",
  "04 Glow Slider",
  "05 Holo Pass",
  "06 Glow Stepper",
  "07 Glow Rating",
  "08 Glow Segmented",
  "09 Glow Focus",
];

export const DEMO_DURATION = 4;

function rgb255(r, g, b) {
  return [r / 255, g / 255, b / 255];
}

const STOPS = {
  aurora: [rgb255(124, 255, 178), rgb255(92, 225, 230), rgb255(122, 162, 255), rgb255(199, 125, 255)],
  sunset: [rgb255(255, 184, 107), rgb255(255, 107, 107), rgb255(255, 77, 141), rgb255(122, 92, 255)],
  ocean: [rgb255(127, 219, 255), rgb255(61, 139, 255), rgb255(27, 77, 140), rgb255(165, 243, 252)],
  monoWhite: [rgb255(255, 255, 255), rgb255(244, 244, 245)],
  candy: [rgb255(255, 138, 212), rgb255(255, 209, 102), rgb255(124, 255, 178), rgb255(138, 180, 255)],
  ember: [rgb255(255, 176, 32), rgb255(255, 90, 31), rgb255(225, 29, 72), rgb255(251, 191, 36)],
};

const CUSTOM_FALLBACK = [rgb255(255, 80, 160), rgb255(80, 200, 255)];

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

export function atan(x) {
  if (!Number.isFinite(x)) {
    if (x > 0) return HALF_PI;
    if (x < 0) return -HALF_PI;
    return 0;
  }
  const negative = x < 0;
  let z = Math.abs(x);
  let complement = false;
  if (z > 1) {
    z = 1 / z;
    complement = true;
  }
  for (let i = 0; i < 3; i += 1) {
    const denom = 1 + Math.sqrt(1 + z * z);
    z /= denom;
  }
  const z2 = z * z;
  let p = -1 / 23;
  p = 1 / 21 + z2 * p;
  p = -1 / 19 + z2 * p;
  p = 1 / 17 + z2 * p;
  p = -1 / 15 + z2 * p;
  p = 1 / 13 + z2 * p;
  p = -1 / 11 + z2 * p;
  p = 1 / 9 + z2 * p;
  p = -1 / 7 + z2 * p;
  p = 1 / 5 + z2 * p;
  p = -1 / 3 + z2 * p;
  p = 1 + z2 * p;
  let angle = z * p * 8;
  if (complement) angle = HALF_PI - angle;
  return negative ? -angle : angle;
}

export function atan2(y, x) {
  if (!Number.isFinite(x) || !Number.isFinite(y)) return 0;
  if (x === 0 && y === 0) return 0;
  if (x > 0) return atan(y / x);
  if (x < 0 && y >= 0) return atan(y / x) + PI;
  if (x < 0 && y < 0) return atan(y / x) - PI;
  return y > 0 ? HALF_PI : -HALF_PI;
}

export function clamp(x, lo, hi) {
  const a = Math.min(lo, hi);
  const b = Math.max(lo, hi);
  if (!Number.isFinite(x)) return a;
  return Math.min(Math.max(x, a), b);
}

export function clamp01(x) {
  return clamp(x, 0, 1);
}

export function lerp(a, b, t) {
  return a + (b - a) * t;
}

export function fract(x) {
  if (!Number.isFinite(x)) return 0;
  return x - Math.floor(x);
}

export function wrap(angle) {
  return fract(angle * INV_TWO_PI) * TWO_PI;
}

export function wrapSigned(angle) {
  const w = wrap(angle);
  return w > PI ? w - TWO_PI : w;
}

export function unit(curve, x) {
  const t = clamp01(x);
  if (curve === "linear") return t;
  if (curve === "easeInOut") return 0.5 - 0.5 * cos(PI * t);
  if (curve === "pulse") return t * t * (3 - 2 * t);
  const wobble = sin(4 * PI * (t - 0.5)) * 0.08 * sin(PI * t);
  return t + wobble;
}

export function breath(turns) {
  const frac = fract(turns);
  return 0.55 + 0.45 * (0.5 - 0.5 * cos(TWO_PI * frac));
}

function lerpRGB(a, b, t) {
  return [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
}

function hsvToRGB(h, s, v) {
  const hue = fract(h);
  const sat = clamp01(s);
  const val = clamp01(v);
  const scaled = hue * 6;
  const sector = Math.floor(scaled) % 6;
  const f = scaled - Math.floor(scaled);
  const p = val * (1 - sat);
  const q = val * (1 - f * sat);
  const t = val * (1 - (1 - f) * sat);
  if (sector === 0) return [val, t, p];
  if (sector === 1) return [q, val, p];
  if (sector === 2) return [p, val, t];
  if (sector === 3) return [p, q, val];
  if (sector === 4) return [t, p, val];
  return [val, p, q];
}

function rgbToHSV(color) {
  const r = clamp01(color[0]);
  const g = clamp01(color[1]);
  const b = clamp01(color[2]);
  const maxC = Math.max(r, g, b);
  const minC = Math.min(r, g, b);
  const d = maxC - minC;
  const v = maxC;
  const s = maxC === 0 ? 0 : d / maxC;
  let h = 0;
  if (d !== 0) {
    if (maxC === r) h = fract(((g - b) / d) / 6);
    else if (maxC === g) h = fract(((b - r) / d + 2) / 6);
    else h = fract(((r - g) / d + 4) / 6);
  }
  return { h, s, v };
}

function gradient(stops, position) {
  const colors = stops.length ? stops : CUSTOM_FALLBACK;
  const count = colors.length;
  const scaled = fract(position) * count;
  const index = Math.floor(scaled) % count;
  const next = (index + 1) % count;
  const local = scaled - index;
  return lerpRGB(colors[index], colors[next], local);
}

export function sampleColor(palette, position, hueShift, saturation, custom) {
  const p = fract(position);
  const shift = fract(hueShift);
  const satScale = clamp(Number.isFinite(saturation) ? saturation : 0, 0, 1);
  if (palette === "spectrum") return hsvToRGB(fract(p + shift), satScale, 1);
  const stops = palette === "custom" ? sanitize(custom, "custom") : STOPS[palette];
  const mixed = gradient(stops, p);
  const hsv = rgbToHSV(mixed);
  hsv.h = fract(hsv.h + shift);
  hsv.s = clamp01(hsv.s * satScale);
  return hsvToRGB(hsv.h, hsv.s, hsv.v);
}

function finite(value, fallback) {
  return Number.isFinite(value) ? value : fallback;
}

function copyColors(colors) {
  return colors.map((c) => [c[0], c[1], c[2]]);
}

export function sanitize(colors, palette) {
  let cleaned = (colors || [])
    .filter((c) => Number.isFinite(c[0]) && Number.isFinite(c[1]) && Number.isFinite(c[2]))
    .map((c) => [clamp01(c[0]), clamp01(c[1]), clamp01(c[2])]);
  if (palette === "custom") {
    if (cleaned.length > 8) cleaned = cleaned.slice(0, 8);
    let index = 0;
    while (cleaned.length < 2) {
      cleaned.push(CUSTOM_FALLBACK[index % CUSTOM_FALLBACK.length].slice());
      index += 1;
    }
  } else if (cleaned.length > 8) {
    cleaned = cleaned.slice(0, 8);
  }
  if (!cleaned.length) cleaned = copyColors(CUSTOM_FALLBACK);
  return cleaned;
}

function baseConfig(patch) {
  return {
    palette: "spectrum",
    customColors: copyColors(CUSTOM_FALLBACK),
    startHue: 0,
    hueShiftPerSecond: TUNING.defaultHueShift,
    lineWidth: TUNING.defaultLineWidth,
    bloomRadius: TUNING.defaultBloomRadius,
    bloomOpacity: TUNING.defaultBloomOpacity,
    haloLength: TUNING.defaultHaloLength,
    lightCount: TUNING.defaultLights,
    rotationSpeed: TUNING.defaultSpeed,
    direction: "clockwise",
    curve: "linear",
    idleIntensity: TUNING.defaultIdle,
    activeIntensity: TUNING.defaultActive,
    saturation: TUNING.defaultSaturation,
    background: "oled",
    cornerStyle: "continuous",
    tiltReactive: true,
    reducedMotionPeriod: TUNING.pulsePeriod,
    ...patch,
  };
}

export function presetConfiguration(name) {
  switch (name) {
    case "aurora":
      return baseConfig({
        palette: "aurora",
        customColors: copyColors(STOPS.aurora),
        hueShiftPerSecond: 0.02,
        bloomRadius: 16,
        bloomOpacity: 0.7,
        haloLength: 0.48,
        lightCount: 2,
        rotationSpeed: 0.18,
        curve: "easeInOut",
      });
    case "sunset":
      return baseConfig({
        palette: "sunset",
        customColors: copyColors(STOPS.sunset),
        startHue: 0.02,
        bloomRadius: 14,
        haloLength: 0.3,
        lightCount: 1,
        rotationSpeed: 0.22,
        curve: "easeInOut",
        cornerStyle: "rounded",
      });
    case "ocean":
      return baseConfig({
        palette: "ocean",
        customColors: copyColors(STOPS.ocean),
        bloomRadius: 18,
        bloomOpacity: 0.66,
        haloLength: 0.55,
        lightCount: 2,
        rotationSpeed: 0.2,
        curve: "pulse",
        background: "midnight",
      });
    case "monoWhite":
      return baseConfig({
        palette: "monoWhite",
        customColors: copyColors(STOPS.monoWhite),
        lineWidth: 1.25,
        bloomRadius: 8,
        bloomOpacity: 0.4,
        haloLength: 0.42,
        lightCount: 1,
        rotationSpeed: 0.16,
        saturation: 0,
        cornerStyle: "rounded",
      });
    case "candy":
      return baseConfig({
        palette: "candy",
        customColors: copyColors(STOPS.candy),
        bloomRadius: 12,
        haloLength: 0.22,
        lightCount: 3,
        rotationSpeed: 0.4,
        curve: "spring",
        cornerStyle: "capsule",
      });
    case "ember":
      return baseConfig({
        palette: "ember",
        customColors: copyColors(STOPS.ember),
        lineWidth: 2,
        bloomRadius: 20,
        bloomOpacity: 0.78,
        haloLength: 0.36,
        lightCount: 1,
        rotationSpeed: 0.15,
        curve: "pulse",
        background: "graphite",
        cornerStyle: "rounded",
      });
    default:
      return baseConfig({ haloLength: 0.34, lightCount: 1, rotationSpeed: 0.25 });
  }
}

export function standardConfiguration() {
  return presetConfiguration("spectrum");
}

export function clampConfig(config) {
  const copy = {
    ...config,
    customColors: copyColors(config.customColors || []),
  };
  copy.startHue = fract(finite(copy.startHue, 0));
  copy.hueShiftPerSecond = clamp(finite(copy.hueShiftPerSecond, 0), TUNING.minHueShift, TUNING.maxHueShift);
  copy.lineWidth = clamp(finite(copy.lineWidth, TUNING.defaultLineWidth), TUNING.minLineWidth, TUNING.maxLineWidth);
  copy.bloomRadius = clamp(finite(copy.bloomRadius, TUNING.defaultBloomRadius), TUNING.minBloomRadius, TUNING.maxBloomRadius);
  copy.bloomOpacity = clamp(finite(copy.bloomOpacity, TUNING.defaultBloomOpacity), TUNING.minBloomOpacity, TUNING.maxBloomOpacity);
  copy.haloLength = clamp(finite(copy.haloLength, TUNING.defaultHaloLength), TUNING.minHaloLength, TUNING.maxHaloLength);
  if (copy.lightCount < TUNING.minLights) copy.lightCount = TUNING.minLights;
  else if (copy.lightCount > TUNING.maxLights) copy.lightCount = TUNING.maxLights;
  copy.rotationSpeed = clamp(finite(copy.rotationSpeed, TUNING.defaultSpeed), TUNING.minSpeed, TUNING.maxSpeed);
  copy.idleIntensity = clamp(finite(copy.idleIntensity, TUNING.defaultIdle), TUNING.minIntensity, TUNING.maxIntensity);
  copy.activeIntensity = clamp(finite(copy.activeIntensity, TUNING.defaultActive), TUNING.minIntensity, TUNING.maxIntensity);
  copy.saturation = clamp(finite(copy.saturation, TUNING.defaultSaturation), TUNING.minSaturation, TUNING.maxSaturation);
  copy.reducedMotionPeriod = clamp(finite(copy.reducedMotionPeriod, TUNING.pulsePeriod), TUNING.minPulsePeriod, TUNING.maxPulsePeriod);
  copy.customColors = sanitize(copy.customColors, copy.palette);
  return copy;
}

function makeRNG(seed) {
  let state = BigInt(seed);
  function next() {
    state = (state + 0x9e3779b97f4a7c15n) & MASK;
    let z = state;
    z = ((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n) & MASK;
    z = ((z ^ (z >> 27n)) * 0x94d049bb133111ebn) & MASK;
    return (z ^ (z >> 31n)) & MASK;
  }
  function uniform(lo, hi) {
    const unit = Number(next() >> 11n) / 2 ** 53;
    return lo + (hi - lo) * unit;
  }
  return { next, uniform };
}

export function randomized(seed) {
  const rng = makeRNG(seed);
  let config = presetConfiguration(PRESETS[Number(rng.next() % BigInt(PRESETS.length))]);
  config.lineWidth = rng.uniform(TUNING.minLineWidth, TUNING.maxLineWidth);
  config.bloomRadius = rng.uniform(TUNING.minBloomRadius, TUNING.maxBloomRadius);
  config.bloomOpacity = rng.uniform(TUNING.minBloomOpacity, TUNING.maxBloomOpacity);
  config.haloLength = rng.uniform(TUNING.minHaloLength, TUNING.maxHaloLength);
  config.lightCount = TUNING.minLights + Number(rng.next() % BigInt(TUNING.maxLights));
  config.rotationSpeed = rng.uniform(TUNING.minSpeed, TUNING.maxSpeed);
  config.direction = (rng.next() & 1n) === 0n ? "clockwise" : "counterClockwise";
  config.curve = CURVES[Number(rng.next() % BigInt(CURVES.length))];
  config.idleIntensity = rng.uniform(0, 1);
  config.activeIntensity = rng.uniform(0, 1);
  config.saturation = rng.uniform(0, 1);
  config.startHue = rng.uniform(0, 1);
  config.hueShiftPerSecond = rng.uniform(TUNING.minHueShift, TUNING.maxHueShift);
  config.tiltReactive = (rng.next() & 1n) === 0n;
  config.background = GROUNDS[Number(rng.next() % BigInt(GROUNDS.length))];
  config.cornerStyle = CORNERS[Number(rng.next() % BigInt(CORNERS.length))];
  config.reducedMotionPeriod = rng.uniform(TUNING.minPulsePeriod, TUNING.maxPulsePeriod);
  if ((rng.next() & 3n) === 0n) {
    config.palette = "custom";
    const count = 2 + Number(rng.next() % 7n);
    config.customColors = [];
    for (let i = 0; i < count; i += 1) {
      config.customColors.push([rng.uniform(0, 1), rng.uniform(0, 1), rng.uniform(0, 1)]);
    }
  }
  return clampConfig(config);
}

export function backgroundTone(name) {
  if (name === "graphite") return TUNING.graphite.slice();
  if (name === "midnight") return TUNING.midnight.slice();
  return TUNING.surface.slice();
}

function positive(value) {
  if (!Number.isFinite(value) || value <= 0) return 1;
  return value;
}

export function periodOf(configuration, reduceMotion = false) {
  const config = clampConfig(configuration);
  if (reduceMotion || Math.abs(config.rotationSpeed) < 1e-6) return config.reducedMotionPeriod;
  return 1 / Math.abs(config.rotationSpeed);
}

export function signedSpeed(configuration) {
  const config = clampConfig(configuration);
  const sign = config.direction === "clockwise" ? 1 : -1;
  return sign * config.rotationSpeed;
}

export function orbitAngle(configuration, time, reduceMotion) {
  if (reduceMotion) return 0;
  const speed = signedSpeed(configuration);
  if (Math.abs(speed) < 1e-9) return 0;
  const t = Number.isFinite(time) ? time : 0;
  const turns = speed * t;
  const base = Math.floor(turns);
  const frac = turns - base;
  const eased = unit(clampConfig(configuration).curve, frac);
  return wrap((base + eased) * TWO_PI);
}

export function haloOpacity(configuration, time, reduceMotion, active) {
  const config = clampConfig(configuration);
  const level = active ? config.activeIntensity : config.idleIntensity;
  const t = Number.isFinite(time) ? time : 0;
  if (reduceMotion) return level * breath(t / config.reducedMotionPeriod);
  if (config.curve === "pulse" && Math.abs(config.rotationSpeed) >= 1e-9) {
    return level * breath(signedSpeed(config) * t);
  }
  return level;
}

export function hueShiftOf(configuration, time, reduceMotion) {
  const config = clampConfig(configuration);
  if (reduceMotion) return config.startHue;
  const t = Number.isFinite(time) ? time : 0;
  return fract(config.startHue + config.hueShiftPerSecond * t);
}

export function cornerOf(style, width, height, requested) {
  const w = positive(width);
  const h = positive(height);
  const cap = Math.min(w, h) / 2;
  const ask = Number.isFinite(requested) ? requested : TUNING.defaultRadius;
  if (style === "sharp") return { radius: 0, continuous: false };
  if (style === "capsule") return { radius: cap, continuous: false };
  if (style === "continuous") return { radius: clamp(ask, 0, cap), continuous: true };
  return { radius: clamp(ask, 0, cap), continuous: false };
}

export function perimeterOf(width, height, radius) {
  const w = positive(width);
  const h = positive(height);
  const r = clamp(Number.isFinite(radius) ? radius : 0, 0, Math.min(w, h) / 2);
  const straight = 2 * (w - 2 * r + (h - 2 * r));
  return straight + TWO_PI * r;
}

export function topPoint(fraction, width, height, radius) {
  const w = positive(width);
  const h = positive(height);
  const r = clamp(Number.isFinite(radius) ? radius : 0, 0, Math.min(w, h) / 2);
  const u = clamp01(Number.isFinite(fraction) ? fraction : 0);
  const span = Math.max(w - 2 * r, 0);
  return { x: r + u * span, y: 0 };
}

export function angleOf(point, width, height) {
  const w = positive(width);
  const h = positive(height);
  return atan2(point.y - h / 2, point.x - w / 2);
}

function stopsAlong(start, sweep, profile, intensity, palette, hueShift, saturation, custom) {
  const n = TUNING.colorStopCount;
  const full = Math.abs(sweep) >= TWO_PI - 1e-6;
  const stops = [];
  for (let i = 0; i < n; i += 1) {
    const s = n === 1 ? 0 : i / (n - 1);
    const turn = fract((start + sweep * s) / TWO_PI);
    const color = sampleColor(palette, turn, hueShift, saturation, custom);
    let edge = 1;
    if (!full) edge = profile === "comet" ? s : sin(PI * s);
    stops.push({ position: s, color, opacity: edge * intensity });
  }
  return stops;
}

export function pose(options) {
  const config = clampConfig(options.configuration);
  const time = options.time;
  const width = options.width;
  const height = options.height;
  const active = options.active !== false;
  const reduceMotion = options.reduceMotion === true;
  const placement = options.placement || { kind: "orbit" };
  const profile = options.profile || "orbit";
  const requestedRadius = options.requestedRadius ?? TUNING.defaultRadius;
  const resolved = cornerOf(config.cornerStyle, width, height, requestedRadius);
  const per = perimeterOf(width, height, resolved.radius);
  const level = haloOpacity(config, time, reduceMotion, active);
  const shift = hueShiftOf(config, time, reduceMotion);
  const travel = orbitAngle(config, time, reduceMotion);
  const full = TWO_PI * config.haloLength;
  const sweep = options.sweepOverride ?? full;
  const count = config.lightCount;
  const step = TWO_PI / count;
  const arcs = [];
  for (let index = 0; index < count; index += 1) {
    let center;
    let arcSweep;
    if (placement.kind === "anchored") {
      const head = Number.isFinite(placement.anchor) ? placement.anchor : 0;
      arcSweep = sweep;
      center = profile === "comet" ? head - sweep * 0.5 + index * step : head + index * step;
    } else {
      center = travel + index * step;
      arcSweep = sweep;
    }
    const start = center - arcSweep * 0.5;
    arcs.push({
      index,
      startAngle: wrap(start),
      sweep: arcSweep,
      intensity: level,
      stops: stopsAlong(start, arcSweep, profile, level, config.palette, shift, config.saturation, config.customColors),
    });
  }
  const veil = reduceMotion ? breath((Number.isFinite(time) ? time : 0) / config.reducedMotionPeriod) : 1;
  return {
    arcs,
    lineWidth: config.lineWidth,
    bloomRadius: config.bloomRadius,
    bloomOpacity: config.bloomOpacity * level,
    cornerRadius: resolved.radius,
    continuous: resolved.continuous,
    opacity: veil,
    perimeter: per,
    background: backgroundTone(config.background),
  };
}

export function trackPose(options) {
  const config = clampConfig(options.configuration);
  const resolved = cornerOf(config.cornerStyle, options.width, options.height, options.requestedRadius ?? TUNING.defaultRadius);
  const headU = clamp01(Number.isFinite(options.headFraction) ? options.headFraction : 0);
  const explicit = options.tailFraction ?? Math.max(0, headU - config.haloLength);
  const tailU = clamp(Number.isFinite(explicit) ? explicit : 0, 0, headU);
  const head = angleOf(topPoint(headU, options.width, options.height, resolved.radius), options.width, options.height);
  const tail = angleOf(topPoint(tailU, options.width, options.height, resolved.radius), options.width, options.height);
  let sweep = wrapSigned(head - tail);
  if (Math.abs(sweep) < TUNING.thumbGlow) sweep = TUNING.thumbGlow;
  const profile = options.profile || "comet";
  const anchor = profile === "comet" ? head : tail + sweep / 2;
  return pose({
    ...options,
    configuration: config,
    placement: { kind: "anchored", anchor },
    profile,
    sweepOverride: Math.abs(sweep),
  });
}

function arcPoint(cx, cy, radius, from, u) {
  const a = from + u * HALF_PI;
  return { x: cx + radius * cos(a), y: cy + radius * sin(a) };
}

function section(index, u, width, height, radius) {
  const w = width;
  const h = height;
  const r = radius;
  if (index === 0) return { x: r + u * Math.max(w - 2 * r, 0), y: 0 };
  if (index === 1) return arcPoint(w - r, r, r, -HALF_PI, u);
  if (index === 2) return { x: w, y: r + u * Math.max(h - 2 * r, 0) };
  if (index === 3) return arcPoint(w - r, h - r, r, 0, u);
  if (index === 4) return { x: w - r - u * Math.max(w - 2 * r, 0), y: h };
  if (index === 5) return arcPoint(r, h - r, r, HALF_PI, u);
  if (index === 6) return { x: 0, y: h - r - u * Math.max(h - 2 * r, 0) };
  return arcPoint(r, r, r, PI, u);
}

export function pointAt(distance, width, height, radius) {
  const w = positive(width);
  const h = positive(height);
  const r = clamp(Number.isFinite(radius) ? radius : 0, 0, Math.min(w, h) / 2);
  const top = Math.max(w - 2 * r, 0);
  const side = Math.max(h - 2 * r, 0);
  const corner = HALF_PI * r;
  const lengths = [top, corner, side, corner, top, corner, side, corner];
  const total = lengths.reduce((a, b) => a + b, 0);
  let remaining = total <= 0 ? 0 : fract(distance / total) * total;
  for (let index = 0; index < lengths.length; index += 1) {
    const length = lengths[index];
    if (remaining <= length || index === lengths.length - 1) {
      const u = length <= 0 ? 0 : remaining / length;
      return section(index, clamp01(u), w, h, r);
    }
    remaining -= length;
  }
  return { x: r, y: 0 };
}

export function edgeSamples(width, height, radius, count = TUNING.edgeSamples) {
  const w = positive(width);
  const h = positive(height);
  const r = clamp(Number.isFinite(radius) ? radius : 0, 0, Math.min(w, h) / 2);
  const n = Math.max(count, 4);
  const per = perimeterOf(w, h, r);
  const samples = [];
  for (let i = 0; i < n; i += 1) {
    const point = pointAt(per * (i / n), w, h, r);
    samples.push({ x: point.x, y: point.y, angle: atan2(point.y - h / 2, point.x - w / 2) });
  }
  return samples;
}

export function arcPosition(angle, start, sweep) {
  let origin = start;
  let span = sweep;
  if (span < 0) {
    origin = start + span;
    span = -span;
  }
  if (span <= 1e-9) return null;
  const d = wrap(angle - origin);
  if (span >= TWO_PI - 1e-6) return wrap(angle - start) / TWO_PI;
  if (d > span + 1e-9) return null;
  return d / span;
}

function interpolate(stops, position) {
  if (!stops.length) return { position: 0, color: [0, 0, 0], opacity: 0 };
  if (stops.length === 1 || position <= stops[0].position) return stops[0];
  for (let index = 1; index < stops.length; index += 1) {
    const b = stops[index];
    const a = stops[index - 1];
    if (position <= b.position) {
      const span = b.position - a.position;
      const t = span === 0 ? 0 : (position - a.position) / span;
      return { position, color: lerpRGB(a.color, b.color, t), opacity: lerp(a.opacity, b.opacity, t) };
    }
  }
  return stops[stops.length - 1];
}

export function sampleAngle(angle, arcs) {
  let best = null;
  for (const arc of arcs) {
    const s = arcPosition(angle, arc.startAngle, arc.sweep);
    if (s == null) continue;
    const stop = interpolate(arc.stops, s);
    if (!best || stop.opacity > best.opacity) best = stop;
  }
  return best || { position: 0, color: [0, 0, 0], opacity: 0 };
}

export function controlBox(id) {
  switch (id) {
    case 1: return { width: 84, height: 32, radius: 16 };
    case 2: return { width: 96, height: 40, radius: 14 };
    case 3: return { width: 96, height: 36, radius: 10 };
    case 4: return { width: 96, height: 32, radius: 16 };
    case 5: return { width: TUNING.cellWidth, height: TUNING.controlHeight, radius: 22 };
    case 6: return { width: 96, height: 40, radius: 20 };
    case 7: return { width: 96, height: 32, radius: 8 };
    case 8: return { width: 96, height: 36, radius: 12 };
    default: return { width: 78, height: 78, radius: 39 };
  }
}

export function gridCells() {
  return CAPTIONS.map((caption, index) => {
    const column = index % TUNING.columns;
    const row = Math.floor(index / TUNING.columns);
    const x = TUNING.marginX + column * (TUNING.cellWidth + TUNING.gapX);
    const y = TUNING.gridTop + row * (TUNING.cellHeight + TUNING.gapY);
    return {
      id: index + 1,
      caption,
      x,
      y,
      width: TUNING.cellWidth,
      height: TUNING.controlHeight,
      captionY: y + TUNING.controlHeight + TUNING.captionGap,
    };
  });
}

function timerState(elapsed, duration = TUNING.timerDuration) {
  const safe = Number.isFinite(duration) && duration > 0 ? duration : TUNING.timerDuration;
  const e = Number.isFinite(elapsed) ? Math.max(0, elapsed) : 0;
  const remaining = Math.max(0, safe - e);
  const completed = remaining <= 1e-9;
  const displaySeconds = completed ? 0 : Math.max(0, Math.ceil(remaining - 1e-10));
  const minutes = Math.floor(displaySeconds / 60);
  const remain = displaySeconds % 60;
  const label = `${minutes}:${remain < 10 ? `0${remain}` : remain}`;
  return {
    remaining,
    completed,
    displaySeconds,
    label,
    showsCheck: completed,
    ringFraction: completed ? 0 : remaining / safe,
    spoken: completed ? "Complete" : `${displaySeconds} seconds remaining`,
  };
}

function roundHalfAway(x) {
  const negative = x < 0;
  const rounded = Math.floor(Math.abs(x) + 0.5);
  return negative ? -rounded : rounded;
}

export function demoFrame(time, configuration = standardConfiguration(), reduceMotion = false) {
  const config = clampConfig(configuration);
  const t = Number.isFinite(time) ? time : 0;
  const phase = reduceMotion ? 0 : fract(t / DEMO_DURATION);
  const turn = TWO_PI * phase;
  const uploadProgress = 0.22 + 0.56 * (0.5 - 0.5 * cos(turn));
  const tiltX = sin(turn) * 0.85;
  const tiltY = cos(turn) * 0.35;
  const upload = clamp01(uploadProgress);
  const slider = 72 / TUNING.sliderMax;
  const rating = 4;
  const segment = { start: 1 / 3, end: 2 / 3 };
  const orbHue = config.tiltReactive ? fract(0.62 + 0.22 * clamp(tiltX, -1, 1) + 0.08 * clamp(tiltY, -1, 1)) : 0;
  const timer = timerState(Math.min(Math.max(t, 0), TUNING.timerDuration));
  const poses = [];
  for (let id = 1; id <= 9; id += 1) {
    const box = controlBox(id);
    if (id === 3) {
      poses.push(trackPose({
        configuration: config, time: t, width: box.width, height: box.height,
        headFraction: upload, active: true, reduceMotion, requestedRadius: box.radius,
      }));
    } else if (id === 4) {
      poses.push(trackPose({
        configuration: config, time: t, width: box.width, height: box.height,
        headFraction: slider, active: true, reduceMotion, requestedRadius: box.radius,
      }));
    } else if (id === 7) {
      poses.push(trackPose({
        configuration: config, time: t, width: box.width, height: box.height,
        headFraction: rating / 5, active: true, reduceMotion, profile: "sweep", requestedRadius: box.radius,
      }));
    } else if (id === 8) {
      const span = (segment.end - segment.start) * config.haloLength;
      poses.push(trackPose({
        configuration: config, time: t, width: box.width, height: box.height,
        headFraction: segment.end, tailFraction: segment.end - span,
        active: true, reduceMotion, profile: "sweep", requestedRadius: box.radius,
      }));
    } else if (id === 9) {
      poses.push(pose({
        configuration: { ...config, cornerStyle: "capsule" },
        time: t, width: box.width, height: box.height, active: true, reduceMotion,
        requestedRadius: box.radius,
      }));
    } else {
      poses.push(pose({
        configuration: config, time: t, width: box.width, height: box.height,
        active: true, reduceMotion, requestedRadius: box.radius,
      }));
    }
  }
  return {
    time: t,
    configuration: config,
    reduceMotion,
    upload,
    slider,
    orbHue,
    timer,
    tiltX,
    tiltY,
    poses,
    cells: gridCells(),
    rating,
    segmentSelection: 1,
  };
}

export function barcodeBits(text = TUNING.cardBarcode, count = 32) {
  let hash = 0x6F4E4520n;
  for (const byte of new TextEncoder().encode(text)) {
    hash = (hash * 0x100000001B3n) & MASK;
    hash ^= BigInt(byte);
  }
  let x = hash;
  const out = [];
  for (let i = 0; i < count; i += 1) {
    x = (x * 6364136223846793005n + 1n) & MASK;
    out.push(Number((x >> 33n) & 1n));
  }
  return out;
}

export function starColor(index) {
  return sampleColor("spectrum", index / TUNING.starCount, 0, 1, []);
}

function fmt(x) {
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

function rgbText(color) {
  return `${fmt(color[0])} ${fmt(color[1])} ${fmt(color[2])}`;
}

function arcLine(name, drawn) {
  const arc = drawn.arcs[0];
  const stop = arc.stops[0];
  return `${name} ${drawn.arcs.length} ${fmt(arc.startAngle)} ${fmt(arc.sweep)} ${fmt(arc.intensity)} ${fmt(stop.opacity)} ${rgbText(stop.color)} ${fmt(drawn.cornerRadius)} ${fmt(drawn.perimeter)}`;
}

function configsEqual(a, b) {
  const keys = Object.keys(a);
  if (keys.length !== Object.keys(b).length) return false;
  for (const key of keys) {
    if (key === "customColors") {
      if (a.customColors.length !== b.customColors.length) return false;
      for (let i = 0; i < a.customColors.length; i += 1) {
        if (a.customColors[i].some((channel, n) => channel !== b.customColors[i][n])) return false;
      }
    } else if (a[key] !== b[key]) return false;
  }
  return true;
}

export function goldenTrace() {
  const lines = ["v1"];
  const standard = clampConfig(standardConfiguration());
  lines.push(`period ${fmt(periodOf(standard))} pulse ${fmt(standard.reducedMotionPeriod)}`);
  lines.push(`sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`);
  lines.push(`atan ${fmt(atan(0))} ${fmt(atan(1))} ${fmt(atan2(-1, -1))}`);
  for (const palette of ["spectrum", "aurora", "monoWhite", "ember"]) {
    for (const position of [0, 0.5, 1]) {
      const color = sampleColor(palette, position, 0.1, 1, []);
      lines.push(`swatch ${palette} ${fmt(position)} ${rgbText(color)}`);
    }
  }
  lines.push(`shift ${rgbText(sampleColor("spectrum", 0, 0.25, 0.5, []))}`);
  const wide = standardConfiguration();
  wide.lineWidth = 9;
  wide.haloLength = -1;
  wide.lightCount = 0;
  wide.rotationSpeed = 8;
  wide.bloomOpacity = 4;
  wide.saturation = 3;
  wide.customColors = Array.from({ length: 10 }, () => [2, -1, NaN]);
  wide.palette = "custom";
  const clamped = clampConfig(wide);
  lines.push(`clamp ${fmt(clamped.lineWidth)} ${fmt(clamped.haloLength)} ${clamped.lightCount} ${fmt(clamped.rotationSpeed)} ${fmt(clamped.bloomOpacity)} ${fmt(clamped.saturation)} ${clamped.customColors.length}`);
  const orbit = pose({ configuration: standard, time: 0.3, width: 120, height: 48, requestedRadius: 16 });
  lines.push(arcLine("orbit", orbit));
  const later = pose({ configuration: standard, time: 0.3 + periodOf(standard), width: 120, height: 48, requestedRadius: 16 });
  lines.push(arcLine("later", later));
  const reverse = { ...standard, direction: "counterClockwise", hueShiftPerSecond: 0, customColors: copyColors(standard.customColors) };
  const back = pose({ configuration: reverse, time: 0.3, width: 120, height: 48, requestedRadius: 16 });
  lines.push(arcLine("back", back));
  const still = pose({ configuration: standard, time: 0.4, width: 120, height: 48, active: false, reduceMotion: true, requestedRadius: 16 });
  const stillLater = pose({ configuration: standard, time: 0.4 + standard.reducedMotionPeriod, width: 120, height: 48, active: false, reduceMotion: true, requestedRadius: 16 });
  lines.push(`still ${fmt(still.arcs[0].startAngle)} ${fmt(still.opacity)} ${fmt(stillLater.opacity)}`);
  const samples = edgeSamples(80, 36, 12, 8);
  lines.push(samples.map((s) => `${fmt(s.x)} ${fmt(s.y)} ${fmt(s.angle)}`).join(" | "));
  const sharp = cornerOf("sharp", 100, 40, 16);
  const cap = cornerOf("capsule", 100, 40, 16);
  lines.push(`corner ${fmt(sharp.radius)} ${fmt(cap.radius)} ${fmt(perimeterOf(100, 40, 0))} ${fmt(perimeterOf(100, 40, cap.radius))}`);
  const timer0 = timerState(0);
  const timerMid = timerState(2.5);
  const timerDone = timerState(5);
  const timerHeld = timerState(6);
  lines.push(`timer 0 ${timer0.label} ${timer0.completed ? 1 : 0} ${fmt(timer0.ringFraction)}`);
  lines.push(`timer 2.5 ${timerMid.label} ${timerMid.displaySeconds} ${fmt(timerMid.remaining)}`);
  lines.push(`timer 5 ${timerDone.label} ${timerDone.showsCheck ? 1 : 0} ${timerDone.spoken}`);
  lines.push(`timer 6 ${timerHeld.label} ${timerHeld.completed ? 1 : 0}`);
  lines.push("step 1 0 1");
  lines.push("step 3 0 3");
  const midPulse = sin(PI * (TUNING.stepperFlip / 2) / TUNING.stepperFlip);
  lines.push(`flip ${fmt(0)} ${fmt(midPulse)} ${fmt(0)}`);
  lines.push("rate 3 of 5 stars 1 0 0.40000000");
  lines.push("rate0 0");
  lines.push("seg Dusk, 2 of 3 0.50000000");
  lines.push("seg 2 Night");
  lines.push(`slide ${fmt(0.5 / 3)} ${fmt(2.5 / 3)}`);
  lines.push(`upload ${roundHalfAway(1 * 100)} ${roundHalfAway(0)} 100 0`);
  const card = fract(0.62 + 0.22 * 0.5);
  const clampedCard = fract(0.62 + 0.22 * 1 + 0.08 * -1);
  lines.push(`card ${fmt(card)} ${fmt(0)} ${fmt(clampedCard)}`);
  lines.push("switch On 1 search 0 1");
  const roll = randomized(11);
  const again = randomized(11);
  lines.push(`rand ${roll.palette} ${fmt(roll.lineWidth)} ${roll.lightCount} ${fmt(roll.rotationSpeed)} ${roll.curve} ${roll.cornerStyle} ${roll.customColors.length} ${configsEqual(again, roll) ? 1 : 0}`);
  const demo = demoFrame(0.5);
  lines.push(`demo ${demo.timer.label} ${fmt(demo.upload)} ${fmt(demo.orbHue)} ${fmt(demo.slider)} ${demo.poses.length}`);
  lines.push(arcLine("demo0", demo.poses[0]));
  lines.push(arcLine("demo3", demo.poses[3]));
  lines.push(`bits ${barcodeBits().join("")}`);
  lines.push(`captions ${CAPTIONS.join("|")}`);
  return `${lines.join("\n")}\n`;
}

export const DEMO_STILLS = [
  { name: "Spectrum", time: 0.7, preset: "spectrum" },
  { name: "Settings", settings: true },
  { name: "Sunset", time: 1.4, preset: "sunset" },
  { name: "Ocean", time: 2.1, preset: "ocean" },
  { name: "Reduce Motion", time: 1.1, preset: "spectrum", reduceMotion: true },
  { name: "Complete", time: 5, preset: "ember" },
];
