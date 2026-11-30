// Port of ComicPowCore. Constants match ComicPowTuning.swift.
// The golden trace matches Tests/ComicPowCoreTests/Fixtures/golden-trace.txt.

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  defaultTitle: "PUNCH!",
  defaultWords: ["POW!", "BAM!", "ZAP!"],
  defaultSeed: 0xC0FFEE52,
  buttonX: 95,
  buttonY: 368,
  buttonWidth: 200,
  buttonHeight: 64,
  corner: 10,
  inkWidth: 5,
  shadowOffset: { x: 8, y: 9 },
  labelSize: 26,
  squashStiffness: 484,
  squashDamping: 0.25,
  squashY: 0.7,
  wide: 1.15,
  settleTolerance: 0.0015,
  wordStiffness: 196,
  wordDamping: 0.25,
  wordStart: 0.22,
  wordLife: 0.72,
  wordAppear: 0.06,
  wordFade: 0.56,
  wordRestRotation: -0.16,
  wordOffset: { x: 8, y: -114 },
  spinStiffness: 256,
  spinDamping: 0.5,
  burstLife: 0.58,
  burstGrow: 0.12,
  burstFade: 0.34,
  burstAppear: 0.04,
  burstOuter: 98,
  burstInnerRatio: 0.46,
  burstSpikes: 14,
  outerJitter: [0.86, 1.12],
  innerJitter: [0.9, 1.08],
  rayCount: 8,
  rayJitter: 0.18,
  rayInner: [22, 40],
  rayOuter: [78, 128],
  rayWidth: [2.2, 4.4],
  debrisCount: 7,
  debrisGravity: 860,
  debrisLife: 0.86,
  debrisLifeJitter: [0.78, 1],
  debrisSpeed: [150, 290],
  debrisRadius: [3.2, 6.2],
  debrisFade: 0.55,
  smokeLife: 0.8,
  smokeFade: 0.42,
  smokeAppear: 0.08,
  smokeGrow: 0.18,
  smokeDrift: { x: 14, y: -46 },
  smokeOrigin: { x: 46, y: -18 },
  smokeLobes: 5,
  smokeCenterRadius: 16,
  shakeDuration: 0.3,
  shakeAmplitude: 4.4,
  shakeOmega: 48,
  shakePhase: 0.8,
  shakeY: 0.38,
  effectLife: 0.92,
  reduceDuration: 0.36,
  halftoneSpacing: 6.5,
  halftoneDot: 1.65,
  wordmark: "COMIC",
  caption: "INK",
  wordmarkY: 132,
  captionY: 164,
  backgroundTop: [0.98, 0.94, 0.86],
  backgroundBottom: [0.93, 0.84, 0.68],
  buttonFill: [0.98, 0.78, 0.08],
  halftoneInk: [0.72, 0.12, 0.08],
  ink: [0.09, 0.07, 0.06],
  burstFill: [0.92, 0.16, 0.13],
  smokeFill: [0.78, 0.76, 0.72],
  smokeInk: [0.28, 0.24, 0.22],
  wordFill: [0.99, 0.98, 0.96],
  wordInk: [0.08, 0.06, 0.05],
  wordmarkColor: [0.12, 0.09, 0.08],
  captionColor: [0.35, 0.24, 0.18],
  maxFrame: 0.1,
  maxSubstep: 1 / 240,
};

TUNING.buttonCenter = {
  x: TUNING.buttonX + TUNING.buttonWidth / 2,
  y: TUNING.buttonY + TUNING.buttonHeight / 2,
};

export const REEL = {
  dt: 1 / 60,
  title: "PUNCH!",
  seed: TUNING.defaultSeed,
  pressFrame: 20,
  releaseFrame: 54,
  secondPress: 156,
  secondRelease: 190,
  motionFrames: 268,
  reduceFire: 16,
  reduceSpan: 48,
};

REEL.reduceStart = REEL.motionFrames;
REEL.totalFrames = REEL.motionFrames + REEL.reduceSpan;
REEL.duration = REEL.totalFrames * REEL.dt;

const CUES = [
  { frame: REEL.pressFrame, kind: "press" },
  { frame: REEL.releaseFrame, kind: "punch" },
  { frame: REEL.secondPress, kind: "press" },
  { frame: REEL.secondRelease, kind: "punch" },
];

export const STILLS = [
  { name: "Idle", frame: 8 },
  { name: "Press squash", frame: 46 },
  { name: "Release overshoot", frame: 64 },
  { name: "Debris mid-flight", frame: 78 },
  { name: "Word pop", frame: 70 },
  { name: "Smoke fading", frame: 98 },
  { name: "Reduce Motion", frame: 268 + 16 + 11 },
];

const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / (2 * Math.PI);
const MASK = (1n << 64n) - 1n;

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
  return Math.min(Math.max(x, 0), 1);
}

function smoothstep(edge0, edge1, x) {
  if (edge0 === edge1) return x < edge0 ? 0 : 1;
  const t = clamp01((x - edge0) / (edge1 - edge0));
  return t * t * (3 - 2 * t);
}

function unit(age, start, end) {
  return smoothstep(start, end, age);
}

export function burstOpacity(age, reduced) {
  if (reduced) return reduceOpacity(age);
  if (age <= 0 || age >= TUNING.burstLife) return 0;
  const appear = unit(age, 0, TUNING.burstAppear);
  const fade = 1 - unit(age, TUNING.burstFade, TUNING.burstLife);
  return appear * fade;
}

export function burstScale(age, reduced) {
  if (reduced) return 1;
  if (age <= 0) return 0;
  if (age >= TUNING.burstLife) return 1;
  return unit(age, 0, TUNING.burstGrow);
}

export function wordOpacity(age, reduced) {
  if (reduced) return reduceOpacity(age);
  if (age <= 0 || age >= TUNING.wordLife) return 0;
  const appear = unit(age, 0, TUNING.wordAppear);
  const fade = 1 - unit(age, TUNING.wordFade, TUNING.wordLife);
  return appear * fade;
}

export function smokeOpacity(age) {
  if (age <= 0 || age >= TUNING.smokeLife) return 0;
  const appear = unit(age, 0, TUNING.smokeAppear);
  const fade = 1 - unit(age, TUNING.smokeFade, TUNING.smokeLife);
  return appear * fade;
}

export function smokeSpread(age) {
  return unit(age, 0, TUNING.smokeGrow);
}

export function reduceOpacity(age) {
  const duration = TUNING.reduceDuration;
  if (age <= 0 || age >= duration || duration <= 0) return 0;
  const half = duration / 2;
  if (age < half) return age / half;
  return (duration - age) / half;
}

export function moteOpacity(age, life) {
  if (!(life > 0) || age < 0 || age >= life) return 0;
  const start = life * TUNING.debrisFade;
  if (age <= start) return 1;
  return 1 - (age - start) / (life - start);
}

export function shakeAt(age) {
  const duration = TUNING.shakeDuration;
  if (age <= 0 || age >= duration) return { x: 0, y: 0 };
  const u = age / duration;
  const envelope = (1 - u) * (1 - u);
  return {
    x: TUNING.shakeAmplitude * envelope * sin(TUNING.shakeOmega * age),
    y: TUNING.shakeAmplitude * TUNING.shakeY * envelope * sin(TUNING.shakeOmega * age + TUNING.shakePhase),
  };
}

function add(a, b) {
  return { x: a.x + b.x, y: a.y + b.y };
}

function scale(v, s) {
  return { x: v.x * s, y: v.y * s };
}

export function roundedContains(point, rect, radius) {
  const limit = Math.min(rect.width, rect.height) / 2;
  const r = Math.min(Math.max(radius, 0), Math.max(limit, 0));
  const minX = rect.x;
  const minY = rect.y;
  const maxX = rect.x + rect.width;
  const maxY = rect.y + rect.height;
  if (point.x < minX || point.x > maxX || point.y < minY || point.y > maxY) return false;
  if (point.x >= minX + r && point.x <= maxX - r) return true;
  if (point.y >= minY + r && point.y <= maxY - r) return true;
  const corners = [
    { x: minX + r, y: minY + r },
    { x: maxX - r, y: minY + r },
    { x: minX + r, y: maxY - r },
    { x: maxX - r, y: maxY - r },
  ];
  for (const corner of corners) {
    const dx = point.x - corner.x;
    const dy = point.y - corner.y;
    if (dx * dx + dy * dy <= r * r) return true;
  }
  return false;
}

export function buttonRect() {
  return { x: TUNING.buttonX, y: TUNING.buttonY, width: TUNING.buttonWidth, height: TUNING.buttonHeight };
}

export function halftoneDots() {
  const rect = buttonRect();
  const spacing = TUNING.halftoneSpacing;
  const corner = TUNING.corner;
  if (!(spacing > 0) || !(rect.width > 0) || !(rect.height > 0)) return [];
  const dots = [];
  const x0 = rect.x + spacing * 0.5;
  const y0 = rect.y + spacing * 0.5;
  const maxX = rect.x + rect.width;
  const maxY = rect.y + rect.height;
  let row = 0;
  while (true) {
    const y = y0 + row * spacing;
    if (y >= maxY) break;
    let column = 0;
    while (true) {
      const x = x0 + column * spacing;
      if (x >= maxX) break;
      const point = { x, y };
      if (roundedContains(point, rect, corner)) dots.push(point);
      column += 1;
    }
    row += 1;
  }
  return dots;
}

function SplitMix(seed) {
  this.state = BigInt(seed) & MASK;
}

SplitMix.prototype.next = function next() {
  this.state = (this.state + 0x9E3779B97F4A7C15n) & MASK;
  let z = this.state;
  z = ((z ^ (z >> 30n)) * 0xBF58476D1CE4E5B9n) & MASK;
  z = ((z ^ (z >> 27n)) * 0x94D049BB133111EBn) & MASK;
  return (z ^ (z >> 31n)) & MASK;
};

SplitMix.prototype.uniform = function uniform(lo, hi) {
  const unit = Number(this.next() >> 11n) / Number(1n << 53n);
  return lo + (hi - lo) * unit;
};

function mixedSeed(seed, index) {
  const step = BigInt(index) & MASK;
  return (BigInt(seed) + step * 0x9E3779B97F4A7C15n) & MASK;
}

export function cast(seed, index) {
  const rng = new SplitMix(mixedSeed(seed, index));
  const count = TUNING.burstSpikes * 2;
  const turn = rng.uniform(0, TWO_PI);
  const vertices = [];
  for (let tooth = 0; tooth < count; tooth += 1) {
    const outer = tooth % 2 === 0;
    const span = outer ? TUNING.outerJitter : TUNING.innerJitter;
    const jitter = rng.uniform(span[0], span[1]);
    const angle = turn + (tooth * TWO_PI) / count;
    const radius = (outer ? TUNING.burstOuter : TUNING.burstOuter * TUNING.burstInnerRatio) * jitter;
    vertices.push({ x: cos(angle) * radius, y: sin(angle) * radius });
  }
  const rays = [];
  for (let i = 0; i < TUNING.rayCount; i += 1) {
    const angle = turn + (i * TWO_PI) / TUNING.rayCount + rng.uniform(-TUNING.rayJitter, TUNING.rayJitter);
    rays.push({
      angle,
      inner: rng.uniform(TUNING.rayInner[0], TUNING.rayInner[1]),
      outer: rng.uniform(TUNING.rayOuter[0], TUNING.rayOuter[1]),
      width: rng.uniform(TUNING.rayWidth[0], TUNING.rayWidth[1]),
    });
  }
  const motes = [];
  for (let i = 0; i < TUNING.debrisCount; i += 1) {
    const angle = rng.uniform(0, TWO_PI);
    const speed = rng.uniform(TUNING.debrisSpeed[0], TUNING.debrisSpeed[1]);
    motes.push({
      velocity: { x: cos(angle) * speed, y: sin(angle) * speed },
      radius: rng.uniform(TUNING.debrisRadius[0], TUNING.debrisRadius[1]),
      life: TUNING.debrisLife * rng.uniform(TUNING.debrisLifeJitter[0], TUNING.debrisLifeJitter[1]),
    });
  }
  const lobes = [{ offset: { x: 0, y: 0 }, radius: TUNING.smokeCenterRadius }];
  const orbit = Math.max(TUNING.smokeLobes - 1, 1);
  for (let i = 0; i < orbit; i += 1) {
    const angle = (i * TWO_PI) / orbit + rng.uniform(-0.35, 0.35);
    const distance = rng.uniform(10, 22);
    lobes.push({
      offset: { x: cos(angle) * distance, y: sin(angle) * distance },
      radius: rng.uniform(9, 16),
    });
  }
  const spin = rng.uniform(-0.48, -0.04);
  return { vertices, rays, motes, lobes, spin };
}

function makeSpring(value, stiffness, dampingRatio) {
  return {
    value,
    velocity: 0,
    stiffness: Math.max(stiffness, 0),
    dampingRatio: Math.max(dampingRatio, 0),
  };
}

function springSnap(spring, target) {
  spring.value = target;
  spring.velocity = 0;
}

function springStep(spring, target, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return;
  let remaining = Math.min(dt, TUNING.maxFrame);
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.maxSubstep);
    const damping = 2 * spring.dampingRatio * Math.sqrt(Math.max(spring.stiffness, 0));
    const acceleration = spring.stiffness * (target - spring.value) - damping * spring.velocity;
    spring.velocity += acceleration * h;
    spring.value += spring.velocity * h;
    remaining -= h;
  }
}

function springSettled(spring, target, tolerance) {
  return Math.abs(spring.value - target) < tolerance && Math.abs(spring.velocity) < tolerance * 10;
}

function cleanedTitle(title) {
  const trimmed = String(title ?? "").trim();
  return trimmed.length === 0 ? TUNING.defaultTitle : trimmed;
}

function cleanedWords(words) {
  const kept = (words ?? []).map((word) => String(word).trim()).filter((word) => word.length > 0);
  return kept.length === 0 ? TUNING.defaultWords.slice() : kept;
}

export class ComicPowModel {
  constructor(title = TUNING.defaultTitle, words = TUNING.defaultWords, seed = TUNING.defaultSeed, reduceMotion = false) {
    this.title = cleanedTitle(title);
    this.words = cleanedWords(words);
    this.seed = seed;
    this.reduceMotion = reduceMotion;
    this.pressed = false;
    this.releaseCount = 0;
    this.scaleSpring = makeSpring(1, TUNING.squashStiffness, TUNING.squashDamping);
    this.effect = null;
  }

  get accessibilityLabel() {
    return this.title;
  }

  get scaleTarget() {
    if (this.reduceMotion) return 1;
    return this.pressed ? TUNING.squashY : 1;
  }

  get scaleY() {
    return this.reduceMotion ? 1 : this.scaleSpring.value;
  }

  get scaleX() {
    if (this.reduceMotion) return 1;
    return 1 + (1 - this.scaleY) * TUNING.wide;
  }

  get scaleVelocity() {
    return this.reduceMotion ? 0 : this.scaleSpring.velocity;
  }

  get shake() {
    if (this.reduceMotion || !this.effect || this.effect.reduced) return { x: 0, y: 0 };
    return shakeAt(this.effect.age);
  }

  get effectAge() {
    return this.effect ? this.effect.age : 0;
  }

  get burst() {
    const effect = this.effect;
    if (!effect) return null;
    const opacity = burstOpacity(effect.age, effect.reduced);
    if (!(opacity > 0)) return null;
    const grown = burstScale(effect.age, effect.reduced);
    const center = TUNING.buttonCenter;
    const vertices = effect.cast.vertices.map((vertex) => ({
      x: center.x + vertex.x * grown,
      y: center.y + vertex.y * grown,
    }));
    const rays = effect.reduced
      ? []
      : effect.cast.rays.map((spec) => {
        const direction = { x: cos(spec.angle), y: sin(spec.angle) };
        return {
          start: add(center, scale(direction, spec.inner * grown)),
          end: add(center, scale(direction, spec.outer * grown)),
          width: spec.width,
        };
      });
    return { center, vertices, rays, opacity, radiusScale: grown, age: effect.age };
  }

  get debris() {
    const effect = this.effect;
    if (!effect || effect.reduced) return [];
    const motes = [];
    for (const mote of effect.motes) {
      const opacity = moteOpacity(mote.age, mote.life);
      if (opacity > 0) motes.push({ position: { ...mote.position }, radius: mote.radius, opacity });
    }
    return motes;
  }

  get smoke() {
    const effect = this.effect;
    if (!effect || effect.reduced) return [];
    const opacity = smokeOpacity(effect.age);
    if (!(opacity > 0)) return [];
    const spread = smokeSpread(effect.age);
    const origin = add(
      add(TUNING.buttonCenter, TUNING.smokeOrigin),
      scale(TUNING.smokeDrift, effect.age),
    );
    return effect.cast.lobes.map((lobe) => ({
      center: add(origin, scale(lobe.offset, spread)),
      radius: lobe.radius * (0.45 + 0.55 * spread),
      opacity,
    }));
  }

  get smokeLevel() {
    const effect = this.effect;
    if (!effect || effect.reduced) return 0;
    return smokeOpacity(effect.age);
  }

  get word() {
    const effect = this.effect;
    if (!effect) return null;
    const opacity = wordOpacity(effect.age, effect.reduced);
    if (!(opacity > 0)) return null;
    const center = add(TUNING.buttonCenter, TUNING.wordOffset);
    const scaleValue = effect.reduced ? 1 : effect.wordSpring.value;
    const rotation = effect.reduced ? TUNING.wordRestRotation : effect.spinSpring.value;
    return { text: effect.text, center, scale: scaleValue, rotation, opacity };
  }

  get needsClock() {
    if (this.effect) return true;
    if (this.reduceMotion) return false;
    return !springSettled(this.scaleSpring, this.scaleTarget, TUNING.settleTolerance);
  }

  press() {
    this.pressed = true;
  }

  lift() {
    this.pressed = false;
  }

  punch() {
    this.pressed = false;
    this.spawn(this.releaseCount);
    this.releaseCount += 1;
    return ["fired"];
  }

  activate() {
    if (!this.pressed) this.press();
    return this.punch();
  }

  setTitle(title) {
    this.title = cleanedTitle(title);
  }

  setWords(words) {
    this.words = cleanedWords(words);
  }

  setReduceMotion(on) {
    if (on === this.reduceMotion) return;
    this.reduceMotion = on;
    if (on) {
      springSnap(this.scaleSpring, 1);
      if (this.effect) {
        this.effect.reduced = true;
        this.effect.age = 0;
        this.effect.motes = [];
      }
    }
  }

  step(dt) {
    if (!Number.isFinite(dt) || !(dt > 0)) return;
    const frame = Math.min(dt, TUNING.maxFrame);
    if (this.reduceMotion) {
      springSnap(this.scaleSpring, 1);
      this.advanceClock(frame);
      return;
    }
    springStep(this.scaleSpring, this.scaleTarget, frame);
    if (this.effect) {
      springStep(this.effect.wordSpring, 1, frame);
      springStep(this.effect.spinSpring, TUNING.wordRestRotation, frame);
    }
    this.advanceClock(frame);
  }

  spawn(index) {
    const reduced = this.reduceMotion;
    const shape = cast(this.seed, index);
    const text = this.words[index % this.words.length];
    const wordSpring = makeSpring(TUNING.wordStart, TUNING.wordStiffness, TUNING.wordDamping);
    const spinSpring = makeSpring(shape.spin, TUNING.spinStiffness, TUNING.spinDamping);
    if (reduced) {
      springSnap(wordSpring, 1);
      springSnap(spinSpring, TUNING.wordRestRotation);
    }
    const origin = TUNING.buttonCenter;
    const motes = reduced
      ? []
      : shape.motes.map((spec) => ({
        position: { x: origin.x, y: origin.y },
        velocity: { x: spec.velocity.x, y: spec.velocity.y },
        radius: spec.radius,
        life: spec.life,
        age: 0,
      }));
    this.effect = {
      age: 0,
      reduced,
      text,
      cast: shape,
      motes,
      wordSpring,
      spinSpring,
    };
  }

  advanceClock(frame) {
    const current = this.effect;
    if (!current) return;
    let remaining = frame;
    while (remaining > 1e-12) {
      const h = Math.min(remaining, TUNING.maxSubstep);
      current.age += h;
      if (!current.reduced) {
        const gravity = TUNING.debrisGravity;
        for (const mote of current.motes) {
          if (mote.age < mote.life) {
            mote.velocity.y += gravity * h;
            mote.position.x += mote.velocity.x * h;
            mote.position.y += mote.velocity.y * h;
            mote.age += h;
          }
        }
      }
      remaining -= h;
    }
    const limit = current.reduced ? TUNING.reduceDuration : TUNING.effectLife;
    if (current.age >= limit) this.effect = null;
  }
}

export function frameCount(time) {
  if (!Number.isFinite(time) || !(time > 0)) return 0;
  return Math.floor(time / REEL.dt + 0.5);
}

function applyCue(kind, model) {
  if (kind === "press") model.press();
  else model.punch();
}

export function modelAtFrame(frame) {
  if (frame >= REEL.reduceStart) return reduceModel(frame - REEL.reduceStart);
  return motionModel(Math.max(0, frame));
}

function motionModel(steps) {
  const model = new ComicPowModel(REEL.title, TUNING.defaultWords, REEL.seed, false);
  for (let frame = 0; frame < Math.max(0, steps); frame += 1) {
    for (const entry of CUES) {
      if (entry.frame === frame) applyCue(entry.kind, model);
    }
    model.step(REEL.dt);
  }
  return model;
}

function reduceModel(local) {
  const model = new ComicPowModel(REEL.title, TUNING.defaultWords, REEL.seed, true);
  for (let frame = 0; frame < Math.max(0, local); frame += 1) {
    if (frame === REEL.reduceFire) model.activate();
    model.step(REEL.dt);
  }
  return model;
}

export function demoAt(time) {
  return modelAtFrame(frameCount(time));
}

export const DEMO_STILLS = STILLS;
export const DEMO_DURATION = REEL.duration;

function traceWord(text) {
  const folded = text.replaceAll(" ", "_");
  return folded.length === 0 ? "_" : folded;
}

export function traceBody(model) {
  const parts = [
    model.pressed ? "1" : "0",
    model.reduceMotion ? "1" : "0",
    String(model.releaseCount),
    fmt(model.scaleX),
    fmt(model.scaleY),
    fmt(model.scaleVelocity),
    fmt(model.shake.x),
    fmt(model.shake.y),
  ];
  const burst = model.burst;
  if (burst && burst.vertices.length > 0) {
    const vertex = burst.vertices[0];
    parts.push(
      "burst",
      fmt(burst.age),
      fmt(burst.opacity),
      fmt(burst.radiusScale),
      fmt(vertex.x),
      fmt(vertex.y),
      String(burst.vertices.length),
      String(burst.rays.length),
    );
  } else {
    parts.push("burst", "-");
  }
  const debris = model.debris;
  if (debris.length > 0) {
    const mote = debris[0];
    parts.push("debris", String(debris.length), fmt(mote.position.x), fmt(mote.position.y), fmt(mote.radius), fmt(mote.opacity));
  } else {
    parts.push("debris", "0");
  }
  const smoke = model.smoke;
  if (smoke.length > 0) {
    const puff = smoke[0];
    parts.push("smoke", fmt(model.smokeLevel), fmt(puff.center.x), fmt(puff.center.y), fmt(puff.radius));
  } else {
    parts.push("smoke", "-");
  }
  const word = model.word;
  if (word) parts.push("word", traceWord(word.text), fmt(word.scale), fmt(word.rotation), fmt(word.opacity));
  else parts.push("word", "-");
  return parts.join(" ");
}

export function goldenTrace() {
  const dots = halftoneDots();
  const first = dots[0] ?? { x: 0, y: 0 };
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `squash ${fmt(TUNING.squashStiffness)} ${fmt(TUNING.squashDamping)} ${fmt(TUNING.squashY)} ${fmt(TUNING.wide)}`,
    `word ${fmt(TUNING.wordStiffness)} ${fmt(TUNING.wordDamping)} ${fmt(TUNING.wordStart)} ${fmt(TUNING.wordLife)}`,
    `spin ${fmt(TUNING.spinStiffness)} ${fmt(TUNING.spinDamping)} ${fmt(TUNING.wordRestRotation)}`,
    `burst ${fmt(TUNING.burstLife)} ${fmt(TUNING.burstGrow)} ${fmt(TUNING.burstOuter)} ${TUNING.burstSpikes}`,
    `debris ${TUNING.debrisCount} ${fmt(TUNING.debrisGravity)} ${fmt(TUNING.debrisLife)}`,
    `smoke ${fmt(TUNING.smokeLife)} ${fmt(TUNING.smokeDrift.x)} ${fmt(TUNING.smokeDrift.y)}`,
    `shake ${fmt(TUNING.shakeDuration)} ${fmt(TUNING.shakeAmplitude)} ${fmt(TUNING.shakeOmega)}`,
    `reduce ${fmt(TUNING.reduceDuration)}`,
    `button ${fmt(TUNING.buttonCenter.x)} ${fmt(TUNING.buttonCenter.y)} ${fmt(TUNING.buttonWidth)} ${fmt(TUNING.buttonHeight)}`,
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `dots ${dots.length} ${fmt(first.x)} ${fmt(first.y)}`,
    `reel ${REEL.totalFrames} ${fmt(REEL.duration)}`,
  ];
  const model = new ComicPowModel("PUNCH!", TUNING.defaultWords, TUNING.defaultSeed, false);
  const snap = (tag, current) => lines.push(`${tag} ${traceBody(current)}`);
  const note = (tag, events) => {
    lines.push(events.length === 0 ? `${tag} e` : `${tag} e ${events.join(" ")}`);
  };
  snap("s", model);
  model.press();
  snap("s", model);
  for (let i = 0; i < 8; i += 1) {
    model.step(REEL.dt);
    snap("s", model);
  }
  model.lift();
  snap("s", model);
  note("s", model.punch());
  snap("s", model);
  for (let i = 0; i < 16; i += 1) {
    model.step(REEL.dt);
    snap("s", model);
  }
  note("s", model.punch());
  model.step(REEL.dt);
  snap("s", model);
  const reduced = new ComicPowModel("PUNCH!", TUNING.defaultWords, TUNING.defaultSeed, true);
  note("r", reduced.activate());
  snap("r", reduced);
  for (let i = 0; i < 8; i += 1) {
    reduced.step(REEL.dt);
    snap("r", reduced);
  }
  reduced.setReduceMotion(true);
  snap("r", reduced);
  const frames = STILLS.map((still) => still.frame).concat([0, 20, 54, 55, REEL.totalFrames - 1]);
  const seen = [];
  for (const frame of frames) {
    if (seen.includes(frame)) continue;
    seen.push(frame);
    lines.push(`f ${frame} ${traceBody(modelAtFrame(frame))}`);
  }
  return `${lines.join("\n")}\n`;
}
