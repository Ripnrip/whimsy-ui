// Port of MonolineLoaderCore. Constants match MonolineTuning.swift.
// The golden trace matches Tests/MonolineLoaderCoreTests/Fixtures/golden-trace.txt.

const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / TWO_PI;
const MASK = (1n << 64n) - 1n;

export const STYLES = [
  "cradle", "orbit", "polygon", "equalizer", "pendulum", "star", "cube", "chase",
  "helix", "radar", "comet", "bounce", "hourglass", "breath", "figure", "spiral",
];

const SPOKEN = {
  cradle: "Newton's cradle",
  orbit: "Orbiting dot",
  polygon: "Morphing polygon",
  equalizer: "Equalizer",
  pendulum: "Pendulum",
  star: "Spinning star",
  cube: "Wireframe cube",
  chase: "Chasing dots",
  helix: "DNA helix",
  radar: "Radar ping",
  comet: "Comet",
  bounce: "Bouncing dots",
  hourglass: "Hourglass",
  breath: "Breathing ring",
  figure: "Figure eight",
  spiral: "Spiral",
};

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  columns: 6,
  rows: 9,
  cell: 46,
  gap: 12,
  stroke: 1.5,
  wavePeriod: 4,
  waveWidth: 0.1,
  pulsePeriod: 2,
  defaultSeed: 0x4d0a0e11,
  loadingLabel: "Loading",
  gridValue: "6 by 9",
  paper: [11 / 255, 11 / 255, 12 / 255],
  warm: [246 / 255, 241 / 255, 232 / 255],
  coral: [1, 106 / 255, 61 / 255],
  peach: [244 / 255, 185 / 255, 160 / 255],
  wordmark: "MONOLINE",
  wordmarkY: 112,
};

TUNING.gridWidth = TUNING.columns * TUNING.cell + (TUNING.columns - 1) * TUNING.gap;
TUNING.gridHeight = TUNING.rows * TUNING.cell + (TUNING.rows - 1) * TUNING.gap;
TUNING.gridOriginX = (TUNING.sceneWidth - TUNING.gridWidth) / 2;
TUNING.gridOriginY = (TUNING.sceneHeight - TUNING.gridHeight) / 2;

const PERIOD = {
  cradle: 2, orbit: 2, polygon: 4, equalizer: 1, pendulum: 2, star: 2, cube: 4,
  chase: 1, helix: 2, radar: 2, comet: 1, bounce: 1, hourglass: 2, breath: 2,
  figure: 2, spiral: 4,
};

export const DEMO_DURATION = TUNING.wavePeriod;
export const DEMO_STILLS = [
  { name: "0.0 s", time: 0 },
  { name: "0.8 s", time: 0.8 },
  { name: "1.6 s", time: 1.6 },
  { name: "2.4 s", time: 2.4 },
  { name: "3.2 s", time: 3.2 },
  { name: "Reduce Motion", time: 0.8, reduceMotion: true },
];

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

function lerp(a, b, t) {
  return a + (b - a) * t;
}

function fract(x) {
  if (!Number.isFinite(x)) return 0;
  return x - Math.floor(x);
}

function lerpRGB(a, b, t) {
  return [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
}

export function periodOf(style) {
  return PERIOD[style];
}

export function pulse(t) {
  const u = Number.isFinite(t) ? fract(t / TUNING.pulsePeriod) : 0;
  const raised = 0.5 + 0.5 * sin(TWO_PI * u);
  return 0.45 + 0.55 * raised;
}

export function wave(column, row, time) {
  if (!Number.isFinite(time)) return 0;
  const steps = TUNING.columns + TUNING.rows - 1;
  const diag = (column + row) / steps;
  const travel = fract(time / TUNING.wavePeriod);
  let delta = fract(travel - diag);
  if (delta > 0.5) delta -= 1;
  const distance = Math.abs(delta);
  if (distance >= TUNING.waveWidth) return 0;
  const u = 1 - distance / TUNING.waveWidth;
  return u * u * (3 - 2 * u);
}

export function strokeColor(waveAmount) {
  return lerpRGB(TUNING.warm, TUNING.coral, clamp01(waveAmount));
}

export function bloomColor(waveAmount) {
  const w = clamp01(waveAmount);
  return lerpRGB(TUNING.peach, TUNING.coral, w * 0.65);
}

export function bloomOpacity(waveAmount) {
  const w = clamp01(waveAmount);
  return w * w * 0.78;
}

function splitmix(state) {
  let s = (state + 0x9e3779b97f4a7c15n) & MASK;
  let z = s;
  z = ((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n) & MASK;
  z = ((z ^ (z >> 27n)) * 0x94d049bb133111ebn) & MASK;
  const value = (z ^ (z >> 31n)) & MASK;
  return { state: s, value };
}

export function phaseOffset(index, seed = TUNING.defaultSeed) {
  const mixed = (BigInt(seed) + BigInt(index) * 0x9e3779b97f4a7c15n) & MASK;
  const rolled = splitmix(mixed);
  return Number(rolled.value >> 11n) / 2 ** 53;
}

function stroke(points, closed = false, weight = 1) {
  return { points, closed, weight };
}

function dot(x, y, radius, weight = 1, emphasis = 0) {
  return { center: { x, y }, radius, weight, emphasis };
}

function polar(angle, radius) {
  return { x: cos(angle) * radius, y: sin(angle) * radius };
}

function circle(radius, segments, phase = 0) {
  const points = [];
  for (let i = 0; i < segments; i += 1) {
    points.push(polar(phase + TWO_PI * i / segments, radius));
  }
  return points;
}

function mark(strokes, dots, opacity = 1) {
  return { strokes, dots, opacity };
}

function cradle(u) {
  const count = 5;
  const span = 1.04;
  const topY = -0.58;
  const length = 0.64;
  const amp = 0.42;
  const left = u < 0.5 ? -amp * sin(u * TWO_PI) : 0;
  const right = u >= 0.5 ? amp * sin((u - 0.5) * TWO_PI) : 0;
  const strokes = [stroke([{ x: -0.64, y: topY }, { x: 0.64, y: topY }], false, 0.85)];
  const dots = [];
  for (let i = 0; i < count; i += 1) {
    const pivotX = -span / 2 + span * i / (count - 1);
    const angle = i === 0 ? left : (i === count - 1 ? right : 0);
    const bob = { x: pivotX + sin(angle) * length, y: topY + cos(angle) * length };
    strokes.push(stroke([{ x: pivotX, y: topY }, bob], false, 0.9));
    const moving = i === 0 || i === count - 1;
    dots.push({
      center: bob,
      radius: 0.075,
      weight: 1,
      emphasis: moving ? Math.min(1, Math.abs(angle) / amp) : 0,
    });
  }
  return mark(strokes, dots);
}

function orbit(u) {
  const radius = 0.62;
  const angle = -HALF_PI + TWO_PI * u;
  return mark(
    [stroke(circle(radius, 28), true, 0.55)],
    [{ center: polar(angle, radius), radius: 0.078, weight: 1, emphasis: 1 }],
  );
}

function polyRadius(sides, theta) {
  const sector = TWO_PI / sides;
  const shifted = theta + HALF_PI;
  let ang = fract(shifted / sector) * sector;
  ang -= sector / 2;
  const half = PI / sides;
  return cos(half) / Math.max(cos(ang), 0.15);
}

function polygon(u) {
  const sides = [3, 4, 5, 6];
  const scaled = u * 4;
  const index = Math.min(Math.floor(scaled), 3);
  const local = scaled - index;
  const eased = local * local * (3 - 2 * local);
  const from = sides[index];
  const to = sides[(index + 1) % sides.length];
  const samples = 36;
  const points = [];
  for (let i = 0; i < samples; i += 1) {
    const theta = -HALF_PI + TWO_PI * i / samples;
    const radius = lerp(polyRadius(from, theta), polyRadius(to, theta), eased) * 0.70;
    points.push(polar(theta, radius));
  }
  return mark([stroke(points, true)], []);
}

function equalizer(u) {
  const xs = [-0.64, -0.32, 0, 0.32, 0.64];
  const harmonics = [1, 2, 3, 2, 1];
  const phases = [0, 0.9, 1.7, 2.4, 0.4];
  const base = 0.58;
  const strokes = xs.map((x, i) => {
    const raised = 0.5 + 0.5 * sin(TWO_PI * harmonics[i] * u + phases[i]);
    const height = 0.16 + 0.78 * raised;
    return stroke([{ x, y: base }, { x, y: base - height }]);
  });
  return mark(strokes, []);
}

function pendulum(u) {
  const pivot = { x: 0, y: -0.66 };
  const length = 0.86;
  const angle = 0.48 * sin(TWO_PI * u);
  const bob = { x: pivot.x + sin(angle) * length, y: pivot.y + cos(angle) * length };
  return mark(
    [stroke([pivot, bob])],
    [{ center: bob, radius: 0.08, weight: 1, emphasis: 1 }],
  );
}

function star(u) {
  const rotation = TWO_PI * u;
  const points = [];
  for (let i = 0; i < 10; i += 1) {
    const radius = i % 2 === 0 ? 0.70 : 0.30;
    const angle = -HALF_PI + rotation + i * (PI / 5);
    points.push(polar(angle, radius));
  }
  return mark([stroke(points, true)], []);
}

function cube(u) {
  const half = 0.40;
  const yaw = TWO_PI * u;
  const tilt = 0.62;
  const corners = [
    [-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1],
    [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1],
  ];
  const c = cos(yaw);
  const s = sin(yaw);
  const projected = corners.map((corner) => {
    const x0 = corner[0] * half;
    const y0 = corner[1] * half;
    const z0 = corner[2] * half;
    const x = x0 * c - z0 * s;
    const z = x0 * s + z0 * c;
    const y = y0 * cos(tilt) - z * sin(tilt);
    return { x: x * 1.15, y: y * 1.15 };
  });
  const edges = [
    [0, 1], [1, 2], [2, 3], [3, 0],
    [4, 5], [5, 6], [6, 7], [7, 4],
    [0, 4], [1, 5], [2, 6], [3, 7],
  ];
  return mark(edges.map((edge) => stroke([projected[edge[0]], projected[edge[1]]])), []);
}

function chase(u) {
  const count = 8;
  const radius = 0.58;
  const head = u * count;
  const dots = [];
  for (let i = 0; i < count; i += 1) {
    let behind = head - i;
    behind -= Math.floor(behind / count) * count;
    if (behind > count / 2) behind = count - behind;
    const closeness = Math.max(0, 1 - behind / 2.4);
    const weight = 0.28 + 0.72 * closeness;
    const angle = -HALF_PI + TWO_PI * i / count;
    dots.push({
      center: polar(angle, radius),
      radius: 0.040 + 0.042 * closeness,
      weight,
      emphasis: closeness,
    });
  }
  return mark([stroke(circle(radius, 28), true, 0.28)], dots);
}

function helix(u) {
  const count = 11;
  const a = [];
  const b = [];
  const dots = [];
  const rungs = [];
  for (let i = 0; i < count; i += 1) {
    const f = i / (count - 1);
    const x = lerp(-0.70, 0.70, f);
    const theta = TWO_PI * (f * 1.5 + u);
    const y1 = sin(theta) * 0.40;
    const y2 = sin(theta + PI) * 0.40;
    const p1 = { x, y: y1 };
    const p2 = { x, y: y2 };
    a.push(p1);
    b.push(p2);
    dots.push({ center: p1, radius: 0.048, weight: 1, emphasis: i === Math.floor(count / 2) ? 1 : 0 });
    dots.push({ center: p2, radius: 0.048, weight: 1, emphasis: 0 });
    rungs.push(stroke([p1, p2], false, 0.32));
  }
  return mark([stroke(a), stroke(b), ...rungs], dots);
}

function radar(u) {
  const strokes = [];
  for (let i = 0; i < 3; i += 1) {
    const life = fract(u + i / 3);
    const radius = 0.12 + 0.62 * life;
    strokes.push(stroke(circle(radius, 28), true, 1 - life));
  }
  const angle = -HALF_PI + TWO_PI * u;
  const tip = polar(angle, 0.70);
  strokes.push(stroke([{ x: 0, y: 0 }, tip], false, 0.9));
  return mark(strokes, [
    { center: tip, radius: 0.055, weight: 1, emphasis: 1 },
    { center: { x: 0, y: 0 }, radius: 0.035, weight: 0.7, emphasis: 0 },
  ]);
}

function comet(u) {
  const headAngle = -HALF_PI + TWO_PI * u;
  const tail = 1.15;
  const count = 12;
  const radius = 0.60;
  const points = [];
  const dots = [];
  for (let i = 0; i < count; i += 1) {
    const f = i / (count - 1);
    const point = polar(headAngle - f * tail, radius);
    points.push(point);
    const fade = 1 - f;
    dots.push({
      center: point,
      radius: 0.030 + 0.048 * fade,
      weight: 0.15 + 0.85 * fade,
      emphasis: i === 0 ? 1 : 0,
    });
  }
  return mark(
    [stroke(circle(radius, 28), true, 0.22), stroke(points, false, 0.8)],
    dots,
  );
}

function bounce(u) {
  const floorY = 0.60;
  const height = 0.92;
  const bob = (phase) => floorY - height * Math.abs(sin(PI * (u + phase)));
  return mark(
    [stroke([{ x: -0.62, y: floorY }, { x: 0.62, y: floorY }], false, 0.7)],
    [
      { center: { x: -0.30, y: bob(0) }, radius: 0.072, weight: 1, emphasis: 1 },
      { center: { x: 0.30, y: bob(0.5) }, radius: 0.072, weight: 1, emphasis: 1 },
    ],
  );
}

function hourglass(u) {
  const outline = [
    stroke([{ x: -0.46, y: -0.66 }, { x: 0.46, y: -0.66 }], false, 0.85),
    stroke([{ x: -0.46, y: -0.66 }, { x: -0.045, y: 0 }, { x: -0.46, y: 0.66 }]),
    stroke([{ x: 0.46, y: -0.66 }, { x: 0.045, y: 0 }, { x: 0.46, y: 0.66 }]),
    stroke([{ x: -0.46, y: 0.66 }, { x: 0.46, y: 0.66 }], false, 0.85),
  ];
  const twist = TWO_PI * u;
  const arm = { x: cos(twist) * 0.26, y: sin(twist) * 0.07 };
  const strokes = outline.concat([
    stroke([{ x: -arm.x, y: -arm.y }, { x: arm.x, y: arm.y }], false, 0.95),
  ]);
  const dots = [];
  const count = 8;
  for (let i = 0; i < count; i += 1) {
    const p = fract(u + i / count);
    const y = lerp(-0.50, 0.50, p);
    const pinch = 1 - Math.abs(p * 2 - 1);
    const width = lerp(0.30, 0.035, pinch);
    const x = sin(twist + i * 0.85) * width;
    dots.push({
      center: { x, y },
      radius: 0.040,
      weight: 0.55 + 0.45 * (1 - pinch),
      emphasis: i === 0 ? 1 : 0,
    });
  }
  return mark(strokes, dots);
}

function breath(u) {
  const raised = 0.5 + 0.5 * sin(TWO_PI * u);
  const radius = 0.36 + 0.28 * raised;
  return mark(
    [stroke(circle(radius, 32), true)],
    [{ center: { x: 0, y: 0 }, radius: 0.045, weight: 0.85, emphasis: 0 }],
  );
}

function lemniscate(theta) {
  const s = sin(theta);
  const c = cos(theta);
  return { x: 0.70 * s, y: 0.40 * s * c };
}

function figure(u) {
  const samples = 40;
  const curve = [];
  for (let i = 0; i < samples; i += 1) curve.push(lemniscate(TWO_PI * i / samples));
  return mark(
    [stroke(curve, true, 0.55)],
    [{ center: lemniscate(TWO_PI * u), radius: 0.07, weight: 1, emphasis: 1 }],
  );
}

function spiral(u) {
  const count = 42;
  const spin = TWO_PI * u;
  const points = [];
  for (let i = 0; i < count; i += 1) {
    const f = i / (count - 1);
    const angle = f * 2 * TWO_PI + spin;
    const radius = 0.08 + 0.62 * f;
    points.push(polar(angle, radius));
  }
  return mark(
    [stroke(points)],
    [{ center: points[points.length - 1], radius: 0.062, weight: 1, emphasis: 1 }],
  );
}

const SHAPE = {
  cradle, orbit, polygon, equalizer, pendulum, star, cube, chase,
  helix, radar, comet, bounce, hourglass, breath, figure, spiral,
};

export function geometry(style, t, reduceMotion = false) {
  const period = PERIOD[style];
  const clock = Number.isFinite(t) ? t : 0;
  const u = reduceMotion ? 0 : fract(clock / period);
  const posed = SHAPE[style](u);
  posed.opacity = reduceMotion ? pulse(clock) : 1;
  return posed;
}

export function cells(time, seed = TUNING.defaultSeed, reduceMotion = false, styles = []) {
  const palette = styles.length === 0 ? STYLES : styles;
  const clock = Number.isFinite(time) ? time : 0;
  const out = [];
  for (let row = 0; row < TUNING.rows; row += 1) {
    for (let column = 0; column < TUNING.columns; column += 1) {
      const index = row * TUNING.columns + column;
      const style = palette[index % palette.length];
      const offset = phaseOffset(index, seed);
      const period = PERIOD[style];
      const sample = reduceMotion ? offset * period : clock + offset * period;
      const posed = geometry(style, sample, false);
      if (reduceMotion) posed.opacity = pulse(clock);
      const glow = reduceMotion ? 0 : wave(column, row, clock);
      out.push({
        column,
        row,
        index,
        style,
        origin: {
          x: TUNING.gridOriginX + column * (TUNING.cell + TUNING.gap),
          y: TUNING.gridOriginY + row * (TUNING.cell + TUNING.gap),
        },
        side: TUNING.cell,
        wave: glow,
        mark: posed,
      });
    }
  }
  return out;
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

function rgbText(channels) {
  return `${fmt(channels[0])} ${fmt(channels[1])} ${fmt(channels[2])}`;
}

function body(posed) {
  const first = posed.strokes[0]?.points[0] ?? { x: 0, y: 0 };
  const midStroke = posed.strokes[0];
  const mid = midStroke && midStroke.points.length
    ? midStroke.points[Math.floor(midStroke.points.length / 2)]
    : { x: 0, y: 0 };
  const lastStroke = posed.strokes[posed.strokes.length - 1];
  const last = lastStroke?.points[lastStroke.points.length - 1] ?? { x: 0, y: 0 };
  const dotCenter = posed.dots[0]?.center ?? { x: 0, y: 0 };
  const weight = posed.strokes[0]?.weight ?? 0;
  return [
    posed.strokes.length,
    posed.dots.length,
    fmt(posed.opacity),
    fmt(first.x), fmt(first.y),
    fmt(mid.x), fmt(mid.y),
    fmt(last.x), fmt(last.y),
    fmt(dotCenter.x), fmt(dotCenter.y),
    fmt(weight),
    fmt(posed.dots[0]?.radius ?? 0),
    fmt(posed.dots[0]?.emphasis ?? 0),
  ].join(" ");
}

export function goldenTrace() {
  const lines = [
    "v1",
    `scene ${fmt(TUNING.sceneWidth)} ${fmt(TUNING.sceneHeight)}`,
    `grid ${TUNING.columns} ${TUNING.rows} ${fmt(TUNING.cell)} ${fmt(TUNING.gap)} ${fmt(TUNING.gridOriginX)} ${fmt(TUNING.gridOriginY)}`,
    `wave ${fmt(TUNING.wavePeriod)} ${fmt(TUNING.waveWidth)} pulse ${fmt(TUNING.pulsePeriod)} stroke ${fmt(TUNING.stroke)}`,
    `paper ${rgbText(TUNING.paper)} warm ${rgbText(TUNING.warm)}`,
    `coral ${rgbText(TUNING.coral)} peach ${rgbText(TUNING.peach)}`,
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))} ${fmt(cos(0))}`,
  ];
  for (const style of STYLES) {
    const period = PERIOD[style];
    lines.push(`style ${style} ${fmt(period)} ${SPOKEN[style].replaceAll(" ", "_")}`);
    for (const t of [0, period * 0.37, period]) {
      lines.push(`g ${style} ${fmt(t)} ${body(geometry(style, t))}`);
    }
    lines.push(`r ${style} ${body(geometry(style, 0.5, true))}`);
  }
  for (const column of [0, 1, 3, 5]) {
    for (const row of [0, 4, 8]) {
      for (const time of [0, 0.4, 2, 4]) {
        lines.push(`w ${column} ${row} ${fmt(time)} ${fmt(wave(column, row, time))}`);
      }
    }
  }
  lines.push(`ink ${rgbText(strokeColor(0))} ${rgbText(strokeColor(0.5))} ${rgbText(strokeColor(1))}`);
  lines.push(`bloom ${fmt(bloomOpacity(0))} ${fmt(bloomOpacity(1))} ${rgbText(bloomColor(0.25))}`);
  for (const index of [0, 1, 17, 53]) {
    lines.push(`phase ${index} ${fmt(phaseOffset(index, TUNING.defaultSeed))}`);
  }
  const grid = cells(0.8, TUNING.defaultSeed);
  for (const index of [0, 7, 23, 53]) {
    const cell = grid[index];
    lines.push(`cell ${cell.index} ${cell.style} ${cell.column} ${cell.row} ${fmt(cell.origin.x)} ${fmt(cell.origin.y)} ${fmt(cell.wave)} ${body(cell.mark)}`);
  }
  const still = cells(0.8, TUNING.defaultSeed, true);
  lines.push(`still ${fmt(still[0].wave)} ${fmt(still[0].mark.opacity)} ${fmt(still[10].mark.opacity)} ${body(still[4].mark)}`);
  return `${lines.join("\n")}\n`;
}
