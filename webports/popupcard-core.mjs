// Port of PopUpCardCore. Constants match PopUpCardTuning.swift and PopUpCardGeometry.swift.
// The golden trace matches Tests/PopUpCardCoreTests/Fixtures/golden-trace.txt.

const MASK = (1n << 64n) - 1n;
const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / TWO_PI;

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  pageWidth: 176,
  pageHeight: 250,
  paperThickness: 1.15,
  coverThickness: 2.4,
  defaultSeed: 0xc4a2d00dn,
  flickerSalt: 0x51f1c4e2n,
  snowSalt: 0x5a0f11a4n,
  maxFrame: 0.1,
  substep: 1 / 240,
  dragSpan: 220,
  openSnap: 0.55,
  openDuration: 2.35,
  closeDuration: 1.15,
  pullStiffness: 86,
  pullDamping: 0.34,
  pullWobble: 0.085,
  inkDuration: 2.6,
  snowMax: 86,
  snowFall: 28,
  snowDrift: 7,
  windowCount: 7,
  flickerStart: 0.18,
  flickerGap: 0.22,
  lampAngleDefault: 0.72,
  shadowDefault: 0.72,
  snowDefault: 0.7,
  recipientDefault: "Gurinder",
  christmasMessage: "Merry Christmas, Gurinder. Here's to a whimsical year.",
  genericMessage: "Hello, Gurinder. Here's to a whimsical year.",
};

export const LAYERS = {
  villageNight: [
    { id: "sky", kind: "parallel", distance: 8, height: 118, width: 168, foot: 74, stack: 0 },
    { id: "hills", kind: "parallel", distance: 28, height: 56, width: 166, foot: 58, stack: 1 },
    { id: "village", kind: "parallel", distance: 48, height: 72, width: 164, foot: 46, stack: 2 },
    { id: "tree", kind: "vFold", distance: 34, height: 142, width: 92, foot: 40, stack: 3 },
    { id: "sleigh", kind: "parallel", distance: 16, height: 18, width: 48, foot: 188, stack: 4 },
    { id: "foreground", kind: "parallel", distance: 70, height: 58, width: 168, foot: 10, stack: 5 },
  ],
  snowyForest: [
    { id: "sky", kind: "parallel", distance: 8, height: 114, width: 166, foot: 76, stack: 0 },
    { id: "hills", kind: "parallel", distance: 26, height: 52, width: 166, foot: 60, stack: 1 },
    { id: "village", kind: "parallel", distance: 46, height: 68, width: 162, foot: 48, stack: 2 },
    { id: "tree", kind: "vFold", distance: 32, height: 150, width: 98, foot: 36, stack: 3 },
    { id: "sleigh", kind: "parallel", distance: 16, height: 16, width: 46, foot: 190, stack: 4 },
    { id: "foreground", kind: "parallel", distance: 68, height: 64, width: 168, foot: 8, stack: 5 },
  ],
  fireplace: [
    { id: "sky", kind: "parallel", distance: 10, height: 108, width: 164, foot: 78, stack: 0 },
    { id: "hills", kind: "parallel", distance: 30, height: 44, width: 160, foot: 64, stack: 1 },
    { id: "village", kind: "parallel", distance: 50, height: 78, width: 158, foot: 44, stack: 2 },
    { id: "tree", kind: "vFold", distance: 30, height: 108, width: 70, foot: 52, stack: 3 },
    { id: "sleigh", kind: "parallel", distance: 18, height: 16, width: 44, foot: 192, stack: 4 },
    { id: "foreground", kind: "parallel", distance: 72, height: 48, width: 164, foot: 12, stack: 5 },
  ],
};
LAYERS.generic = LAYERS.villageNight;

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

export function tan(x) {
  const c = cos(x);
  if (Math.abs(c) < 1e-15) return c >= 0 ? 1e15 : -1e15;
  return sin(x) / c;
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

export function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}
export function clamp01(x) {
  return clamp(x, 0, 1);
}
export function hypot(x, y) {
  return Math.sqrt(x * x + y * y);
}

function v(x, y, z) {
  return { x, y, z };
}
function add(a, b) {
  return v(a.x + b.x, a.y + b.y, a.z + b.z);
}
function sub(a, b) {
  return v(a.x - b.x, a.y - b.y, a.z - b.z);
}
function mul(a, s) {
  return v(a.x * s, a.y * s, a.z * s);
}
function dot(a, b) {
  return a.x * b.x + a.y * b.y + a.z * b.z;
}
function cross(a, b) {
  return v(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);
}
function length(a) {
  return Math.sqrt(a.x * a.x + a.y * a.y + a.z * a.z);
}

export function frontPoint(distance, y, cardAngle) {
  return v(distance * cos(cardAngle), y, distance * sin(cardAngle));
}

export function vFoldAngle(cardAngle) {
  return clamp(cardAngle, 0, PI) * 0.5;
}

export function vFoldRibTip(cardAngle, rib) {
  const theta = clamp(cardAngle, 0, PI);
  const r = Math.max(rib, 0);
  if (theta <= 1e-12) return v(0, r, 0);
  if (theta >= PI - 1e-9) return v(0, r, 0);
  const t = tan(theta * 0.5);
  const x = (2 * r) / (2 + t * t);
  const z = x * t;
  const y = r - x;
  return v(x, y, z);
}

export function parallelAttachment(distance, height) {
  const d = Math.max(distance, 0.5);
  const h = Math.max(height, 0.5);
  return (d * h) / (2 * d + h);
}

export function parallelTabLength(distance, height) {
  const d = Math.max(distance, 0.5);
  const h = Math.max(height, 0.5);
  const s = parallelAttachment(d, h);
  return hypot(d + s, h);
}

export function parallelAngle(cardAngle, distance, height) {
  const theta = clamp(cardAngle, 0, PI);
  if (theta <= 1e-12) return 0;
  if (theta >= PI - 1e-9) return HALF_PI;
  const d = Math.max(distance, 0.5);
  const h = Math.max(height, 0.5);
  const s = parallelAttachment(d, h);
  const len = parallelTabLength(d, h);
  const pull = frontPoint(s, 0, theta);
  const gap = (phi) => {
    const topX = d + h * cos(phi);
    const topZ = h * sin(phi);
    return hypot(topX - pull.x, topZ - pull.z) - len;
  };
  let lo = 0;
  let hi = HALF_PI;
  if (gap(lo) <= 0) return 0;
  if (gap(hi) >= 0) return HALF_PI;
  for (let i = 0; i < 48; i += 1) {
    const mid = (lo + hi) * 0.5;
    if (gap(mid) > 0) lo = mid;
    else hi = mid;
  }
  return (lo + hi) * 0.5;
}

export function layerAngle(spec, cardAngle) {
  if (spec.kind === "vFold") return vFoldAngle(cardAngle);
  return parallelAngle(cardAngle, spec.distance, spec.height);
}

function faceNormal(corners) {
  if (corners.length < 3) return v(0, 0, 1);
  const n = cross(sub(corners[1], corners[0]), sub(corners[2], corners[0]));
  const len = length(n);
  if (len < 1e-12) return v(0, 0, 1);
  return mul(n, 1 / len);
}

export function pose(spec, cardAngle, lampAngle, shadowStrength) {
  const theta = clamp(cardAngle, 0, PI);
  const angle = layerAngle(spec, theta);
  const y0 = spec.foot;
  const y1 = spec.foot + spec.width;
  let corners;
  let wing = [];
  if (spec.kind === "parallel") {
    const hinge = v(spec.distance, y0, 0);
    const hingeTop = v(spec.distance, y1, 0);
    const rise = v(spec.height * cos(angle), 0, spec.height * sin(angle));
    corners = [hinge, hingeTop, add(hingeTop, rise), add(hinge, rise)];
  } else {
    const dir = v(cos(angle), 0, sin(angle));
    const base0 = v(0, y0, 0);
    const base1 = v(0, y1, 0);
    const tip0 = add(base0, mul(dir, spec.height));
    const tip1 = add(base1, mul(dir, spec.height));
    corners = [v(spec.distance, y0, 0), v(spec.distance, y1, 0), tip1, tip0];
    wing = [
      frontPoint(spec.distance, y0, theta),
      tip0,
      tip1,
      frontPoint(spec.distance, y1, theta),
    ];
  }
  const lamp = clamp(lampAngle, 0.15, 1.35);
  const strength = clamp01(shadowStrength);
  const upright = sin(angle);
  const reach = spec.height * upright * (0.35 + 0.9 * cos(lamp));
  const shadowOffset = { x: -reach * cos(lamp * 0.35), y: reach * 0.22 };
  const opacity = clamp01(strength * (0.12 + 0.78 * upright) * (0.55 + 0.45 * sin(lamp)));
  const depth = corners.reduce((sum, c) => sum + c.z, 0) / corners.length + spec.stack * 0.001;
  return {
    id: spec.id,
    kind: spec.kind,
    angle,
    corners,
    wing,
    normal: faceNormal(corners),
    depth,
    shadowOffset,
    shadowOpacity: opacity,
    stack: spec.stack,
    spec,
  };
}

export function drawOrder(poses) {
  return poses.slice().sort((a, b) => {
    if (Math.abs(a.depth - b.depth) > 1e-9) return a.depth - b.depth;
    if (a.stack !== b.stack) return a.stack - b.stack;
    return a.id < b.id ? -1 : a.id > b.id ? 1 : 0;
  });
}

function splitmix(state) {
  let s = (state + 0x9e3779b97f4a7c15n) & MASK;
  let z = s;
  z = ((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n) & MASK;
  z = ((z ^ (z >> 27n)) * 0x94d049bb133111ebn) & MASK;
  const value = (z ^ (z >> 31n)) & MASK;
  return { state: s, value };
}

function uniform(rng, lo, hi) {
  const rolled = splitmix(rng.state);
  rng.state = rolled.state;
  const unit = Number(rolled.value >> 11n) / 2 ** 53;
  return lo + (hi - lo) * unit;
}

export function flickerSchedule(seed, count) {
  const n = Math.max(count, 0);
  const rng = { state: (seed ^ TUNING.flickerSalt) & MASK };
  const order = Array.from({ length: n }, (_, i) => i);
  if (n > 1) {
    for (let i = n - 1; i >= 1; i -= 1) {
      const rolled = splitmix(rng.state);
      rng.state = rolled.state;
      const j = Number(rolled.value % BigInt(i + 1));
      const tmp = order[i];
      order[i] = order[j];
      order[j] = tmp;
    }
  }
  return order.map((index, rank) => {
    const jitter = uniform(rng, 0, 0.08);
    return { index, at: TUNING.flickerStart + rank * TUNING.flickerGap + jitter };
  });
}

export function inkProgress(elapsed, speed, open) {
  if (!open) return 0;
  const clamped = clamp(speed, 0.35, 2.4);
  const duration = TUNING.inkDuration / clamped;
  return clamp01(elapsed / Math.max(duration, 0.05));
}

export function arcPoint(pull, cardAngle, wobble) {
  const t = clamp(pull, 0, 1);
  const rise = vFoldAngle(cardAngle);
  const span = PI * 0.72;
  const a = -span * 0.5 + span * t;
  const radius = 46;
  const x = 28 + sin(a) * radius * 0.15;
  const y = 176 + cos(a) * 8;
  const z = 18 + sin(rise) * (36 + sin(a + HALF_PI) * 10) + wobble * 6;
  return v(x, y, Math.max(z, 0));
}

export const snowVolume = {
  minX: 4,
  maxX: TUNING.pageWidth - 6,
  minY: 16,
  maxY: TUNING.pageHeight - 12,
  minZ: 2,
  maxZ: 108,
};

function positiveMod(value, modulus) {
  if (!(modulus > 0)) return 0;
  const r = value - Math.floor(value / modulus) * modulus;
  return r < 0 ? r + modulus : r;
}

export function snowParticles(seed, time, amount) {
  const count = Math.floor(TUNING.snowMax * clamp01(amount));
  const rng = { state: (seed ^ TUNING.snowSalt) & MASK };
  const flakes = [];
  const volume = snowVolume;
  for (let i = 0; i < count; i += 1) {
    const x0 = uniform(rng, volume.minX, volume.maxX);
    const y0 = uniform(rng, volume.minY, volume.maxY);
    const z0 = uniform(rng, volume.minZ, volume.maxZ);
    const drift = uniform(rng, -1, 1);
    const size = uniform(rng, 0.7, 1.8);
    const fall = TUNING.snowFall * (0.65 + size * 0.25);
    const span = volume.maxZ - volume.minZ;
    let z = z0 - fall * time;
    const cycle = span + 4;
    z = volume.minZ + positiveMod(z - volume.minZ, cycle);
    if (z > volume.maxZ) z = volume.maxZ;
    let x = x0 + sin(time * 0.7 + drift * 3) * TUNING.snowDrift * drift;
    let y = y0 + cos(time * 0.5 + drift) * 2.2;
    x = Math.min(Math.max(x, volume.minX), volume.maxX);
    y = Math.min(Math.max(y, volume.minY), volume.maxY);
    flakes.push({ x, y, z, drift, size });
  }
  return flakes;
}

function springStep(spring, target, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return;
  let remaining = Math.min(dt, 0.1);
  while (remaining > 1e-12) {
    const h = Math.min(remaining, 1 / 240);
    const acceleration = spring.stiffness * (target - spring.value) - spring.damping * spring.velocity;
    spring.velocity += acceleration * h;
    spring.value += spring.velocity * h;
    remaining -= h;
  }
}

export function makeModel(preset = "villageNight", seed = TUNING.defaultSeed) {
  return {
    preset,
    seed,
    phase: "closed",
    cardAngle: 0,
    pull: 0,
    pullVelocity: 0,
    wobble: 0,
    openElapsed: 0,
    inkElapsed: 0,
    snowTime: 0,
    dragging: false,
    pulling: false,
    targetAngle: 0,
    reduceMotion: false,
    lampAngle: TUNING.lampAngleDefault,
    shadowStrength: TUNING.shadowDefault,
    snowAmount: TUNING.snowDefault,
    windowFlicker: true,
    inkSpeed: 1,
    spring: {
      value: 0,
      velocity: 0,
      stiffness: TUNING.pullStiffness,
      damping: 2 * TUNING.pullDamping * Math.sqrt(TUNING.pullStiffness),
    },
  };
}

export function openModel(model) {
  model.phase = "opening";
  model.targetAngle = PI;
  model.dragging = false;
}

export function closeModel(model) {
  model.phase = "closing";
  model.targetAngle = 0;
  model.dragging = false;
  model.pulling = false;
}

export function setPull(model, value) {
  if (model.cardAngle < PI - 1e-4) return;
  model.pulling = true;
  model.pull = clamp01(value);
  model.pullVelocity = 0;
  model.spring.value = model.pull;
  model.spring.velocity = 0;
}

export function releasePull(model) {
  model.pulling = false;
  model.spring.value = model.pull;
  model.spring.velocity = -TUNING.pullWobble * 8;
}

export function stepModel(model, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || model.reduceMotion) return;
  const frame = Math.min(dt, TUNING.maxFrame);
  if (!model.dragging && (model.phase === "opening" || model.phase === "closing")) {
    const duration = model.phase === "opening" ? TUNING.openDuration : TUNING.closeDuration;
    const step = PI / Math.max(duration, 0.05) * frame;
    if (model.cardAngle < model.targetAngle) model.cardAngle = Math.min(model.targetAngle, model.cardAngle + step);
    else if (model.cardAngle > model.targetAngle) model.cardAngle = Math.max(model.targetAngle, model.cardAngle - step);
    if (Math.abs(model.cardAngle - model.targetAngle) < 1e-6) {
      model.cardAngle = model.targetAngle;
      model.phase = model.cardAngle >= PI - 1e-6 ? "open" : "closed";
      if (model.phase === "closed") {
        model.openElapsed = 0;
        model.inkElapsed = 0;
        model.pull = 0;
        model.wobble = 0;
      }
    }
  }
  const isOpen = model.cardAngle >= PI - 1e-4;
  if (isOpen) {
    model.openElapsed += frame;
    model.inkElapsed += frame;
    model.snowTime += frame;
  }
  if (!model.pulling && (model.pull > 0 || Math.abs(model.spring.velocity) > 0 || Math.abs(model.wobble) > 0)) {
    springStep(model.spring, 0, frame);
    model.pull = clamp(model.spring.value, -0.04, 1);
    model.pullVelocity = model.spring.velocity;
    model.wobble = model.spring.velocity * TUNING.pullWobble;
    if (Math.abs(model.pull) < 0.002 && Math.abs(model.pullVelocity) < 0.02) {
      model.pull = 0;
      model.pullVelocity = 0;
      model.wobble = 0;
      model.spring.value = 0;
      model.spring.velocity = 0;
    }
  }
}

export function posesOf(model) {
  const layers = LAYERS[model.preset] || LAYERS.villageNight;
  return drawOrder(layers.map((spec) => pose(spec, model.cardAngle, model.lampAngle, model.shadowStrength)));
}

export function litWindows(model) {
  const count = TUNING.windowCount;
  const open = model.cardAngle >= PI - 1e-4 || model.reduceMotion;
  if (!open) return Array(count).fill(false);
  if (!model.windowFlicker || model.reduceMotion) return Array(count).fill(true);
  const cues = flickerSchedule(model.seed, count);
  return Array.from({ length: count }, (_, index) => {
    const cue = cues.find((item) => item.index === index);
    return cue ? model.openElapsed >= cue.at : false;
  });
}

export const DEMO_DURATION = 9.6;
export const DEMO_STILLS = [
  { name: "Closed", time: 0.25, preset: "villageNight" },
  { name: "45°", time: 0.55 + 2.35 * 0.25, preset: "villageNight" },
  { name: "90°", time: 0.55 + 2.35 * 0.5, preset: "villageNight" },
  { name: "135°", time: 0.55 + 2.35 * 0.75, preset: "villageNight" },
  { name: "Open, lights, snow", time: 4.3, preset: "villageNight" },
  { name: "Message written", time: 5.8, preset: "villageNight" },
  { name: "Sleigh mid-arc", time: 6.4, preset: "villageNight" },
  { name: "Snowy Forest", time: 5.4, preset: "snowyForest" },
];

export function demoAt(time, preset = "villageNight") {
  const model = makeModel(preset);
  const t = Math.max(time, 0);
  if (t < 0.55) return model;
  openModel(model);
  const dt = 1 / 60;
  let clock = 0.55;
  while (clock + dt <= t + 1e-9) {
    stepModel(model, dt);
    clock += dt;
    if (clock > 6.15 && clock < 6.15 + dt) setPull(model, 0.62);
    if (clock > 7.15 && clock < 7.15 + dt) releasePull(model);
  }
  const remain = t - clock;
  if (remain > 1e-6) stepModel(model, remain);
  if (t > 6.15 && t < 7.15) setPull(model, 0.62);
  return model;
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

export function goldenTrace() {
  const lines = ["v1"];
  for (const deg of [0, 30, 45, 90, 135, 180]) {
    const theta = (deg * PI) / 180;
    const tip = vFoldRibTip(theta, 40);
    lines.push(`rib ${deg} ${fmt(tip.x)} ${fmt(tip.y)} ${fmt(tip.z)} ${fmt(vFoldAngle(theta))}`);
    const sky = LAYERS.villageNight[0];
    lines.push(`par ${deg} ${fmt(parallelAngle(theta, sky.distance, sky.height))}`);
  }
  const posed = pose(LAYERS.villageNight[2], PI / 2, 0.72, 0.72);
  lines.push(`pose ${fmt(posed.angle)} ${fmt(posed.corners[2].x)} ${fmt(posed.corners[2].z)} ${fmt(posed.shadowOpacity)}`);
  const cues = flickerSchedule(TUNING.defaultSeed, 7);
  lines.push(`flick ${cues.map((c) => `${c.index}:${fmt(c.at)}`).join(" ")}`);
  lines.push(`ink ${fmt(inkProgress(1.3, 1, true))} ${fmt(inkProgress(9, 1, true))} ${fmt(inkProgress(1, 1, false))}`);
  const flake = snowParticles(TUNING.defaultSeed, 1.25, 1)[0];
  lines.push(`snow ${fmt(flake.x)} ${fmt(flake.y)} ${fmt(flake.z)}`);
  const model = demoAt(5.5);
  lines.push(`reel ${fmt(model.cardAngle)} ${fmt(model.pull)} ${fmt(model.inkElapsed)} ${model.phase}`);
  const arc = arcPoint(model.pull, model.cardAngle, model.wobble);
  lines.push(`arc ${fmt(arc.x)} ${fmt(arc.y)} ${fmt(arc.z)}`);
  return lines.join("\n") + "\n";
}
