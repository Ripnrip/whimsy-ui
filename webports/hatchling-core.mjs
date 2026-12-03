// Port of HatchlingThemeMorphCore. Constants match HatchlingTuning.swift.
// The golden trace matches Tests/HatchlingCoreTests/Fixtures/golden-trace.txt.

const MASK = (1n << 64n) - 1n;

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  defaultSeed: 0xe66n,
  shardCount: 6,
  gemCount: 5,
  maxFrame: 0.1,
  springSubstep: 1 / 240,
  springMaxFrame: 0.1,
  wipeDuration: 0.64,
  wordTravel: 390,
  wordMargin: 18,
  wordBaseSize: 320,
  wordFadeStart: 0.15,
  wordFadeEnd: 0.85,
  squashStiffness: 220,
  squashDamping: 0.32,
  squashKick: 12,
  squashGain: 0.22,
  scaleMin: 0.72,
  scaleMax: 1.28,
  tiltStiffness: 140,
  tiltDamping: 0.62,
  tiltLimit: 64,
  parallaxGain: 0.55,
  bobOmega: 1.7,
  bobAmplitude: 7,
  wingOmega: 2.4,
  wingAmplitude: 0.22,
  blinkPeriod: 3.6,
  blinkClosed: 0.09,
  blinkOpen: 0.07,
  blinkShut: 0.06,
  creatureDepth: 0.22,
  eggDepth: 0.16,
  wordDepth: 0.08,
  farDepth: 0.65,
  pushRadius: 156,
  pushDistance: 176,
  pieceMinY: 160,
  pieceMaxY: 770,
  gemOrbitMin: 160,
  gemOrbitMax: 230,
  shardOrbitMin: 200,
  shardOrbitMax: 280,
  gemSizeMin: 24,
  gemSizeMax: 39,
  shardSizeMin: 21,
  shardSizeMax: 42,
  wordCenter: { x: 195, y: 268 },
  eggCenter: { x: 195, y: 468 },
  creatureCenter: { x: 195, y: 348 },
  eggRadiusX: 144,
  eggRadiusY: 168,
  shadowOffsetY: 22,
  sheenX: -27,
  sheenY: -42,
  wordmark: "HATCHLING",
  caption: "ONE EGG, FOUR TEMPERS",
  wordmarkY: 42,
  captionY: 800,
  tabY: 72,
  tabHeight: 36,
  tabInset: 20,
  tabGap: 8,
  tabHitSlop: 3,
  bodyRX: 75,
  bodyRY: 66,
  bellyRX: 39,
  bellyRY: 27,
  bellyOffsetY: 21,
  eyeRadius: 15,
  pupilRadius: 6.75,
  eyeOffsetX: 27,
  eyeOffsetY: -24,
  pupilNudge: 3.3,
  cheekRadius: 9,
  cheekOffsetX: 45,
  cheekOffsetY: 6,
  wingRX: 39,
  wingRY: 22.5,
  wingOffsetX: 81,
  wingOffsetY: 3,
  wingRest: 0.45,
  blinkClosedScale: 0.08,
  creatureLight: 0.62,
  bellyLight: 0.84,
  wordInk: 0.42,
  shellMix: 0.25,
  shardMix: 0.22,
  gemDip: 0.85,
  sheenSlide: 0.15,
  accessibilityLabel: "Hatchling",
  accessibilityHint: "Swipe up or down to change the theme.",
  emptyValue: "No themes",
  backgroundInk: rgb(0.18, 0.12, 0.14),
  shell: rgb(0.97, 0.94, 0.88),
  shellShade: rgb(0.86, 0.78, 0.68),
  ink: rgb(0.16, 0.12, 0.14),
  eyeWhite: rgb(0.98, 0.98, 0.99),
  white: rgb(1, 1, 1),
  reelDragFrame: 24,
  reelReleaseFrame: 69,
  reelFrostFrame: 93,
  reelStormFrame: 189,
  reelGoldFrame: 285,
  reelDrag: { x: 48, y: -36 },
  reelDT: 1 / 60,
  reelDuration: 6.4,
  crack: [
    { x: -105, y: -54 }, { x: -69, y: -27 }, { x: -27, y: -63 }, { x: 9, y: -24 },
    { x: 45, y: -60 }, { x: 81, y: -33 }, { x: 111, y: -51 },
  ],
  hornLeft: [{ x: -42, y: -51 }, { x: -18, y: -48 }, { x: -27, y: -90 }],
  hornRight: [{ x: 15, y: -45 }, { x: 39, y: -48 }, { x: 33, y: -96 }],
  smileStart: { x: -18, y: 18 },
  smileControl: { x: 0, y: 33 },
  smileEnd: { x: 18, y: 18 },
  crystal: [{ x: 0, y: -1.05 }, { x: 0.62, y: 0 }, { x: 0, y: 1.15 }, { x: -0.62, y: 0 }],
  droplet: [
    { x: 0, y: -1.15 }, { x: 0.62, y: -0.15 }, { x: 0.42, y: 0.72 },
    { x: 0, y: 1.05 }, { x: -0.42, y: 0.72 }, { x: -0.62, y: -0.15 },
  ],
  spike: [
    { x: 0, y: -1.3 }, { x: 0.28, y: -0.05 }, { x: 0.16, y: 1 },
    { x: -0.16, y: 1 }, { x: -0.28, y: -0.05 },
  ],
  shardLocal: [{ x: 0, y: -1 }, { x: 0.72, y: 0.15 }, { x: 0.2, y: 0.95 }, { x: -0.55, y: 0.45 }],
};

export const PI = Math.PI;
export const TWO_PI = Math.PI * 2;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / (2 * Math.PI);

function rgb(red, green, blue) {
  const channel = (value) => (Number.isFinite(value) ? Math.min(Math.max(value, 0), 1) : 0);
  return { red: channel(red), green: channel(green), blue: channel(blue) };
}

export const SAMPLES = [
  { name: "Ember", background: rgb(0.98, 0.78, 0.66), accent: rgb(0.9, 0.32, 0.22), gem: 0 },
  { name: "Frost", background: rgb(0.64, 0.84, 0.96), accent: rgb(0.2, 0.48, 0.78), gem: 1 },
  { name: "Storm", background: rgb(0.78, 0.7, 0.92), accent: rgb(0.42, 0.28, 0.72), gem: 2 },
  { name: "Gold", background: rgb(0.98, 0.82, 0.42), accent: rgb(0.78, 0.48, 0.08), gem: 3 },
];

const FALLBACK = SAMPLES[0];

export function sin(x) {
  if (!Number.isFinite(x)) return 0;
  const k = Math.floor(x * INV_TWO_PI + 0.5);
  let r = x - k * TWO_PI;
  if (r > HALF_PI) r = Math.PI - r;
  else if (r < -HALF_PI) r = -Math.PI - r;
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

export function cos(x) { return sin(x + HALF_PI); }

function clamp(x, lo, hi) { return Math.min(Math.max(x, lo), hi); }
function clamp01(x) { return clamp(x, 0, 1); }
function lerp(a, b, t) { return a + (b - a) * t; }

function smoothstep(edge0, edge1, x) {
  const span = edge1 - edge0;
  const t = span === 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span);
  return t * t * (3 - 2 * t);
}

function hypot(x, y) { return Math.sqrt(x * x + y * y); }

function cubeRoot(x) {
  if (!Number.isFinite(x) || x === 0) return 0;
  return x < 0 ? -Math.pow(-x, 1 / 3) : Math.pow(x, 1 / 3);
}

function linearize(channel) {
  const c = clamp01(channel);
  if (c <= 0.04045) return c / 12.92;
  return Math.pow((c + 0.055) / 1.055, 2.4);
}

function encode(channel) {
  const c = Math.min(Math.max(channel, 0), 1);
  if (!Number.isFinite(c)) return 0;
  if (c <= 0.0031308) return 12.92 * c;
  return clamp01(1.055 * Math.pow(c, 1 / 2.4) - 0.055);
}

function oklab(color) {
  const r = linearize(color.red);
  const g = linearize(color.green);
  const b = linearize(color.blue);
  const l = cubeRoot(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  const m = cubeRoot(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  const s = cubeRoot(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return {
    l: 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    a: 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    b: 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  };
}

function fromOklab(lab) {
  const l_ = lab.l + 0.3963377774 * lab.a + 0.2158037573 * lab.b;
  const m_ = lab.l - 0.1055613458 * lab.a - 0.0638541728 * lab.b;
  const s_ = lab.l - 0.0894841775 * lab.a - 1.2914855480 * lab.b;
  const ll = l_ * l_ * l_;
  const mm = m_ * m_ * m_;
  const ss = s_ * s_ * s_;
  return rgb(
    encode(4.0767416621 * ll - 3.3077115913 * mm + 0.2309699292 * ss),
    encode(-1.2684380046 * ll + 2.6097574011 * mm - 0.3413193965 * ss),
    encode(-0.0041960863 * ll - 0.7034186147 * mm + 1.7076147010 * ss),
  );
}

export function oklabLerp(from, to, t) {
  const amount = clamp01(t);
  const a = oklab(from);
  const b = oklab(to);
  return fromOklab({
    l: lerp(a.l, b.l, amount),
    a: lerp(a.a, b.a, amount),
    b: lerp(a.b, b.b, amount),
  });
}

export function linearLerp(from, to, t) {
  const amount = clamp01(t);
  const mix = (u, v) => {
    const lu = linearize(u);
    const lv = linearize(v);
    return encode(lu + (lv - lu) * amount);
  };
  return rgb(mix(from.red, to.red), mix(from.green, to.green), mix(from.blue, to.blue));
}

function rotate(point, angle) {
  const c = cos(angle);
  const s = sin(angle);
  return { x: point.x * c - point.y * s, y: point.x * s + point.y * c };
}

export function placed(local, center, rotation, scale) {
  return local.map((point) => {
    const turned = rotate({ x: point.x * scale, y: point.y * scale }, rotation);
    return { x: center.x + turned.x, y: center.y + turned.y };
  });
}

function blinkAmount(elapsed, phase, reduceMotion) {
  if (reduceMotion) return 0;
  const period = TUNING.blinkPeriod;
  if (!(period > 0)) return 0;
  let cycle = (elapsed + phase) % period;
  if (cycle < 0) cycle += period;
  if (cycle >= period - TUNING.blinkShut) return clamp01((cycle - (period - TUNING.blinkShut)) / TUNING.blinkShut);
  if (cycle <= TUNING.blinkClosed) return 1;
  if (cycle <= TUNING.blinkClosed + TUNING.blinkOpen) {
    return 1 - clamp01((cycle - TUNING.blinkClosed) / TUNING.blinkOpen);
  }
  return 0;
}

function wingAmount(elapsed, reduceMotion) {
  if (reduceMotion) return 0;
  return sin(elapsed * TUNING.wingOmega) * TUNING.wingAmplitude;
}

function scalesOf(squash) {
  const y = clamp(1 + squash * TUNING.squashGain, TUNING.scaleMin, TUNING.scaleMax);
  const x = clamp(1 / y, TUNING.scaleMin, TUNING.scaleMax);
  return { x, y };
}

function wordOpacity(wipe, incoming, reduceMotion) {
  const t = clamp01(wipe);
  const faded = reduceMotion ? t : smoothstep(TUNING.wordFadeStart, TUNING.wordFadeEnd, t);
  return incoming ? faded : 1 - faded;
}

function wordOffset(wipe, incoming, reduceMotion) {
  if (reduceMotion) return 0;
  const eased = smoothstep(0, 1, clamp01(wipe));
  return incoming ? (1 - eased) * TUNING.wordTravel : -eased * TUNING.wordTravel;
}

function splitmix(state) {
  let s = (state + 0x9e3779b97f4a7c15n) & MASK;
  let z = s;
  z = ((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n) & MASK;
  z = ((z ^ (z >> 27n)) * 0x94d049bb133111ebn) & MASK;
  return { state: s, value: (z ^ (z >> 31n)) & MASK };
}

function uniform(rng, lo, hi) {
  const rolled = splitmix(rng.state);
  rng.state = rolled.state;
  const unit = Number(rolled.value >> 11n) / 2 ** 53;
  return lo + (hi - lo) * unit;
}

function spring(value, stiffness, dampingRatio) {
  return { value, velocity: 0, stiffness: Math.max(stiffness, 0), dampingRatio: Math.max(dampingRatio, 0) };
}

function springDamping(item) {
  return 2 * item.dampingRatio * Math.sqrt(item.stiffness);
}

function springSubstep(item, target, h) {
  const acceleration = item.stiffness * (target - item.value) - springDamping(item) * item.velocity;
  item.velocity += acceleration * h;
  item.value += item.velocity * h;
}

function springStep(item, target, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return;
  let remaining = Math.min(dt, TUNING.springMaxFrame);
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.springSubstep);
    springSubstep(item, target, h);
    remaining -= h;
  }
}

function springSnap(item, target) {
  item.value = target;
  item.velocity = 0;
}

function tabRect(index, count) {
  const n = Math.max(count, 1);
  const gaps = TUNING.tabGap * (n - 1);
  const width = (TUNING.sceneWidth - TUNING.tabInset * 2 - gaps) / n;
  const x = TUNING.tabInset + index * (width + TUNING.tabGap);
  return { x, y: TUNING.tabY, width, height: TUNING.tabHeight, midX: x + width / 2, midY: TUNING.tabY + TUNING.tabHeight / 2 };
}

function contains(rect, point, slop) {
  return point.x >= rect.x - slop && point.x <= rect.x + rect.width + slop
    && point.y >= rect.y - slop && point.y <= rect.y + rect.height + slop;
}

function ring(seed) {
  const rng = { state: seed === 0n ? 1n : seed };
  const phase = uniform(rng, 0, TUNING.blinkPeriod);
  const pieces = [];
  const total = TUNING.shardCount + TUNING.gemCount;
  for (let index = 0; index < total; index += 1) {
    const gem = index >= TUNING.shardCount;
    const angle = uniform(rng, 0, TWO_PI);
    const radius = gem
      ? uniform(rng, TUNING.gemOrbitMin, TUNING.gemOrbitMax)
      : uniform(rng, TUNING.shardOrbitMin, TUNING.shardOrbitMax);
    let point = {
      x: clamp(TUNING.eggCenter.x + cos(angle) * radius, 32, TUNING.sceneWidth - 32),
      y: clamp(TUNING.eggCenter.y + sin(angle) * radius * 0.58, TUNING.pieceMinY, TUNING.pieceMaxY),
    };
    const away = { x: point.x - TUNING.creatureCenter.x, y: point.y - TUNING.creatureCenter.y };
    const distance = hypot(away.x, away.y);
    if (distance < TUNING.pushRadius) {
      const nx = distance > 1e-6 ? away.x / distance : 1;
      const ny = distance > 1e-6 ? away.y / distance : 0;
      point = {
        x: clamp(TUNING.creatureCenter.x + nx * TUNING.pushDistance, 32, TUNING.sceneWidth - 32),
        y: clamp(TUNING.creatureCenter.y + ny * TUNING.pushDistance, TUNING.pieceMinY, TUNING.pieceMaxY),
      };
    }
    pieces.push({
      rest: point,
      depth: uniform(rng, 0.28, 1),
      rotation: uniform(rng, -0.9, 0.9),
      size: gem ? uniform(rng, TUNING.gemSizeMin, TUNING.gemSizeMax) : uniform(rng, TUNING.shardSizeMin, TUNING.shardSizeMax),
      phase: uniform(rng, 0, TWO_PI),
      kind: gem ? 1 : 0,
    });
  }
  return { phase, pieces };
}

function clampIndex(index, count) {
  if (count <= 0) return 0;
  return Math.min(Math.max(index, 0), count - 1);
}

export class HatchlingModel {
  constructor(themes = SAMPLES, selection = 0, seed = TUNING.defaultSeed, reduceMotion = false) {
    this.themes = themes.length === 0 ? [] : themes.map((theme) => ({ ...theme }));
    const index = clampIndex(selection, this.themes.length);
    this.fromIndex = index;
    this.toIndex = index;
    this.wipe = 1;
    this.elapsed = 0;
    this.reduceMotion = reduceMotion;
    this.seed = seed;
    this.squash = spring(0, TUNING.squashStiffness, TUNING.squashDamping);
    this.tiltX = spring(0, TUNING.tiltStiffness, TUNING.tiltDamping);
    this.tiltY = spring(0, TUNING.tiltStiffness, TUNING.tiltDamping);
    this.dragX = 0;
    this.dragY = 0;
    const made = ring(seed);
    this.blinkPhase = made.phase;
    this.pieces = made.pieces;
  }

  get selection() { return this.toIndex; }

  themeAt(index) {
    if (this.themes.length === 0) return FALLBACK;
    return this.themes[clampIndex(index, this.themes.length)];
  }

  get accessibilityValue() {
    if (this.themes.length === 0) return TUNING.emptyValue;
    return `${this.themes[this.toIndex].name}, ${this.toIndex + 1} of ${this.themes.length}`;
  }

  select(index) {
    if (this.themes.length === 0) return [];
    const next = clampIndex(index, this.themes.length);
    if (next === this.toIndex) return [];
    this.fromIndex = this.toIndex;
    this.toIndex = next;
    this.wipe = 0;
    if (!this.reduceMotion) this.squash.velocity = TUNING.squashKick;
    else springSnap(this.squash, 0);
    return [`selected ${this.themes[next].name}`];
  }

  setDrag(translation) {
    if (this.reduceMotion) {
      this.dragX = 0;
      this.dragY = 0;
      return;
    }
    if (translation) {
      this.dragX = clamp(translation.x, -TUNING.tiltLimit, TUNING.tiltLimit);
      this.dragY = clamp(translation.y, -TUNING.tiltLimit, TUNING.tiltLimit);
    } else {
      this.dragX = 0;
      this.dragY = 0;
    }
  }

  step(dt) {
    if (!Number.isFinite(dt) || !(dt > 0)) return [];
    const frame = Math.min(dt, TUNING.maxFrame);
    this.elapsed += frame;
    if (this.reduceMotion) {
      springSnap(this.squash, 0);
      springSnap(this.tiltX, 0);
      springSnap(this.tiltY, 0);
    } else {
      springStep(this.squash, 0, frame);
      springStep(this.tiltX, this.dragX, frame);
      springStep(this.tiltY, this.dragY, frame);
    }
    if (!(this.wipe < 1)) return [];
    const next = Math.min(1, this.wipe + frame / TUNING.wipeDuration);
    const arrived = next >= 1;
    this.wipe = next;
    if (arrived) {
      this.fromIndex = this.toIndex;
      return ["settled"];
    }
    return [];
  }

  parallax(depth, tilt) {
    if (this.reduceMotion) return { x: 0, y: 0 };
    return {
      x: tilt.x * depth * TUNING.parallaxGain,
      y: tilt.y * depth * TUNING.parallaxGain,
    };
  }

  frame() {
    const from = this.themeAt(this.fromIndex);
    const to = this.themeAt(this.toIndex);
    const t = clamp01(this.wipe);
    const mix = oklabLerp(from.background, to.background, t);
    const accent = oklabLerp(from.accent, to.accent, t);
    const tilt = {
      x: this.reduceMotion ? 0 : this.tiltX.value,
      y: this.reduceMotion ? 0 : this.tiltY.value,
    };
    const scales = this.reduceMotion ? { x: 1, y: 1 } : scalesOf(this.squash.value);
    const shift = this.parallax(TUNING.creatureDepth, tilt);
    const eggShift = this.parallax(TUNING.eggDepth, tilt);
    const wordShift = this.parallax(TUNING.wordDepth, tilt);
    const resting = this.fromIndex === this.toIndex && t >= 1;
    const outgoing = {
      text: from.name,
      center: {
        x: TUNING.wordCenter.x + wordOffset(t, false, this.reduceMotion) + wordShift.x,
        y: TUNING.wordCenter.y + wordShift.y,
      },
      opacity: resting ? 0 : wordOpacity(t, false, this.reduceMotion),
      color: oklabLerp(from.accent, TUNING.backgroundInk, TUNING.wordInk),
    };
    const incoming = {
      text: to.name,
      center: {
        x: TUNING.wordCenter.x + wordOffset(t, true, this.reduceMotion) + wordShift.x,
        y: TUNING.wordCenter.y + wordShift.y,
      },
      opacity: wordOpacity(t, true, this.reduceMotion),
      color: oklabLerp(to.accent, TUNING.backgroundInk, TUNING.wordInk),
    };
    const shell = oklabLerp(TUNING.shell, mix, TUNING.shellMix);
    const shade = oklabLerp(TUNING.shellShade, mix, TUNING.shellMix);
    const eggCenter = { x: TUNING.eggCenter.x + eggShift.x, y: TUNING.eggCenter.y + eggShift.y };
    const egg = {
      center: eggCenter,
      shell,
      shade,
      crack: TUNING.crack.map((point) => ({ x: eggCenter.x + point.x, y: eggCenter.y + point.y })),
      highlight: { x: TUNING.sheenX + tilt.x * TUNING.sheenSlide, y: TUNING.sheenY + tilt.y * TUNING.sheenSlide },
    };
    const creature = {
      center: { x: TUNING.creatureCenter.x + shift.x, y: TUNING.creatureCenter.y + shift.y },
      scaleX: scales.x,
      scaleY: scales.y,
      body: oklabLerp(accent, TUNING.white, TUNING.creatureLight),
      belly: oklabLerp(accent, TUNING.white, TUNING.bellyLight),
      accent,
      blink: blinkAmount(this.elapsed, this.blinkPhase, this.reduceMotion),
      wing: wingAmount(this.elapsed, this.reduceMotion),
    };
    const shardColor = oklabLerp(shell, accent, TUNING.shardMix);
    const dip = this.reduceMotion ? 0 : sin(t * PI);
    const gemScale = this.reduceMotion ? 1 : 1 - TUNING.gemDip * Math.max(dip, 0);
    const shards = [];
    const gems = [];
    for (const piece of this.pieces) {
      const bob = this.reduceMotion ? 0 : sin(this.elapsed * TUNING.bobOmega + piece.phase) * TUNING.bobAmplitude * piece.depth;
      const slide = this.parallax(piece.depth, tilt);
      const x = piece.rest.x + slide.x;
      const y = piece.rest.y + bob + slide.y;
      if (piece.kind === 0) {
        shards.push({ x, y, rotation: piece.rotation, size: piece.size, depth: piece.depth, color: shardColor });
      } else {
        const shape = t < 0.5 ? from.gem : to.gem;
        gems.push({
          x,
          y,
          rotation: piece.rotation,
          size: piece.size,
          depth: piece.depth,
          shape,
          outgoingShape: from.gem,
          incomingShape: to.gem,
          scale: gemScale,
          outgoingOpacity: this.reduceMotion ? 1 - t : (shape === from.gem ? 1 : 0),
          incomingOpacity: this.reduceMotion ? t : (shape === to.gem ? 1 : 0),
          tint: accent,
          crossfade: this.reduceMotion,
        });
      }
    }
    const tabs = this.themes.map((theme, index) => ({
      index,
      name: theme.name,
      rect: tabRect(index, this.themes.length),
      selected: index === this.toIndex,
      accent: theme.accent,
    }));
    return {
      backgroundFrom: from.background,
      backgroundTo: to.background,
      backgroundMix: mix,
      wipe: t,
      wipes: !this.reduceMotion,
      words: [outgoing, incoming],
      creature,
      egg,
      shards,
      gems,
      tabs,
      tilt,
    };
  }
}

export function cue(model, frame) {
  if (frame === TUNING.reelDragFrame) model.setDrag(TUNING.reelDrag);
  if (frame === TUNING.reelReleaseFrame) model.setDrag(null);
  if (frame === TUNING.reelFrostFrame) model.select(1);
  if (frame === TUNING.reelStormFrame) model.select(2);
  if (frame === TUNING.reelGoldFrame) model.select(3);
}

export function demoAt(time) {
  const model = new HatchlingModel(SAMPLES, 0, TUNING.defaultSeed, false);
  const steps = Math.floor(Math.max(time, 0) / TUNING.reelDT);
  for (let frame = 0; frame < steps; frame += 1) {
    cue(model, frame);
    model.step(TUNING.reelDT);
  }
  return model;
}

export const DEMO_DURATION = TUNING.reelDuration;

export function reduceStill() {
  const model = new HatchlingModel(SAMPLES, 2, TUNING.defaultSeed, true);
  model.select(3);
  const steps = Math.round((TUNING.wipeDuration * 0.5) / TUNING.reelDT);
  for (let i = 0; i < steps; i += 1) model.step(TUNING.reelDT);
  return model;
}

export const DEMO_STILLS = [
  { name: "Ember", time: 0.15 },
  { name: "Parallax", time: 0.7 },
  { name: "Wipe", time: 1.87 },
  { name: "Storm", time: 3.9 },
  { name: "Gold", time: 5.5 },
  { name: "Reduce Motion", reduce: true },
];

function fmt(x) {
  if (!Number.isFinite(x)) return "nan";
  const negative = x < 0;
  const rounded = Math.floor(Math.abs(x) * 100000000 + 0.5);
  const whole = Math.floor(rounded / 100000000);
  let frac = Math.round(rounded - whole * 100000000);
  let wholeOut = whole;
  if (frac >= 100000000) {
    frac -= 100000000;
    wholeOut += 1;
  }
  return `${negative ? "-" : ""}${wholeOut}.${String(frac).padStart(8, "0")}`;
}

function fmtRGB(color) {
  return `${fmt(color.red)} ${fmt(color.green)} ${fmt(color.blue)}`;
}

function body(model) {
  const frame = model.frame();
  const shard = frame.shards[0];
  const gem = frame.gems[0];
  return [
    model.fromIndex,
    model.toIndex,
    fmt(frame.wipe),
    fmtRGB(frame.backgroundMix),
    fmt(frame.words[0].center.x),
    fmt(frame.words[0].opacity),
    fmt(frame.words[1].center.x),
    fmt(frame.words[1].opacity),
    fmt(frame.creature.scaleX),
    fmt(frame.creature.scaleY),
    fmt(frame.creature.blink),
    fmt(frame.tilt.x),
    fmt(frame.tilt.y),
    fmt(shard ? shard.x : 0),
    fmt(shard ? shard.y : 0),
    gem ? gem.shape : -1,
    fmt(gem ? gem.scale : 0),
    fmtRGB(gem ? gem.tint : rgb(0, 0, 0)),
    frame.wipes ? "1" : "0",
    model.reduceMotion ? "1" : "0",
  ].join(" ");
}

export function goldenTrace() {
  const ember = SAMPLES[0].background;
  const frost = SAMPLES[1].background;
  const lines = [
    "v1",
    `scene ${fmt(TUNING.sceneWidth)} ${fmt(TUNING.sceneHeight)}`,
    `wipe ${fmt(TUNING.wipeDuration)} travel ${fmt(TUNING.wordTravel)}`,
    `squash ${fmt(TUNING.squashStiffness)} ${fmt(TUNING.squashDamping)} ${fmt(TUNING.squashKick)} ${fmt(TUNING.squashGain)}`,
    `tilt ${fmt(TUNING.tiltStiffness)} ${fmt(TUNING.tiltDamping)} ${fmt(TUNING.parallaxGain)}`,
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `oklab ${fmtRGB(oklabLerp(ember, frost, 0.5))}`,
    `linear ${fmtRGB(linearLerp(ember, frost, 0.5))}`,
    `reel ${Math.floor(TUNING.reelDuration / TUNING.reelDT)} ${fmt(TUNING.reelDuration)}`,
  ];
  const model = new HatchlingModel(SAMPLES, 0, TUNING.defaultSeed, false);
  const note = (tag, events) => {
    lines.push(events.length === 0 ? `${tag} e` : `${tag} e ${events.join(" ")}`);
  };
  const snap = (tag, current) => lines.push(`${tag} ${body(current)}`);
  snap("s", model);
  note("s", model.select(1));
  snap("s", model);
  for (let i = 0; i < 8; i += 1) {
    note("s", model.step(TUNING.reelDT));
    snap("s", model);
  }
  model.setDrag({ x: 48, y: -20 });
  for (let i = 0; i < 6; i += 1) {
    note("s", model.step(TUNING.reelDT));
    snap("s", model);
  }
  model.setDrag(null);
  note("s", model.step(TUNING.reelDT));
  snap("s", model);
  const reduced = new HatchlingModel(SAMPLES, 0, 7n, true);
  note("r", reduced.select(3));
  snap("r", reduced);
  for (let i = 0; i < 6; i += 1) {
    note("r", reduced.step(TUNING.reelDT));
    snap("r", reduced);
  }
  reduced.setDrag({ x: 30, y: 30 });
  note("r", reduced.step(TUNING.reelDT));
  snap("r", reduced);
  for (const frame of [0, 24, 40, 93, 110, 189, 285, 320]) {
    lines.push(`f ${frame} ${body(demoAt(frame * TUNING.reelDT))}`);
  }
  return `${lines.join("\n")}\n`;
}
