// MotionKit core, ported to match Sources/MotionKitCore.
// Constants are the Swift MotionKitTuning values. Do not retune one side only.

export const TUNING = {
  canvasWidth: 390,
  canvasHeight: 844,
  snappyResponse: 0.32,
  snappyDamping: 0.86,
  smoothResponse: 0.55,
  smoothDamping: 1,
  bouncyResponse: 0.5,
  bouncyDamping: 0.55,
  minResponse: 0.05,
  revealDuration: 0.45,
  defaultStagger: 0.045,
  dockPeak: 1.72,
  dockInfluence: 140,
  dockIcon: 48,
  trailWidth: 280,
  trailHeight: 72,
  trailRadius: 22,
  trailDuration: 2.4,
  magneticRadius: 120,
  magneticStrength: 0.35,
  magneticMaxPull: 28,
  tiltMaxDegrees: 12,
  blurMax: 28,
  blurLocations: [0, 0.35, 0.7, 1],
  blurWeights: [1, 0.55, 0.18, 0],
  marqueeSpeed: 48,
  marqueeDistance: 520,
  marqueeHover: 0.22,
  dismissDistance: 120,
  dismissVelocity: 900,
  scrambleAlphabet: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789",
  scrambleSteps: 8,
  scrambleSeed: 0x4d0710a7c0fee111n,
  shimmerSpread: 0.34,
  shimmerSpeed: 0.85,
  catalogTitle: "EB27",
  catalogSubtitle: "Desk lamp",
};

const MAX_SUBSTEP = 1 / 240;
const MAX_FRAME = 0.1;

export function fixed(value) {
  if (!Number.isFinite(value)) return "nan";
  const negative = value < 0;
  const rounded = Math.floor(Math.abs(value) * 1_000_000 + 0.5);
  let whole = Math.floor(rounded / 1_000_000);
  let frac = Math.round(rounded - whole * 1_000_000);
  if (frac >= 1_000_000) {
    frac -= 1_000_000;
    whole += 1;
  }
  return `${negative ? "-" : ""}${whole}.${String(frac).padStart(6, "0")}`;
}

function wrap64(value) {
  return BigInt.asUintN(64, value);
}

function splitmix(seed) {
  let state = wrap64(seed);
  return {
    next() {
      state = wrap64(state + 0x9e3779b97f4a7c15n);
      let z = state;
      z = wrap64((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n);
      z = wrap64((z ^ (z >> 27n)) * 0x94d049bb133111ebn);
      return wrap64(z ^ (z >> 31n));
    },
  };
}

export function stiffness(response) {
  const period = Math.max(Number.isFinite(response) ? response : TUNING.smoothResponse, TUNING.minResponse);
  const omega = (2 * Math.PI) / period;
  return omega * omega;
}

export function stepSpring(state, target, dt, response, damping) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return state;
  const k = Math.max(stiffness(response), 0);
  const ratio = Math.max(Number.isFinite(damping) ? damping : 1, 0);
  const c = 2 * ratio * Math.sqrt(k);
  let remaining = Math.min(dt, MAX_FRAME);
  let value = state.value;
  let velocity = state.velocity;
  while (remaining > 1e-12) {
    const h = Math.min(remaining, MAX_SUBSTEP);
    const acceleration = k * (target - value) - c * velocity;
    velocity += acceleration * h;
    value += velocity * h;
    remaining -= h;
  }
  if (!Number.isFinite(value) || !Number.isFinite(velocity)) return state;
  return { value, velocity };
}

export function springSeries(response, damping, frames = 18) {
  let state = { value: 0, velocity: 0 };
  const values = [state.value];
  for (let i = 0; i < frames; i += 1) {
    state = stepSpring(state, 1, 1 / 60, response, damping);
    values.push(state.value);
  }
  return values;
}

const segmenter = new Intl.Segmenter("en", { granularity: "grapheme" });

export function graphemes(text) {
  return [...segmenter.segment(text)].map((part) => part.segment);
}

export function isSpace(glyph) {
  return glyph.length > 0 && /^\s+$/u.test(glyph);
}

export function words(text) {
  const result = [];
  let current = "";
  for (const glyph of graphemes(text)) {
    if (isSpace(glyph)) {
      if (current) {
        result.push(current);
        current = "";
      }
    } else {
      current += glyph;
    }
  }
  if (current) result.push(current);
  return result;
}

export function delays(count, amount) {
  if (count <= 0) return [];
  const step = Number.isFinite(amount) ? Math.max(amount, 0) : 0;
  return Array.from({ length: count }, (_, index) => index * step);
}

export function staggerProgress(index, time, amount, duration) {
  const start = Math.max(index, 0) * (Number.isFinite(amount) ? Math.max(amount, 0) : 0);
  const span = Math.max(Number.isFinite(duration) ? duration : 0, 0.0001);
  const t = Number.isFinite(time) ? time : 0;
  return Math.min(Math.max((t - start) / span, 0), 1);
}

export function revealPose(preset, progress) {
  const p = Math.min(Math.max(Number.isFinite(progress) ? progress : 1, 0), 1);
  if (preset === "fade") return { opacity: p, blur: 0, offsetY: 0, scale: 1 };
  if (preset === "blur") return { opacity: 1, blur: (1 - p) * 14, offsetY: 0, scale: 1 };
  if (preset === "slide") return { opacity: p, blur: 0, offsetY: (1 - p) * 14, scale: 1 };
  if (preset === "scale") return { opacity: p, blur: 0, offsetY: 0, scale: 0.82 + 0.18 * p };
  return { opacity: p, blur: (1 - p) * 10, offsetY: (1 - p) * 6, scale: 1 };
}

export function resolvedCount(count, step, steps) {
  if (count <= 0) return 0;
  if (steps <= 0 || step >= steps) return count;
  if (step <= 0) return 0;
  return Math.min(count, Math.floor((step * count) / steps));
}

export function resolveOrder(count, seed) {
  const order = Array.from({ length: Math.max(count, 0) }, (_, index) => index);
  if (count <= 1) return order;
  const rng = splitmix(seed);
  for (let i = count - 1; i > 0; i -= 1) {
    const j = Number(rng.next() % BigInt(i + 1));
    const swap = order[i];
    order[i] = order[j];
    order[j] = swap;
  }
  return order;
}

export function scrambleGlyph(seed, step, index) {
  const alphabet = TUNING.scrambleAlphabet;
  const mixed = wrap64(
    wrap64(seed) +
      wrap64(BigInt(Math.max(step, 0)) * 0x9e3779b97f4a7c15n) +
      wrap64(BigInt(Math.max(index, 0)) * 0xbf58476d1ce4e5b9n),
  );
  const rng = splitmix(mixed);
  return alphabet[Number(rng.next() % BigInt(alphabet.length))];
}

export function scrambleFrame(target, step, steps, seed) {
  const glyphs = graphemes(target);
  if (!glyphs.length) return "";
  const order = resolveOrder(glyphs.length, seed);
  const lockedCount = resolvedCount(glyphs.length, step, steps);
  const locked = new Set(order.slice(0, lockedCount));
  return glyphs
    .map((glyph, index) => {
      if (locked.has(index) || isSpace(glyph)) return glyph;
      return scrambleGlyph(seed, Math.max(step, 0), index);
    })
    .join("");
}

export function scrambleSequence(target, steps, seed) {
  const count = Math.max(steps, 0);
  const frames = [];
  for (let step = 0; step <= count; step += 1) frames.push(scrambleFrame(target, step, count, seed));
  return frames;
}

export function morphDiff(source, destination) {
  const fromGlyphs = graphemes(source);
  const toGlyphs = graphemes(destination);
  const used = toGlyphs.map(() => false);
  const persists = [];
  const exits = [];
  fromGlyphs.forEach((glyph, index) => {
    const match = toGlyphs.findIndex((candidate, candidateIndex) => !used[candidateIndex] && candidate === glyph);
    if (match >= 0) {
      used[match] = true;
      persists.push({ kind: "persist", glyph, source: index, destination: match });
    } else {
      exits.push({ kind: "exit", glyph, source: index, destination: -1 });
    }
  });
  const enters = [];
  toGlyphs.forEach((glyph, index) => {
    if (!used[index]) enters.push({ kind: "enter", glyph, source: -1, destination: index });
  });
  return [...persists, ...exits, ...enters];
}

function groupThousands(digits, enabled) {
  if (!enabled || digits.length <= 3) return digits;
  let out = "";
  const chars = [...digits].reverse();
  chars.forEach((character, offset) => {
    if (offset > 0 && offset % 3 === 0) out = `,${out}`;
    out = character + out;
  });
  return out;
}

function digitBody(absolute, fractionDigits, grouped = false) {
  const digits = Math.min(Math.max(fractionDigits, 0), 6);
  const capped = Math.min(absolute, 999_999_999);
  if (digits === 0) return groupThousands(String(Math.round(capped)), grouped);
  const scale = 10 ** digits;
  const scaled = Math.round(capped * scale);
  const whole = Math.floor(scaled / scale);
  const fraction = scaled % scale;
  return `${groupThousands(String(whole), grouped)}.${String(fraction).padStart(digits, "0")}`;
}

function numberParts(value, style, fractionDigits = 0) {
  const safe = Number.isFinite(value) ? value : 0;
  const negative = safe < 0;
  const body = digitBody(Math.abs(safe), fractionDigits, style === "currency");
  if (style === "currency") return { prefix: "$", negative, body, suffix: "" };
  if (style === "percent") return { prefix: "", negative, body, suffix: "%" };
  return { prefix: "", negative, body, suffix: "" };
}

function isDigitGlyph(glyph) {
  return glyph.length === 1 && glyph >= "0" && glyph <= "9";
}

export function formatNumber(value, style, fractionDigits = 0) {
  const parts = numberParts(value, style, fractionDigits);
  return parts.prefix + (parts.negative ? "-" : "") + parts.body + parts.suffix;
}

export function digitPlan(from, to, style, fractionDigits = 0) {
  const start = numberParts(from, style, fractionDigits);
  const end = numberParts(to, style, fractionDigits);
  const columns = graphemes(start.prefix).map((glyph) => ({ from: glyph, to: glyph, rolls: false }));
  if (start.negative || end.negative) {
    columns.push({ from: start.negative ? "-" : " ", to: end.negative ? "-" : " ", rolls: false });
  }
  const fromBody = graphemes(start.body);
  const toBody = graphemes(end.body);
  const width = Math.max(fromBody.length, toBody.length);
  const paddedFrom = [...Array(width - fromBody.length).fill(" "), ...fromBody];
  const paddedTo = [...Array(width - toBody.length).fill(" "), ...toBody];
  for (let index = 0; index < width; index += 1) {
    const source = paddedFrom[index];
    const destination = paddedTo[index];
    columns.push({ from: source, to: destination, rolls: isDigitGlyph(source) || isDigitGlyph(destination) });
  }
  for (const glyph of graphemes(start.suffix)) columns.push({ from: glyph, to: glyph, rolls: false });
  return {
    columns,
    fromText: columns.map((column) => column.from).join(""),
    toText: columns.map((column) => column.to).join(""),
  };
}

export function dockLayout(pointer, count, icon = TUNING.dockIcon, gap = 14, containerWidth = 346, peak = TUNING.dockPeak, influence = TUNING.dockInfluence) {
  const side = Math.max(Number.isFinite(icon) ? icon : 0, 1);
  const spacing = Math.max(Number.isFinite(gap) ? gap : 0, 0);
  const container = Math.max(Number.isFinite(containerWidth) ? containerWidth : 0, 0);
  if (count <= 0 || container <= 0) return [];
  const restTotal = count * side + Math.max(count - 1, 0) * spacing;
  const restOrigin = (container - restTotal) / 2;
  const scales = Array.from({ length: count }, (_, index) => {
    if (!Number.isFinite(pointer)) return 1;
    const restCenter = restOrigin + index * (side + spacing) + side / 2;
    return dockScale(pointer - restCenter, peak, influence);
  });
  const widths = (factor) => scales.map((value) => side * (1 + (value - 1) * factor));
  const total = (sized) => sized.reduce((sum, width) => sum + width, 0) + Math.max(count - 1, 0) * spacing;
  let factor = 1;
  let sized = widths(factor);
  if (total(sized) > container) {
    let low = 0;
    let high = 1;
    for (let step = 0; step < 24; step += 1) {
      const mid = (low + high) / 2;
      if (total(widths(mid)) > container) high = mid;
      else low = mid;
    }
    factor = low;
    sized = widths(factor);
  }
  if (total(sized) > container) {
    const room = Math.max(container - Math.max(count - 1, 0) * spacing, 0);
    const fitted = room / count;
    sized = Array.from({ length: count }, () => fitted);
  }
  let cursor = (container - total(sized)) / 2;
  return sized.map((width) => {
    const slot = { minX: cursor, width, scale: width / side, center: cursor + width / 2, maxX: cursor + width };
    cursor += width + spacing;
    return slot;
  });
}

export function dockScale(distance, peak = TUNING.dockPeak, influence = TUNING.dockInfluence) {
  const limit = Math.max(Number.isFinite(peak) ? peak : 1, 1);
  const reach = Math.max(Number.isFinite(influence) ? influence : 1, 0.000001);
  const d = Math.abs(distance);
  if (!Number.isFinite(d) || d >= reach) return 1;
  const window = (Math.cos(Math.PI * d / reach) + 1) * 0.5;
  return Math.min(Math.max(1 + (limit - 1) * window, 1), limit);
}

function trailBox(width, height, radius) {
  const w = Math.max(Number.isFinite(width) ? width : 0, 0);
  const h = Math.max(Number.isFinite(height) ? height : 0, 0);
  const r = Math.min(Math.max(Number.isFinite(radius) ? radius : 0, 0), Math.min(w, h) / 2);
  return { width: w, height: h, radius: r, top: Math.max(w - 2 * r, 0), side: Math.max(h - 2 * r, 0) };
}

export function trailPerimeter(width, height, radius) {
  const size = trailBox(width, height, radius);
  const corner = (Math.PI * size.radius) / 2;
  return 2 * size.top + 2 * size.side + 4 * corner;
}

export function trailSample(width, height, radius, distance) {
  const size = trailBox(width, height, radius);
  const length = trailPerimeter(size.width, size.height, size.radius);
  if (length <= 0 || !Number.isFinite(distance)) return { x: size.radius, y: 0, angle: 0 };
  let d = distance % length;
  if (d < 0) d += length;
  if (d >= length) d = 0;
  const { radius: r, width: w, height: h } = size;
  const corner = (Math.PI * r) / 2;
  if (d <= size.top) return { x: r + d, y: 0, angle: 0 };
  d -= size.top;
  if (d <= corner) {
    const u = corner === 0 ? 0 : d / corner;
    const a = u * (Math.PI / 2);
    return { x: w - r + r * Math.sin(a), y: r - r * Math.cos(a), angle: a };
  }
  d -= corner;
  if (d <= size.side) return { x: w, y: r + d, angle: Math.PI / 2 };
  d -= size.side;
  if (d <= corner) {
    const u = corner === 0 ? 0 : d / corner;
    const a = u * (Math.PI / 2);
    return { x: w - r + r * Math.cos(a), y: h - r + r * Math.sin(a), angle: Math.PI / 2 + a };
  }
  d -= corner;
  if (d <= size.top) return { x: w - r - d, y: h, angle: Math.PI };
  d -= size.top;
  if (d <= corner) {
    const u = corner === 0 ? 0 : d / corner;
    const a = u * (Math.PI / 2);
    return { x: r - r * Math.sin(a), y: h - r + r * Math.cos(a), angle: Math.PI + a };
  }
  d -= corner;
  if (d <= size.side) return { x: 0, y: h - r - d, angle: (3 * Math.PI) / 2 };
  d -= size.side;
  const u = corner === 0 ? 0 : Math.min(Math.max(d / corner, 0), 1);
  const a = u * (Math.PI / 2);
  let angle = (3 * Math.PI) / 2 + a;
  if (angle >= 2 * Math.PI) angle -= 2 * Math.PI;
  return { x: r - r * Math.cos(a), y: r - r * Math.sin(a), angle };
}

export function trailAt(width, height, radius, time, duration) {
  const length = trailPerimeter(width, height, radius);
  const span = duration > 0 && Number.isFinite(duration) ? duration : 1;
  const t = Number.isFinite(time) ? time : 0;
  let turns = (t / span) % 1;
  if (turns < 0) turns += 1;
  if (turns >= 1) turns = 0;
  return trailSample(width, height, radius, turns * length);
}

export function magneticFalloff(distance, radius) {
  const reach = Number.isFinite(radius) ? radius : 0;
  if (reach <= 0) return 0;
  const d = Number.isFinite(distance) ? distance : reach;
  if (d <= 0) return 1;
  if (d >= reach) return 0;
  const t = 1 - d / reach;
  return t * t;
}

export function magneticOffset(pointerX, pointerY, radius = TUNING.magneticRadius, strength = TUNING.magneticStrength, maxPull = TUNING.magneticMaxPull) {
  if (!Number.isFinite(pointerX) || !Number.isFinite(pointerY)) return { x: 0, y: 0 };
  const reach = Math.max(Number.isFinite(radius) ? radius : 0, 0);
  const gain = Math.max(Number.isFinite(strength) ? strength : 0, 0);
  const cap = Math.max(Number.isFinite(maxPull) ? maxPull : 0, 0);
  const distance = Math.hypot(pointerX, pointerY);
  if (distance === 0 || distance >= reach || reach === 0) return { x: 0, y: 0 };
  const pull = Math.min(cap, distance * gain) * magneticFalloff(distance, reach);
  const scale = pull / distance;
  return { x: pointerX * scale, y: pointerY * scale };
}

export function tiltAngles(dragX, dragY, width, height, maxDegrees = TUNING.tiltMaxDegrees) {
  const limit = Math.abs(Number.isFinite(maxDegrees) ? maxDegrees : 0);
  const halfW = Math.max((Number.isFinite(width) ? width : 0) / 2, 0.0001);
  const halfH = Math.max((Number.isFinite(height) ? height : 0) / 2, 0.0001);
  const x = Number.isFinite(dragX) ? dragX : 0;
  const y = Number.isFinite(dragY) ? dragY : 0;
  const yaw = Math.min(Math.max((x / halfW) * limit, -limit), limit);
  const pitch = Math.min(Math.max((-y / halfH) * limit, -limit), limit);
  return { yaw, pitch };
}

export function blurStops(edge, maxRadius = TUNING.blurMax) {
  const cap = Math.max(Number.isFinite(maxRadius) ? maxRadius : 0, 0);
  const weights = edge === "top" ? TUNING.blurWeights : [...TUNING.blurWeights].reverse();
  return TUNING.blurLocations.map((location, index) => ({ location, radius: cap * weights[index] }));
}

export function marqueeOffset(time, distance, speed = TUNING.marqueeSpeed, hovering = false, hoverFactor = TUNING.marqueeHover, speedMultiplier = 1) {
  const span = Number.isFinite(distance) ? distance : 0;
  if (span <= 0) return 0;
  const cruise = Number.isFinite(speed) ? Math.max(speed, 0) : 0;
  const hover = Number.isFinite(hoverFactor) ? Math.max(hoverFactor, 0) : 0;
  const multiplier = Number.isFinite(speedMultiplier) ? Math.max(speedMultiplier, 0) : 0;
  const velocity = cruise * (hovering ? hover : 1) * multiplier;
  const t = Number.isFinite(time) ? time : 0;
  let wrapped = (t * velocity) % span;
  if (wrapped < 0) wrapped += span;
  if (wrapped >= span) wrapped = 0;
  return wrapped;
}

export function shimmerPhase(time, speed) {
  const rate = Number.isFinite(speed) ? Math.max(speed, 0) : 0;
  const t = Number.isFinite(time) ? time : 0;
  let cycle = (t * rate) % 1;
  if (cycle < 0) cycle += 1;
  return -0.2 + 1.4 * cycle;
}

export function glowSample(mode, time, reduceMotion) {
  if (reduceMotion || mode === "static") return { angle: 0, opacity: 0.55, hue: 0.62 };
  const t = Number.isFinite(time) ? time : 0;
  if (mode === "rotate") {
    let angle = (t * 0.9) % (2 * Math.PI);
    if (angle < 0) angle += 2 * Math.PI;
    return { angle, opacity: 0.7, hue: 0.62 };
  }
  if (mode === "pulse") {
    const wave = 0.5 + 0.5 * Math.sin(t * 3.2);
    return { angle: 0, opacity: 0.45 + 0.35 * wave, hue: 0.62 };
  }
  if (mode === "breathe") {
    const wave = 0.5 + 0.5 * Math.sin(t * 1.4);
    return { angle: 0, opacity: 0.35 + 0.4 * wave, hue: 0.62 };
  }
  if (mode === "colorShift") return { angle: 0, opacity: 0.65, hue: 0.62 + 0.08 * Math.sin(t * 0.7) };
  return { angle: 0, opacity: 0.55, hue: 0.62 };
}

export function createDialog() {
  return { phase: "collapsed", drag: 0 };
}

export function dialogOpen(machine) {
  if (machine.phase !== "collapsed") return machine;
  return { phase: "expanding", drag: 0 };
}

export function dialogFinishExpand(machine) {
  if (machine.phase !== "expanding") return machine;
  return { phase: "expanded", drag: 0 };
}

export function dialogDragChanged(machine, translation) {
  if (machine.phase !== "expanded") return machine;
  const y = Number.isFinite(translation) ? translation : 0;
  return { phase: machine.phase, drag: Math.max(0, y) };
}

export function dialogDragEnded(machine, translation, velocity) {
  if (machine.phase !== "expanded") return machine;
  const travel = Math.max(0, Number.isFinite(translation) ? translation : 0);
  const speed = Number.isFinite(velocity) ? velocity : 0;
  if (travel >= TUNING.dismissDistance || speed >= TUNING.dismissVelocity) {
    return { phase: "dismissing", drag: travel };
  }
  return { phase: "expanded", drag: 0 };
}

export function dialogClose(machine) {
  if (machine.phase !== "expanded" && machine.phase !== "expanding") return machine;
  return { phase: "dismissing", drag: machine.drag };
}

export function dialogFinishDismiss(machine) {
  if (machine.phase !== "dismissing") return machine;
  return { phase: "collapsed", drag: 0 };
}

function token(glyph) {
  return glyph === " " ? "_" : glyph;
}

function rollLine(style, from, to) {
  const plan = digitPlan(from, to, style);
  const pairs = plan.columns.map((column) => token(column.from) + token(column.to)).join(" ");
  return `roll ${style} ${Math.round(from)} ${Math.round(to)} ${pairs}`;
}

export function goldenTrace() {
  const lines = [
    "v1",
    `preset snappy ${fixed(TUNING.snappyResponse)} ${fixed(TUNING.snappyDamping)}`,
    `preset smooth ${fixed(TUNING.smoothResponse)} ${fixed(TUNING.smoothDamping)}`,
    `preset bouncy ${fixed(TUNING.bouncyResponse)} ${fixed(TUNING.bouncyDamping)}`,
    `dock ${fixed(TUNING.dockPeak)} ${fixed(TUNING.dockInfluence)}`,
    `trail ${fixed(TUNING.trailWidth)} ${fixed(TUNING.trailHeight)} ${fixed(TUNING.trailRadius)} ${fixed(TUNING.trailDuration)}`,
    `spring bouncy ${springSeries(TUNING.bouncyResponse, TUNING.bouncyDamping).map(fixed).join(" ")}`,
    `spring smooth ${springSeries(TUNING.smoothResponse, TUNING.smoothDamping).map(fixed).join(" ")}`,
    `dockcurve ${[-160, -140, -70, 0, 70, 140, 160].map((distance) => fixed(dockScale(distance))).join(" ")}`,
  ];
  const times = [0, 0.6, 1.2, 1.8, 2.4, 4.8];
  const trail = ["trailpos"];
  for (const time of times) {
    const sample = trailAt(TUNING.trailWidth, TUNING.trailHeight, TUNING.trailRadius, time, TUNING.trailDuration);
    trail.push(fixed(sample.x), fixed(sample.y));
  }
  lines.push(trail.join(" "));
  lines.push(
    `scramble ${TUNING.scrambleSeed.toString(16)} LUMEN ${scrambleSequence("LUMEN", 6, TUNING.scrambleSeed).join("|")}`,
  );
  lines.push(rollLine("decimal", 99, 100));
  lines.push(rollLine("decimal", -99, -100));
  lines.push(rollLine("decimal", 5, -12));
  lines.push(rollLine("currency", 99, 100));
  lines.push(rollLine("percent", 99, 100));
  return `${lines.join("\n")}\n`;
}

export const DOCK_ITEMS = [
  { id: "spark", title: "Spark", symbol: "✦" },
  { id: "type", title: "Type", symbol: "Aa" },
  { id: "count", title: "Count", symbol: "12" },
  { id: "stack", title: "Stack", symbol: "▣" },
  { id: "orbit", title: "Orbit", symbol: "◎" },
];
