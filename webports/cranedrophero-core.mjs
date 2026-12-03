// Port of CraneDropCore. Constants match CraneDropTuning.swift.
// The golden trace matches Tests/CraneDropCoreTests/Fixtures/golden-trace.txt.

const MASK = (1n << 64n) - 1n;

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  defaultSeed: 0xc7a11en,
  maxFrame: 0.1,
  substep: 1 / 240,
  mastX: 58,
  mastHalf: 15,
  mastTopY: 140,
  mastBaseY: 790,
  mastBays: 12,
  jibLength: 236,
  jibDepth: 22,
  jibBays: 8,
  counterLength: 36,
  counterBays: 2,
  peak: 28,
  cellWidth: 46,
  cellHeight: 86,
  wordTop: 400,
  maxGlyphs: 8,
  blockWidth: 46,
  blockHeight: 46,
  holeRadius: 13,
  blockCorner: 12,
  capLift: 5,
  raisedLength: 62,
  hangLength: 168,
  minLength: 40,
  maxSway: 130,
  maxAngle: 1.05,
  omegaCap: 6,
  gravity: 2100,
  damping: 1.35,
  jibStart: -0.78,
  jibDuration: 1.05,
  swayUntil: 2.3,
  dropDuration: 0.9,
  liftDuration: 0.4,
  scrollDuration: 1.35,
  seatAngle: 0.045,
  seatOmega: 0.18,
  lengthSlack: 1.25,
  forceDrop: 4.2,
  forceSeat: 6.4,
  heroLift: 56,
  bandHeight: 250,
  marqueeSpeed: 42,
  veinCount: 4,
  tagline: "Quarried, cut, and finished.",
  marquee: ["MARBLE SLABS", "GRANITE", "LIMESTONE"],
  ctaLabel: "See the stone",
  fallbackWord: ["O", "N", "Y", "X"],
  samples: [
    { id: "Years", label: "Years", value: 86, suffix: "" },
    { id: "Quarries", label: "Quarries", value: 40, suffix: "" },
    { id: "Finishes", label: "Finishes", value: 12, suffix: "" },
  ],
  backgroundTop: [0.969, 0.953, 0.925],
  backgroundBottom: [0.91, 0.882, 0.831],
  orange: [0.886, 0.365, 0.094],
  orangeDark: [0.62, 0.22, 0.055],
  ink: [0.11, 0.098, 0.082],
  stone: [0.78, 0.748, 0.7],
  stoneLight: [0.91, 0.882, 0.835],
  stoneVein: [0.545, 0.51, 0.46],
  stoneEdge: [0.42, 0.388, 0.345],
  muted: [0.42, 0.388, 0.345],
  paper: [0.969, 0.953, 0.925],
  band: [0.09, 0.082, 0.074],
  bandInk: [0.953, 0.933, 0.894],
  bandMuted: [0.64, 0.6, 0.545],
  ctaWidth: 168,
  ctaHeight: 46,
  taglineGap: 22,
};

const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / TWO_PI;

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

export function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}

export function clamp01(x) {
  return clamp(x, 0, 1);
}

export function lerp(a, b, t) {
  return a + (b - a) * t;
}

export function smoothstep(edge0, edge1, x) {
  const span = edge1 - edge0;
  const t = span === 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span);
  return t * t * (3 - 2 * t);
}

export function easeOutCubic(t) {
  const v = 1 - clamp01(t);
  return 1 - v * v * v;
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

function add(a, b) {
  return { x: a.x + b.x, y: a.y + b.y };
}
function sub(a, b) {
  return { x: a.x - b.x, y: a.y - b.y };
}
function mul(a, s) {
  return { x: a.x * s, y: a.y * s };
}

export function glyphsOf(word) {
  const out = [];
  const upper = word.toUpperCase();
  for (let i = 0; i < upper.length; i += 1) {
    const code = upper.charCodeAt(i);
    const letter = code >= 65 && code <= 90;
    const digit = code >= 48 && code <= 57;
    if (letter || digit) {
      out.push(upper[i]);
      if (out.length === TUNING.maxGlyphs) break;
    }
  }
  return out.length === 0 ? TUNING.fallbackWord.slice() : out;
}

export function stoneIndex(glyphs) {
  const found = glyphs.indexOf("O");
  if (found >= 0) return found;
  if (glyphs.length === 0) return 0;
  return Math.floor(glyphs.length / 2);
}

export function fittedCell(count, index) {
  const n = Math.max(count, 1);
  const right = TUNING.sceneWidth - 16;
  const wordClear = TUNING.mastX + TUNING.mastHalf + 20;
  const widthLimit = (right - wordClear) / n;
  const afterStone = n - index - 0.5;
  const stoneLimit = (right - (TUNING.mastX + 64)) / afterStone;
  return Math.min(TUNING.cellWidth, widthLimit, stoneLimit);
}

export function layoutWord(word) {
  const glyphs = glyphsOf(word);
  const count = glyphs.length;
  const index = stoneIndex(glyphs);
  const cell = fittedCell(count, index);
  const width = count * cell;
  const wordClear = TUNING.mastX + TUNING.mastHalf + 20;
  let origin = (TUNING.sceneWidth - width) / 2;
  if (origin < wordClear) origin = wordClear;
  if (origin + width > TUNING.sceneWidth - 16) origin = TUNING.sceneWidth - 16 - width;
  let stoneX = origin + (index + 0.5) * cell;
  const minStone = TUNING.mastX + 64;
  if (stoneX < minStone) {
    origin += minStone - stoneX;
    stoneX = minStone;
  }
  const stoneY = TUNING.wordTop + TUNING.cellHeight / 2;
  const letters = glyphs.map((glyph, offset) => ({
    glyph,
    rect: {
      x: origin + offset * cell,
      y: TUNING.wordTop,
      width: cell,
      height: TUNING.cellHeight,
    },
    isStone: offset === index,
  }));
  return { text: glyphs.join(""), letters, stoneIndex: index, slot: { x: stoneX, y: stoneY } };
}

export function marqueeLine(items) {
  const parts = (items ?? []).map((item) => item.trim()).filter((item) => item.length > 0);
  const used = parts.length === 0 ? TUNING.marquee : parts;
  return used.join(" o ");
}

function seg(x1, y1, x2, y2, role) {
  return { x1, y1, x2, y2, role };
}

export function latticeSegments(jibAngle, trolley, jibReach, block, scale = 1) {
  const out = [];
  const top = TUNING.mastTopY;
  const base = TUNING.mastBaseY;
  const half = TUNING.mastHalf;
  const mastX = TUNING.mastX;
  const left = mastX - half;
  const right = mastX + half;
  out.push(seg(left, top, left, base, 0));
  out.push(seg(right, top, right, base, 0));
  const bayH = (base - top) / TUNING.mastBays;
  for (let index = 0; index < TUNING.mastBays; index += 1) {
    const y0 = top + index * bayH;
    const y1 = y0 + bayH;
    out.push(seg(left, y1, right, y1, 0));
    out.push(seg(left, y0, right, y1, 0));
    out.push(seg(right, y0, left, y1, 0));
  }
  const peakY = top - TUNING.peak;
  out.push(seg(mastX, top, mastX, peakY, 0));
  const dir = { x: cos(jibAngle), y: sin(jibAngle) };
  const normal = { x: -dir.y, y: dir.x };
  const root = { x: mastX, y: top };
  const reach = Math.max(TUNING.jibLength, Math.max(jibReach, trolley + 48));
  const tip = add(root, mul(dir, reach));
  const depth = TUNING.jibDepth;
  const topRoot = add(root, mul(normal, -depth / 2));
  const botRoot = add(root, mul(normal, depth / 2));
  const topTip = add(tip, mul(normal, -depth / 2));
  const botTip = add(tip, mul(normal, depth / 2));
  out.push(seg(topRoot.x, topRoot.y, topTip.x, topTip.y, 1));
  out.push(seg(botRoot.x, botRoot.y, botTip.x, botTip.y, 1));
  out.push(seg(mastX, peakY, topTip.x, topTip.y, 1));
  for (let index = 0; index < TUNING.jibBays; index += 1) {
    const u0 = index / TUNING.jibBays;
    const u1 = (index + 1) / TUNING.jibBays;
    const a = add(topRoot, mul(sub(topTip, topRoot), u0));
    const c = add(topRoot, mul(sub(topTip, topRoot), u1));
    const d = add(botRoot, mul(sub(botTip, botRoot), u1));
    out.push(seg(c.x, c.y, d.x, d.y, 1));
    out.push(seg(a.x, a.y, d.x, d.y, 1));
  }
  const back = add(root, mul(dir, -TUNING.counterLength));
  const backTop = add(back, mul(normal, -depth / 2));
  const backBot = add(back, mul(normal, depth / 2));
  out.push(seg(topRoot.x, topRoot.y, backTop.x, backTop.y, 1));
  out.push(seg(botRoot.x, botRoot.y, backBot.x, backBot.y, 1));
  for (let index = 0; index < TUNING.counterBays; index += 1) {
    const u0 = index / TUNING.counterBays;
    const u1 = (index + 1) / TUNING.counterBays;
    const a = add(topRoot, mul(sub(backTop, topRoot), u0));
    const d = add(botRoot, mul(sub(backBot, botRoot), u1));
    const c = add(topRoot, mul(sub(backTop, topRoot), u1));
    const e = add(botRoot, mul(sub(backBot, botRoot), u1));
    out.push(seg(c.x, c.y, e.x, e.y, 1));
    out.push(seg(a.x, a.y, d.x, d.y, 1));
  }
  const cabLeft = mastX - 8;
  const cabRight = mastX + 18;
  const cabBottom = top + 24;
  out.push(seg(cabLeft, top, cabRight, top, 0));
  out.push(seg(cabRight, top, cabRight, cabBottom, 0));
  out.push(seg(cabRight, cabBottom, cabLeft, cabBottom, 0));
  out.push(seg(cabLeft, cabBottom, cabLeft, top, 0));
  const pivot = add(root, mul(dir, trolley));
  const alongTop = add(topRoot, mul(dir, trolley));
  const alongBot = add(botRoot, mul(dir, trolley));
  out.push(seg(alongTop.x, alongTop.y, alongBot.x, alongBot.y, 1));
  const hook = { x: block.x, y: block.y - (TUNING.blockHeight / 2) * scale - 8 * scale };
  const fallA = add(pivot, mul(dir, 4.5));
  const fallB = add(pivot, mul(dir, -4.5));
  out.push(seg(fallA.x, fallA.y, hook.x, hook.y, 2));
  out.push(seg(fallB.x, fallB.y, hook.x, hook.y, 2));
  const hookBottom = hook.y + 10 * scale;
  out.push(seg(hook.x - 7 * scale, hook.y + 2 * scale, hook.x - 7 * scale, hookBottom, 3));
  out.push(seg(hook.x - 7 * scale, hookBottom, hook.x + 7 * scale, hookBottom, 3));
  out.push(seg(hook.x + 7 * scale, hookBottom, hook.x + 7 * scale, hook.y + 2 * scale, 3));
  return out;
}

export function makePendulum(theta, omega, length, damping = TUNING.damping) {
  const safe = Math.max(length, TUNING.minLength);
  return {
    theta,
    omega,
    length: safe,
    clock: 0,
    damping: Math.max(damping, 0),
    tweenFrom: safe,
    tweenTo: safe,
    tweenStart: 0,
    tweenDuration: 1,
  };
}

export function pendulumEnergy(body) {
  const cable = Math.max(body.length, TUNING.minLength);
  const speed = cable * body.omega;
  const kinetic = 0.5 * speed * speed;
  const potential = TUNING.gravity * cable * (1 - cos(body.theta));
  return kinetic + potential;
}

function tweenLength(body, target, duration) {
  body.tweenFrom = body.length;
  body.tweenTo = Math.max(target, TUNING.minLength);
  body.tweenStart = body.clock;
  body.tweenDuration = Math.max(duration, 1e-4);
}

function snapPendulum(body, theta, omega, length) {
  const safe = Math.max(length, TUNING.minLength);
  body.theta = theta;
  body.omega = omega;
  body.length = safe;
  body.tweenFrom = safe;
  body.tweenTo = safe;
  body.tweenStart = body.clock;
  body.tweenDuration = 1;
}

function advancePendulum(body, h) {
  if (!Number.isFinite(h) || !(h > 0)) return;
  body.clock += h;
}

function pendulumSubstep(body, h, drive) {
  if (!Number.isFinite(h) || !(h > 0)) return;
  body.clock += h;
  const uRaw = (body.clock - body.tweenStart) / body.tweenDuration;
  const u = clamp01(uRaw);
  const inside = uRaw > 0 && uRaw < 1;
  const shaped = u * u * (3 - 2 * u);
  body.length = body.tweenFrom + (body.tweenTo - body.tweenFrom) * shaped;
  const slope = 6 * u * (1 - u);
  const ldot = inside ? ((body.tweenTo - body.tweenFrom) * slope) / body.tweenDuration : 0;
  if (drive !== null && drive !== undefined) {
    const next = clamp(drive, -TUNING.maxAngle, TUNING.maxAngle);
    const previous = body.theta;
    body.theta = next;
    body.omega = clamp((next - previous) / h, -TUNING.omegaCap, TUNING.omegaCap);
    return;
  }
  const cable = Math.max(body.length, TUNING.minLength);
  const accel = -2 * (ldot / cable) * body.omega - (TUNING.gravity / cable) * sin(body.theta) - body.damping * body.omega;
  body.omega += accel * h;
  body.omega = clamp(body.omega, -TUNING.omegaCap, TUNING.omegaCap);
  body.theta += body.omega * h;
  if (body.theta > TUNING.maxAngle) {
    body.theta = TUNING.maxAngle;
    if (body.omega > 0) body.omega = 0;
  } else if (body.theta < -TUNING.maxAngle) {
    body.theta = -TUNING.maxAngle;
    if (body.omega < 0) body.omega = 0;
  }
}

export function pendulumStep(body, dt, drive = null) {
  if (!Number.isFinite(dt) || !(dt > 0)) return;
  let remaining = Math.min(dt, TUNING.maxFrame);
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.substep);
    pendulumSubstep(body, h, drive);
    remaining -= h;
  }
}

const PHASE = ["approach", "sway", "drop", "seated"];

export function makeModel({
  word = "ONYX",
  tagline = TUNING.tagline,
  marquee = TUNING.marquee,
  stats = TUNING.samples,
  seed = TUNING.defaultSeed,
  reduceMotion = false,
} = {}) {
  const layout = layoutWord(word);
  const slot = layout.slot;
  const trolley = slot.x - TUNING.mastX;
  const seatLength = Math.max(slot.y - TUNING.mastTopY, TUNING.minLength + 4);
  const hangLength = Math.min(TUNING.hangLength, seatLength * 0.62);
  const raisedLength = Math.min(TUNING.raisedLength, hangLength * 0.5);
  const rng = { state: BigInt(seed) };
  const magnitude = uniform(rng, 0.42, 0.62);
  const sign = uniform(rng, 0, 1) < 0.5 ? -1 : 1;
  const theta = magnitude * sign;
  const omega = uniform(rng, -0.18, 0.18);
  const veins = [];
  for (let i = 0; i < TUNING.veinCount; i += 1) {
    veins.push({
      x0: uniform(rng, -0.42, 0.42),
      y0: uniform(rng, -0.46, 0.46),
      x1: uniform(rng, -0.42, 0.42),
      y1: uniform(rng, -0.46, 0.46),
    });
  }
  const model = {
    phase: reduceMotion ? "seated" : "approach",
    reduceMotion,
    elapsed: 0,
    scroll: reduceMotion ? 1 : 0,
    dragging: false,
    dropAt: 0,
    seatedAt: 0,
    word: layout.text,
    tagline: tagline.length === 0 ? TUNING.tagline : tagline,
    letters: layout.letters,
    stoneIndex: layout.stoneIndex,
    slot,
    trolley,
    seatLength,
    hangLength,
    raisedLength,
    stats: stats.length === 0 ? TUNING.samples : stats,
    veins,
    marqueeItems: marquee,
    pendulum: reduceMotion
      ? makePendulum(0, 0, seatLength)
      : makePendulum(theta, omega, hangLength),
    holdX: slot.x,
    jibHome: reduceMotion,
    didSeat: reduceMotion,
    autoScroll: !reduceMotion,
  };
  return model;
}

export function jibAngle(model) {
  if (model.reduceMotion || model.jibHome) return 0;
  return lerp(TUNING.jibStart, 0, smoothstep(0, TUNING.jibDuration, model.elapsed));
}

export function pivotOf(model) {
  const angle = jibAngle(model);
  return {
    x: TUNING.mastX + cos(angle) * model.trolley,
    y: TUNING.mastTopY + sin(angle) * model.trolley,
  };
}

export function blockCenter(model) {
  const origin = pivotOf(model);
  return {
    x: origin.x + sin(model.pendulum.theta) * model.pendulum.length,
    y: origin.y + cos(model.pendulum.theta) * model.pendulum.length,
  };
}

export function revealOf(model) {
  if (model.reduceMotion) return 1;
  return easeOutCubic(model.scroll);
}

export function heroLift(model) {
  if (model.reduceMotion) return 0;
  return TUNING.heroLift * revealOf(model);
}

export function bandTop(model) {
  return TUNING.sceneHeight - TUNING.bandHeight * revealOf(model);
}

export function shownStat(model, stat) {
  if (model.reduceMotion) return stat.value;
  return stat.value * revealOf(model);
}

export function marqueeText(model) {
  return marqueeLine(model.marqueeItems);
}

const MARQUEE_ADVANCE = {
  A: 9.85, B: 8.96, C: 9.98, D: 9.79, E: 8.28, F: 8.04, G: 10.13, H: 10.09,
  I: 3.99, J: 7.93, K: 9.54, L: 7.74, M: 12.38, N: 10.28, O: 10.38, P: 8.79,
  Q: 10.45, R: 8.88, S: 8.85, T: 8.98, U: 9.96, V: 9.85, W: 13.67, X: 9.76,
  Y: 9.68, Z: 8.88, " ": 4.2, o: 8,
};

export function marqueeGlyphAdvance(ch) {
  return MARQUEE_ADVANCE[ch] ?? 9.8;
}

export function marqueeSpan(text) {
  let sum = 0;
  for (const ch of text) sum += marqueeGlyphAdvance(ch);
  return sum;
}

export function marqueePeriod(model) {
  return marqueeSpan(`${marqueeText(model)} o `);
}

export function marqueeOffset(model) {
  if (model.reduceMotion) return 0;
  const period = marqueePeriod(model);
  if (!(period > 0)) return 0;
  const shift = model.elapsed * TUNING.marqueeSpeed;
  const wraps = Math.floor(shift / period);
  return shift - wraps * period;
}

export function jibReach(model) {
  const last = model.letters[model.letters.length - 1];
  const end = last ? last.rect.x + last.rect.width : model.slot.x;
  return Math.max(TUNING.jibLength, end - TUNING.mastX + 12);
}

export function letterScale(model) {
  const cell = model.letters[0]?.rect.width ?? TUNING.cellWidth;
  return TUNING.cellWidth > 0 ? cell / TUNING.cellWidth : 1;
}

export function segmentsOf(model) {
  return latticeSegments(jibAngle(model), model.trolley, jibReach(model), blockCenter(model), letterScale(model));
}

function driveAngle(model) {
  const pivot = pivotOf(model);
  const sway = clamp(model.holdX - pivot.x, -TUNING.maxSway, TUNING.maxSway);
  return atan(sway / Math.max(model.pendulum.length, TUNING.minLength));
}

function beginDrop(model) {
  if (model.phase === "drop" || model.phase === "seated") return;
  model.phase = "drop";
  model.jibHome = true;
  model.dropAt = model.elapsed;
  tweenLength(model.pendulum, model.seatLength, TUNING.dropDuration);
}

function snapSeat(model) {
  if (model.didSeat) return;
  model.didSeat = true;
  model.phase = "seated";
  model.jibHome = true;
  model.dragging = false;
  snapPendulum(model.pendulum, 0, 0, model.seatLength);
  model.seatedAt = model.elapsed;
}

function modelSubstep(model, h) {
  if (!model.dragging) {
    if (model.phase === "approach") {
      if (model.elapsed >= TUNING.swayUntil || model.elapsed >= TUNING.forceDrop) beginDrop(model);
      else if (model.elapsed >= TUNING.jibDuration) model.phase = "sway";
    } else if (model.phase === "sway") {
      if (model.elapsed >= TUNING.swayUntil || model.elapsed >= TUNING.forceDrop) beginDrop(model);
    } else if (model.phase === "drop") {
      const near = Math.abs(model.pendulum.length - model.seatLength) <= TUNING.lengthSlack;
      const landed = near && Math.abs(model.pendulum.theta) < TUNING.seatAngle && Math.abs(model.pendulum.omega) < TUNING.seatOmega;
      if (landed || model.elapsed - model.dropAt >= TUNING.forceSeat) snapSeat(model);
    }
  }
  if (model.phase === "seated") advancePendulum(model.pendulum, h);
  else if (model.dragging) pendulumSubstep(model.pendulum, h, driveAngle(model));
  else pendulumSubstep(model.pendulum, h, null);
  model.elapsed = model.pendulum.clock;
  if (model.phase === "seated" && model.autoScroll) {
    model.scroll = clamp01((model.elapsed - model.seatedAt) / TUNING.scrollDuration);
  }
}

export function stepModel(model, dt) {
  if (!Number.isFinite(dt) || !(dt > 0)) return;
  const frame = Math.min(dt, TUNING.maxFrame);
  if (model.reduceMotion) {
    advancePendulum(model.pendulum, frame);
    model.elapsed = model.pendulum.clock;
    return;
  }
  let remaining = frame;
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.substep);
    modelSubstep(model, h);
    remaining -= h;
  }
}

export function beginDrag(model, x) {
  if (model.reduceMotion || !Number.isFinite(x)) return;
  if (model.phase === "seated") {
    model.phase = "sway";
    model.didSeat = false;
    model.autoScroll = false;
    tweenLength(model.pendulum, model.hangLength, TUNING.liftDuration);
  }
  model.dragging = true;
  model.holdX = x;
}

export function dragTo(model, x) {
  if (!model.dragging || !Number.isFinite(x)) return;
  model.holdX = x;
}

export function endDrag(model) {
  if (!model.dragging) return;
  model.dragging = false;
  beginDrop(model);
}

export function setScroll(model, value) {
  if (!Number.isFinite(value)) return;
  model.autoScroll = false;
  model.scroll = clamp01(value);
}

export function hitKind(model, point) {
  const block = blockCenter(model);
  const lift = heroLift(model);
  const scale = letterScale(model);
  const left = block.x - (TUNING.blockWidth * scale) / 2 - 20;
  const top = block.y - lift - (TUNING.blockHeight * scale) / 2 - 36;
  const right = left + TUNING.blockWidth * scale + 40;
  const bottom = top + TUNING.blockHeight * scale + 48;
  if (point.x >= left && point.x <= right && point.y >= top && point.y <= bottom) return "hook";
  const ctaX = (TUNING.sceneWidth - TUNING.ctaWidth) / 2;
  const ctaY = TUNING.wordTop + TUNING.cellHeight + TUNING.taglineGap + 28 - lift;
  if (point.x >= ctaX && point.x <= ctaX + TUNING.ctaWidth && point.y >= ctaY && point.y <= ctaY + TUNING.ctaHeight) {
    return "cta";
  }
  return "scene";
}

export const REEL = {
  dt: 1 / 60,
  seed: TUNING.defaultSeed,
  motionFrames: 340,
  reduceSpan: 60,
};

export const DEMO_STILLS = [
  { name: "Jib swings in", frame: 18 },
  { name: "Block on the cable", frame: 48 },
  { name: "Dropping into the word", frame: 160 },
  { name: "Stone seated", frame: 200 },
  { name: "Band and counters", frame: 310 },
  { name: "Reduce Motion", frame: 370 },
];

export function frameCount(time) {
  if (!Number.isFinite(time) || !(time > 0)) return 0;
  return Math.floor(time / REEL.dt + 0.5);
}

export function modelAtFrame(frame) {
  if (frame >= REEL.motionFrames) {
    const model = makeModel({ seed: REEL.seed, reduceMotion: true });
    for (let i = 0; i < Math.max(0, frame - REEL.motionFrames); i += 1) stepModel(model, REEL.dt);
    return model;
  }
  const model = makeModel({ seed: REEL.seed, reduceMotion: false });
  for (let i = 0; i < Math.max(0, frame); i += 1) stepModel(model, REEL.dt);
  return model;
}

export function demoAt(time) {
  return modelAtFrame(frameCount(time));
}

export const DEMO_DURATION = ((REEL.motionFrames + REEL.reduceSpan) * REEL.dt);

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

function body(model) {
  return [
    model.phase,
    fmt(model.pendulum.theta),
    fmt(model.pendulum.omega),
    fmt(model.pendulum.length),
    fmt(jibAngle(model)),
    fmt(model.scroll),
    fmt(revealOf(model)),
    fmt(blockCenter(model).x),
    fmt(blockCenter(model).y),
    fmt(pendulumEnergy(model.pendulum)),
    fmt(marqueeOffset(model)),
    fmt(shownStat(model, model.stats[0])),
    model.phase === "seated" ? "1" : "0",
    fmt(model.dropAt),
    model.reduceMotion ? "1" : "0",
  ].join(" ");
}

export function goldenTrace() {
  const pendulum = makePendulum(0.7, 0, 200);
  const e0 = pendulumEnergy(pendulum);
  for (let i = 0; i < 5; i += 1) pendulumStep(pendulum, 0.1);
  const e1 = pendulumEnergy(pendulum);
  for (let i = 0; i < 20; i += 1) pendulumStep(pendulum, 0.1);
  const e2 = pendulumEnergy(pendulum);
  const cable = makePendulum(0.2, 0.1, 80);
  tweenLength(cable, 200, 1);
  for (let i = 0; i < 5; i += 1) pendulumStep(cable, 0.1);
  const layout = layoutWord("ONYX");
  const seated = makeModel({ reduceMotion: true });
  const cableEnd = segmentsOf(seated).find((item) => item.role === 2);
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `gravity ${fmt(TUNING.gravity)} damp ${fmt(TUNING.damping)}`,
    `jib ${fmt(TUNING.jibStart)} ${fmt(TUNING.jibDuration)} sway ${fmt(TUNING.swayUntil)} drop ${fmt(TUNING.dropDuration)}`,
    `slot ${fmt(layout.slot.x)} ${fmt(layout.slot.y)} trolley ${fmt(layout.slot.x - TUNING.mastX)}`,
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `atan ${fmt(atan(0))} ${fmt(atan(1))} ${fmt(atan(-0.5))}`,
    `ease ${fmt(easeOutCubic(0))} ${fmt(easeOutCubic(0.5))} ${fmt(easeOutCubic(1))}`,
    `energy ${fmt(e0)} ${fmt(e1)} ${fmt(e2)}`,
    `cable ${fmt(cable.length)} ${fmt(cable.theta)} ${fmt(cable.clock)}`,
    `lattice ${segmentsOf(seated).length} ${fmt(cableEnd?.x2 ?? 0)} ${fmt(cableEnd?.y2 ?? 0)}`,
    `vein ${fmt(seated.veins[0].x0)} ${fmt(seated.veins[0].y0)} ${fmt(seated.veins[0].x1)}`,
    `reel ${REEL.motionFrames + REEL.reduceSpan} ${fmt(DEMO_DURATION)}`,
    `word ${layout.text} ${layout.stoneIndex}`,
  ];
  for (const frame of [0, 18, 48, 110, 160, 200, 310, REEL.motionFrames - 1, REEL.motionFrames]) {
    lines.push(`f ${frame} ${body(modelAtFrame(frame))}`);
  }
  const dragged = makeModel({ seed: 5n });
  lines.push(`d 0 ${body(dragged)}`);
  for (let i = 0; i < 12; i += 1) stepModel(dragged, REEL.dt);
  beginDrag(dragged, pivotOf(dragged).x + 100);
  for (let i = 0; i < 8; i += 1) stepModel(dragged, REEL.dt);
  lines.push(`d held ${body(dragged)}`);
  endDrag(dragged);
  for (let i = 0; i < 20; i += 1) stepModel(dragged, REEL.dt);
  lines.push(`d drop ${body(dragged)}`);
  return `${lines.join("\n")}\n`;
}

export { PHASE };
