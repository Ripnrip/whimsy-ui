// Port of BendBracketCore. Constants match BendBracketTuning.swift.
// The golden trace matches Tests/BendBracketCoreTests/Fixtures/golden-trace.txt.

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  navWidth: 172,
  articleX: 184,
  articleTop: 148,
  articleHeight: 656,
  articleInset: 14,
  lineX: 22,
  rowPitch: 74,
  firstRowCenter: 196,
  linePad: 0.78,
  titleRestX: 44,
  titleSlide: 9,
  contentsY: 150,
  wordmarkY: 58,
  deckY: 82,
  stroke: 2.25,
  settledHalf: 22,
  settledReach: 18,
  shoulder: 0.4,
  minimumHalf: 8,
  sampleCount: 80,
  bounce: 0.36,
  dampingRatio: 0.64,
  stiffness: 84,
  widthStiffness: 150,
  widthDamping: 0.76,
  stretchGain: 0.1,
  maxExtraHalf: 36,
  impulseGain: 1.05,
  maxImpulse: 240,
  maxVelocity: 520,
  settleTolerance: 0.08,
  shimmerAmplitude: 0.35,
  shimmerSpeed: 240,
  shimmerRise: 7,
  shimmerFall: 3.2,
  crossfadeDuration: 0.34,
  emphasisSpan: 0.7,
  scrollAnchor: 72,
  defaultSeed: 54,
  wordmark: "FIELD BOOK",
  deck: "A bending line along the coast",
  contentsLabel: "CONTENTS",
  paper: [0.965, 0.949, 0.918],
  rail: [0.945, 0.925, 0.886],
  ink: [0.11, 0.12, 0.15],
  titleDim: [0.45, 0.42, 0.36],
  titleActive: [0.09, 0.18, 0.42],
  line: [0.17, 0.38, 0.82],
  lineCore: [0.1, 0.28, 0.7],
  kicker: [0.17, 0.38, 0.82],
  body: [0.22, 0.2, 0.17],
  rule: [0.76, 0.71, 0.62],
  deckColor: [0.4, 0.37, 0.32],
  accessibilityLabel: "Table of contents",
  accessibilityHint: "Shows the section in the article.",
  nextAction: "Next section",
  previousAction: "Previous section",
  maxFrame: 0.1,
  maxSubstep: 1 / 240,
};

export const REEL = {
  dt: 1 / 60,
  motionFrames: 360,
  reduceSpan: 48,
  reduceCueFrame: 8,
  selectFrame: 28,
  parkStart: 28,
  scrollStart: 168,
  scrollEnd: 268,
};

REEL.totalFrames = REEL.motionFrames + REEL.reduceSpan;
REEL.duration = REEL.totalFrames * REEL.dt;

export const STILLS = [
  { name: "Idle on item 1", frame: 12 },
  { name: "Mid-travel stretch", frame: 36 },
  { name: "Settled on item 4", frame: 130 },
  { name: "Scroll-driven", frame: 330 },
  { name: "Reduce Motion", frame: 378 },
];

const MASK = (1n << 64n) - 1n;

const SECTIONS = [
  ["Opening", 320, "The path starts where the road gives up. A blue line in the margin is enough to keep your place: it bends out, holds the line you are on, and lets the rest of the page stay quiet."],
  ["The Coast", 360, "West of the village the ground turns to shale. You walk it at a low tide, when the rock shelves show and the pools keep the sky. Nothing here is straight for long."],
  ["Materials", 340, "A pencil, a folded chart, and a length of cotton thread. The thread is the measure. Held against the page it shows how far a note has to travel before it sits."],
  ["Method", 380, "Read the margin first. When the section changes, let the mark move with it instead of jumping. A slow stretch, then a settle, is easier to follow than a blink."],
  ["Field Notes", 360, "Noon. Wind from the south. The bracket on the page sat beside Method while the chart scrolled under a thumb, and the two stayed in step without a glance up."],
  ["Results", 340, "Seven sections, one line. The mark found Field Notes, then Results, and a title brightened only when it arrived. The rest of the list stayed in the grain of the paper."],
  ["Closing", 300, "Fold the chart. The line goes straight again, except for the one place you left it. That curve is the page remembering where you were."],
];

function buildSections() {
  let cursor = 0;
  return SECTIONS.map(([title, height, body]) => {
    const section = { title, origin: cursor, height, body };
    cursor += height;
    return section;
  });
}

export const ARTICLE = buildSections();
export const TITLES = ARTICLE.map((section) => section.title);
export const ORIGINS = ARTICLE.map((section) => section.origin);

function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}

function clamp01(x) {
  return clamp(x, 0, 1);
}

function smoothstep(edge0, edge1, x) {
  if (edge0 === edge1) return x < edge0 ? 0 : 1;
  const t = clamp01((x - edge0) / (edge1 - edge0));
  return t * t * (3 - 2 * t);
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

export function rowCenter(index) {
  return TUNING.firstRowCenter + index * TUNING.rowPitch;
}

export function lineTop(count) {
  if (!(count > 0)) return rowCenter(0);
  return rowCenter(0) - TUNING.rowPitch * TUNING.linePad;
}

export function lineBottom(count) {
  const last = Math.max(count, 1) - 1;
  return rowCenter(last) + TUNING.rowPitch * TUNING.linePad;
}

export function bracket(u, shoulder = TUNING.shoulder) {
  if (!Number.isFinite(u)) return 0;
  const au = Math.abs(u);
  if (au >= 1) return 0;
  const span = clamp(shoulder, 0.05, 0.95);
  const flat = 1 - span;
  if (au <= flat) return 1;
  const t = (1 - au) / span;
  return t * t * (3 - 2 * t);
}

export function reachFor(halfWidth) {
  const width = Math.max(halfWidth, TUNING.settledHalf);
  if (!(width > 0)) return 0;
  return TUNING.settledReach * Math.sqrt(TUNING.settledHalf / width);
}

export function shimmer(seed, index) {
  const mixed = (BigInt(seed) ^ (BigInt(index) * 0x9E3779B97F4A7C15n)) & MASK;
  const rng = new SplitMix(mixed);
  return rng.uniform(-1, 1);
}

export function samples(pose, seed, envelope, count, top, bottom) {
  const n = Math.max(count, 2);
  const span = bottom - top;
  if (!Number.isFinite(span) || !(span > 0)) return [];
  const half = Math.max(pose.halfWidth, 1);
  const amount = Number.isFinite(envelope) ? envelope : 0;
  const points = [];
  for (let index = 0; index < n; index += 1) {
    const t = index / (n - 1);
    const y = top + span * t;
    const along = bracket((y - pose.center) / half);
    const wobble = amount * TUNING.shimmerAmplitude * shimmer(seed, index);
    points.push({ x: TUNING.lineX + pose.reach * along + wobble, y });
  }
  return points;
}

export function indexForVisible(tops, anchor) {
  if (!tops.length) return 0;
  const mark = Number.isFinite(anchor) ? anchor : 0;
  let chosen = 0;
  tops.forEach((top, index) => {
    if (Number.isFinite(top) && top <= mark) chosen = index;
  });
  return chosen;
}

export function indexForScroll(offset, origins, anchor) {
  if (!origins.length) return 0;
  const off = Number.isFinite(offset) ? offset : 0;
  const mark = off + (Number.isFinite(anchor) ? anchor : 0);
  let chosen = 0;
  origins.forEach((origin, index) => {
    if (Number.isFinite(origin) && origin <= mark) chosen = index;
  });
  return chosen;
}

export function offsetFor(index, origins, anchor) {
  if (!(index > 0) || index >= origins.length) return 0;
  const mark = Number.isFinite(anchor) ? anchor : 0;
  return Math.max(0, origins[index] - mark + 1);
}

function stepSpring(spring, target, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return;
  let remaining = Math.min(dt, TUNING.maxFrame);
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.maxSubstep);
    const damping = 2 * spring.dampingRatio * Math.sqrt(spring.stiffness);
    const acceleration = spring.stiffness * (target - spring.value) - damping * spring.velocity;
    spring.velocity += acceleration * h;
    spring.value += spring.velocity * h;
    remaining -= h;
  }
}

function spring(value, stiffness, dampingRatio) {
  return { value, velocity: 0, stiffness, dampingRatio };
}

export class BendBracketModel {
  constructor(items = TITLES, selection = 0, seed = TUNING.defaultSeed, scrollOffset = 0, reduceMotion = false) {
    this.items = items.slice();
    const count = this.items.length;
    const clamped = count === 0 ? 0 : clamp(selection, 0, count - 1);
    this.selection = clamped;
    this.reduceMotion = reduceMotion;
    this.seed = seed;
    this.scrollOffset = Number.isFinite(scrollOffset) ? scrollOffset : 0;
    const center = count === 0 ? 0 : rowCenter(clamped);
    this.centerSpring = spring(center, TUNING.stiffness, TUNING.dampingRatio);
    this.widthSpring = spring(TUNING.settledHalf, TUNING.widthStiffness, TUNING.widthDamping);
    this.fadeFrom = clamped;
    this.fadeTo = clamped;
    this.fadeElapsed = TUNING.crossfadeDuration;
    this.shimmerEnvelope = 0;
    this.elapsed = 0;
  }

  get count() {
    return this.items.length;
  }

  get center() {
    return this.centerSpring.value;
  }

  get centerVelocity() {
    return this.reduceMotion ? 0 : this.centerSpring.velocity;
  }

  get halfWidth() {
    const raw = this.widthSpring.value;
    if (!Number.isFinite(raw)) return TUNING.settledHalf;
    return Math.max(raw, TUNING.minimumHalf);
  }

  get reach() {
    return reachFor(this.halfWidth);
  }

  get lineTop() {
    return lineTop(this.count);
  }

  get lineBottom() {
    return lineBottom(this.count);
  }

  get fadeProgress() {
    const duration = TUNING.crossfadeDuration;
    if (!(duration > 0)) return 1;
    return Math.min(1, this.fadeElapsed / duration);
  }

  settledPose(index, opacity) {
    const clamped = clamp(index, 0, Math.max(this.count - 1, 0));
    return {
      center: rowCenter(clamped),
      halfWidth: TUNING.settledHalf,
      reach: TUNING.settledReach,
      opacity,
    };
  }

  get strokes() {
    if (this.count === 0) return [];
    if (this.reduceMotion) {
      const t = this.fadeProgress;
      if (this.fadeFrom === this.fadeTo || t >= 1) return [this.settledPose(this.fadeTo, 1)];
      return [this.settledPose(this.fadeFrom, 1 - t), this.settledPose(this.fadeTo, t)];
    }
    return [{ center: this.center, halfWidth: this.halfWidth, reach: this.reach, opacity: 1 }];
  }

  emphasis(index) {
    if (index < 0 || index >= this.count) return 0;
    if (this.reduceMotion) {
      let weight = 0;
      const t = this.fadeProgress;
      if (index === this.fadeFrom) weight += 1 - t;
      if (index === this.fadeTo) weight += t;
      return clamp(weight, 0, 1);
    }
    const distance = Math.abs(this.center - rowCenter(index));
    const span = TUNING.rowPitch * TUNING.emphasisSpan;
    return 1 - smoothstep(0, span, distance);
  }

  slide(index) {
    return TUNING.titleSlide * this.emphasis(index);
  }

  samplesFor(pose) {
    const envelope = this.reduceMotion ? 0 : this.shimmerEnvelope;
    return samples(pose, this.seed, envelope, TUNING.sampleCount, this.lineTop, this.lineBottom);
  }

  select(raw) {
    if (this.count === 0) return [];
    const next = clamp(raw, 0, this.count - 1);
    if (next === this.selection) return [];
    const previous = this.selection;
    this.selection = next;
    this.retarget(previous);
    return ["tick"];
  }

  setScroll(raw, origins = ORIGINS) {
    const offset = Number.isFinite(raw) ? raw : 0;
    this.scrollOffset = offset;
    return this.select(indexForScroll(offset, origins, TUNING.scrollAnchor));
  }

  parkScroll(raw) {
    this.scrollOffset = Number.isFinite(raw) ? raw : 0;
  }

  setReduceMotion(on) {
    if (on === this.reduceMotion) return;
    this.reduceMotion = on;
    this.shimmerEnvelope = 0;
    if (on) {
      this.fadeFrom = this.selection;
      this.fadeTo = this.selection;
      this.fadeElapsed = TUNING.crossfadeDuration;
      if (this.count > 0) this.centerSpring.value = rowCenter(this.selection);
      this.centerSpring.velocity = 0;
      this.widthSpring.value = TUNING.settledHalf;
      this.widthSpring.velocity = 0;
      this.elapsed = 0;
    } else if (this.count > 0) {
      this.centerSpring.value = rowCenter(this.selection);
      this.centerSpring.velocity = 0;
      this.widthSpring.value = TUNING.settledHalf;
      this.widthSpring.velocity = 0;
      this.fadeFrom = this.selection;
      this.fadeTo = this.selection;
      this.fadeElapsed = TUNING.crossfadeDuration;
    }
  }

  step(dt) {
    if (!Number.isFinite(dt) || !(dt > 0)) return;
    const frame = Math.min(dt, TUNING.maxFrame);
    if (this.reduceMotion) {
      this.advanceFade(frame);
      return;
    }
    if (this.count === 0) return;
    this.elapsed += frame;
    stepSpring(this.centerSpring, rowCenter(this.selection), frame);
    const extra = this.stretchExtra(Math.abs(this.centerSpring.velocity));
    stepSpring(this.widthSpring, TUNING.settledHalf + extra, frame);
    this.advanceShimmer(frame);
  }

  stretchExtra(speed) {
    if (!Number.isFinite(speed)) return 0;
    return Math.min(TUNING.maxExtraHalf, speed * TUNING.stretchGain);
  }

  retarget() {
    if (this.reduceMotion) {
      this.fadeFrom = arguments[0];
      this.fadeTo = this.selection;
      this.fadeElapsed = 0;
      this.centerSpring.value = rowCenter(this.selection);
      this.centerSpring.velocity = 0;
      this.widthSpring.value = TUNING.settledHalf;
      this.widthSpring.velocity = 0;
      this.shimmerEnvelope = 0;
      return;
    }
    const delta = rowCenter(this.selection) - this.centerSpring.value;
    if (delta === 0 || !Number.isFinite(delta)) return;
    const kick = Math.min(TUNING.maxImpulse, Math.abs(delta) * TUNING.impulseGain);
    this.centerSpring.velocity += delta > 0 ? kick : -kick;
    const cap = TUNING.maxVelocity;
    if (this.centerSpring.velocity > cap) this.centerSpring.velocity = cap;
    if (this.centerSpring.velocity < -cap) this.centerSpring.velocity = -cap;
  }

  advanceFade(dt) {
    this.fadeElapsed = Math.min(TUNING.crossfadeDuration, this.fadeElapsed + dt);
    this.shimmerEnvelope = 0;
    this.widthSpring.value = TUNING.settledHalf;
    this.widthSpring.velocity = 0;
    if (this.count > 0) {
      this.centerSpring.value = rowCenter(this.selection);
      this.centerSpring.velocity = 0;
    }
  }

  advanceShimmer(dt) {
    const speed = Math.abs(this.centerSpring.velocity);
    const target = Number.isFinite(speed) ? clamp01(speed / TUNING.shimmerSpeed) : 0;
    const rate = target > this.shimmerEnvelope ? TUNING.shimmerRise : TUNING.shimmerFall;
    const delta = target - this.shimmerEnvelope;
    const limit = rate * dt;
    if (Math.abs(delta) <= limit) this.shimmerEnvelope = target;
    else this.shimmerEnvelope += delta > 0 ? limit : -limit;
  }
}

function smooth(t) {
  const c = clamp(t, 0, 1);
  return c * c * (3 - 2 * c);
}

export function frameCount(time) {
  if (!Number.isFinite(time) || !(time > 0)) return 0;
  return Math.floor(time / REEL.dt + 0.5);
}

export function modelAtFrame(frame) {
  if (frame >= REEL.motionFrames) return reduceModel(frame - REEL.motionFrames);
  return motionModel(Math.max(0, frame));
}

export function modelAt(time) {
  return modelAtFrame(frameCount(time));
}

function motionModel(steps) {
  const model = new BendBracketModel();
  const parked = offsetFor(3, ORIGINS, TUNING.scrollAnchor);
  const later = offsetFor(5, ORIGINS, TUNING.scrollAnchor);
  for (let frame = 0; frame < Math.max(0, steps); frame += 1) {
    if (frame === REEL.selectFrame) model.select(3);
    if (frame >= REEL.parkStart && frame < REEL.scrollStart) {
      const span = REEL.scrollStart - REEL.parkStart;
      const t = span > 0 ? (frame - REEL.parkStart + 1) / span : 1;
      model.parkScroll(parked * smooth(t));
    } else if (frame >= REEL.scrollStart) {
      const span = REEL.scrollEnd - REEL.scrollStart;
      const t = span > 0 ? Math.min(1, (frame - REEL.scrollStart) / span) : 1;
      model.setScroll(parked + (later - parked) * smooth(t), ORIGINS);
    }
    model.step(REEL.dt);
  }
  return model;
}

function reduceModel(local) {
  const model = new BendBracketModel(TITLES, 0, TUNING.defaultSeed, 0, true);
  for (let frame = 0; frame < Math.max(0, local); frame += 1) {
    if (frame === REEL.reduceCueFrame) model.select(3);
    model.step(REEL.dt);
  }
  return model;
}

function samplePair(points, index) {
  if (index < 0 || index >= points.length) return `${fmt(0)} ${fmt(0)}`;
  return `${fmt(points[index].x)} ${fmt(points[index].y)}`;
}

function body(model) {
  const pose = model.strokes[0];
  const points = pose ? model.samplesFor(pose) : [];
  const second = model.strokes.length > 1 ? model.strokes[1] : null;
  return [
    `${model.selection}`,
    fmt(model.center),
    fmt(model.centerVelocity),
    fmt(model.halfWidth),
    fmt(model.reach),
    fmt(model.shimmerEnvelope),
    fmt(model.emphasis(0)),
    fmt(model.emphasis(3)),
    fmt(model.scrollOffset),
    fmt(model.fadeProgress),
    model.reduceMotion ? "1" : "0",
    `${model.strokes.length}`,
    fmt(pose ? pose.opacity : 0),
    fmt(pose ? pose.center : 0),
    fmt(second ? second.opacity : 0),
    fmt(second ? second.center : 0),
    samplePair(points, 0),
    samplePair(points, 40),
    samplePair(points, points.length - 1),
  ].join(" ");
}

export function goldenTrace() {
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `spring ${fmt(TUNING.stiffness)} ${fmt(TUNING.dampingRatio)} ${fmt(TUNING.widthStiffness)} ${fmt(TUNING.widthDamping)}`,
    `kick ${fmt(TUNING.impulseGain)} ${fmt(TUNING.maxImpulse)} ${fmt(TUNING.stretchGain)}`,
    `bracket ${fmt(TUNING.lineX)} ${fmt(TUNING.settledHalf)} ${fmt(TUNING.settledReach)} ${fmt(TUNING.shoulder)}`,
    `rows ${fmt(TUNING.firstRowCenter)} ${fmt(TUNING.rowPitch)} ${TUNING.sampleCount}`,
    `fade ${fmt(TUNING.crossfadeDuration)}`,
    `shimmer ${fmt(shimmer(54, 0))} ${fmt(shimmer(54, 40))}`,
    `bracketShape ${fmt(bracket(0))} ${fmt(bracket(0.85))} ${fmt(bracket(1.2))}`,
    `reel ${REEL.totalFrames} ${fmt(REEL.duration)}`,
  ];
  const model = new BendBracketModel(TITLES, 0, 54);
  const snap = (tag, current) => lines.push(`${tag} ${body(current)}`);
  const note = (tag, events) => {
    lines.push(events.length ? `${tag} e ${events.join(" ")}` : `${tag} e`);
  };
  snap("s", model);
  note("s", model.select(3));
  snap("s", model);
  for (let i = 0; i < 14; i += 1) {
    model.step(REEL.dt);
    snap("s", model);
  }
  note("s", model.setScroll(offsetFor(5, ORIGINS, TUNING.scrollAnchor)));
  snap("s", model);
  const reduced = new BendBracketModel(TITLES, 0, 54, 0, true);
  note("r", reduced.select(3));
  snap("r", reduced);
  for (let i = 0; i < 8; i += 1) {
    reduced.step(REEL.dt);
    snap("r", reduced);
  }
  reduced.setReduceMotion(true);
  snap("r", reduced);
  const frames = STILLS.map((still) => still.frame).concat([0, 28, 29, 168, REEL.totalFrames - 1]);
  const seen = [];
  frames.forEach((frame) => {
    if (seen.includes(frame)) return;
    seen.push(frame);
    lines.push(`f ${frame} ${body(modelAtFrame(frame))}`);
  });
  return `${lines.join("\n")}\n`;
}

export const DEMO_STILLS = STILLS;
export const DEMO_DURATION = REEL.duration;
export function demoAt(time) {
  return modelAt(time);
}
