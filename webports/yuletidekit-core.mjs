// Port of YuletideKitCore. Constants match YuletideTuning.swift.
// The golden trace matches Tests/YuletideKitCoreTests/Fixtures/golden-trace.txt.

const MASK = (1n << 64n) - 1n;
const PI = Math.PI;
const TWO_PI = 2 * Math.PI;
const HALF_PI = Math.PI / 2;
const INV_TWO_PI = 1 / (2 * Math.PI);

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  defaultSeed: 0x59595959n,
  maxFrame: 0.1,
  substep: 1 / 240,
  pineNight: [0x0b / 255, 0x14 / 255, 0x10 / 255],
  cranberry: [0xc8 / 255, 0x32 / 255, 0x3c / 255],
  evergreen: [0x1f / 255, 0x6b / 255, 0x45 / 255],
  candleGold: [0xf2 / 255, 0xc4 / 255, 0x6b / 255],
  frostWhite: [0xf4 / 255, 0xf7 / 255, 0xf6 / 255],
  iceBlue: [0xbf / 255, 0xe3 / 255, 0xf2 / 255],
  ember: [0.72, 0.38, 0.16],
  brass: [0.78, 0.62, 0.32],
  wood: [0.38, 0.22, 0.12],
  woodDeep: [0.22, 0.12, 0.07],
  snowMaxFlakes: 96,
  snowMinFlakes: 8,
  snowGravity: 28,
  snowWindScale: 36,
  snowSettleBand: 18,
  snowDrag: 1.8,
  snowDefaultDensity: 0.55,
  snowDefaultWind: 0.18,
  snowDefaultFlake: 1,
  globeRadius: 92,
  globeFlakes: 42,
  globeGravity: 118,
  globeDrag: 0.42,
  globeShakeGain: 180,
  globeSettleSpeed: 8,
  globeFloor: 62,
  bulbCount: 18,
  twinkleDefaultSpeed: 1,
  bloomDefault: 0.72,
  allOnDuration: 0.55,
  ornamentLength: 54,
  ornamentGravity: 980,
  ornamentDamping: 1.15,
  ornamentKick: 2.4,
  untieDuration: 0.72,
  lidStiffness: 140,
  lidDamping: 0.48,
  confettiDefault: 18,
  confettiLife: 1.2,
  confettiGravity: 640,
  adventDays: 24,
  adventColumns: 6,
  doorFlipDuration: 0.46,
  lockShakeDuration: 0.32,
  candyStripeWidth: 14,
  candyScroll: 22,
  starCount: 5,
  starTwinkleDuration: 0.55,
  pillarCount: 7,
  pillarWidth: 36,
  pillarGap: 10,
  pillarHeight: 220,
  liquidSpeed: 0.55,
  rippleSpeed: 280,
  rippleLife: 0.85,
  glassShineDefault: 0.78,
  plaque: "Merry Christmas",
};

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

export function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}

export function clamp01(x) {
  return clamp(x, 0, 1);
}

export function wrap(x, span) {
  if (!(span > 0) || !Number.isFinite(x)) return 0;
  let v = x % span;
  if (v < 0) v += span;
  return v;
}

function splitmix(state) {
  let s = (state + 0x9e3779b97f4a7c15n) & MASK;
  let z = s;
  z = ((z ^ (z >> 30n)) * 0xbf58476d1ce4e5b9n) & MASK;
  z = ((z ^ (z >> 27n)) * 0x94d049bb133111ebn) & MASK;
  const value = (z ^ (z >> 31n)) & MASK;
  return { state: s, value };
}

function makeRng(seed) {
  return { state: seed & MASK };
}

function uniform(rng, lo, hi) {
  const rolled = splitmix(rng.state);
  rng.state = rolled.state;
  const unit = Number(rolled.value >> 11n) / 2 ** 53;
  return lo + (hi - lo) * unit;
}

export function hash01(index, salt) {
  const mixed = (salt + (BigInt(index) * 0x9e3779b97f4a7c15n)) & MASK;
  const rng = makeRng(mixed);
  return uniform(rng, 0, 1);
}

export function flakeCount(density) {
  const span = TUNING.snowMaxFlakes - TUNING.snowMinFlakes;
  return TUNING.snowMinFlakes + Math.round(clamp01(density) * span);
}

export class SnowField {
  constructor(seed = TUNING.defaultSeed, width = TUNING.sceneWidth, height = TUNING.sceneHeight, density = 0.5, wind = 0.2, flakeSize = 1, reduceMotion = false) {
    this.seed = BigInt(seed);
    this.width = Math.max(width, 1);
    this.height = Math.max(height, 1);
    this.density = clamp01(density);
    this.wind = clamp(wind, -1, 1);
    this.flakeSize = clamp(flakeSize, 0.4, 2.2);
    this.reduceMotion = reduceMotion;
    this.elapsed = 0;
    this.burst = 0;
    this.flakes = [];
    this.spawn();
  }

  spawn() {
    const rng = makeRng(this.seed);
    const count = flakeCount(this.density);
    this.flakes = [];
    for (let i = 0; i < count; i += 1) {
      const layer = Math.floor(uniform(rng, 0, 2.999));
      const size = (1.1 + layer * 0.85 + uniform(rng, 0, 0.6)) * this.flakeSize;
      this.flakes.push({
        x: uniform(rng, 0, this.width),
        y: uniform(rng, 0, this.height),
        vx: uniform(rng, -6, 6),
        vy: 10 + layer * 8 + uniform(rng, 0, 10),
        size,
        layer,
        phase: uniform(rng, 0, TWO_PI),
        settled: false,
      });
    }
  }

  meanSpeed() {
    if (!this.flakes.length) return 0;
    return this.flakes.reduce((sum, flake) => sum + Math.hypot(flake.vx, flake.vy), 0) / this.flakes.length;
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return;
    let remaining = Math.min(dt, TUNING.maxFrame);
    while (remaining > 1e-12) {
      const h = Math.min(remaining, TUNING.substep);
      this.integrate(h);
      remaining -= h;
    }
  }

  integrate(dt) {
    this.elapsed += dt;
    if (this.burst > 0) this.burst = Math.max(0, this.burst - dt * 0.7);
    const motion = this.reduceMotion ? 0 : 1;
    const windForce = this.wind * TUNING.snowWindScale * motion;
    for (const flake of this.flakes) {
      flake.phase += dt * (0.8 + flake.layer * 0.35);
      if (this.reduceMotion) {
        flake.vx = 0;
        flake.vy = 0;
        continue;
      }
      const sway = sin(flake.phase) * (4 + flake.layer * 2);
      flake.vx += (windForce + sway - flake.vx) * Math.min(1, TUNING.snowDrag * dt);
      flake.vy += TUNING.snowGravity * (0.55 + flake.layer * 0.25) * dt;
      flake.vy *= Math.max(0, 1 - 0.35 * dt);
      flake.x += flake.vx * dt;
      flake.y += flake.vy * dt;
      flake.x = wrap(flake.x, this.width);
      const floor = this.height - TUNING.snowSettleBand * (0.4 + flake.layer * 0.2);
      if (flake.y >= floor && flake.vy < TUNING.globeSettleSpeed * 2) {
        flake.y = floor;
        flake.vy = 0;
        flake.vx *= 0.4;
        flake.settled = Math.abs(flake.vx) < 1.2;
      } else if (flake.y > this.height + 8) {
        flake.y = -flake.size;
        flake.settled = false;
      }
    }
  }
}

export class Globe {
  constructor(seed = TUNING.defaultSeed, radius = TUNING.globeRadius, reduceMotion = false) {
    this.seed = BigInt(seed);
    this.radius = Math.max(radius, 8);
    this.reduceMotion = reduceMotion;
    this.shakeEnergy = 0;
    this.elapsed = 0;
    this.flakes = [];
    this.spawn();
  }

  spawn() {
    const rng = makeRng(this.seed);
    this.flakes = [];
    for (let i = 0; i < TUNING.globeFlakes; i += 1) {
      const angle = uniform(rng, 0, TWO_PI);
      const dist = uniform(rng, 0, this.radius * 0.72);
      this.flakes.push({
        x: cos(angle) * dist,
        y: sin(angle) * dist * 0.55 + this.radius * 0.28,
        vx: 0,
        vy: 0,
        size: uniform(rng, 1.1, 2.6),
        layer: 1,
        phase: uniform(rng, 0, TWO_PI),
        settled: true,
      });
    }
  }

  meanSpeed() {
    if (!this.flakes.length) return 0;
    return this.flakes.reduce((sum, flake) => sum + Math.hypot(flake.vx, flake.vy), 0) / this.flakes.length;
  }

  shake(dx, dy) {
    if (this.reduceMotion) return;
    const mag = Math.hypot(dx, dy);
    if (!(mag > 0.2)) return;
    this.shakeEnergy = Math.min(1, this.shakeEnergy + mag / 80);
    const seed = (this.seed + BigInt(Math.trunc(this.elapsed * 1000)) + 17n) & MASK;
    const rng = makeRng(seed);
    for (const flake of this.flakes) {
      flake.settled = false;
      flake.vx += dx * 0.55 + uniform(rng, -1, 1) * TUNING.globeShakeGain * 0.12;
      flake.vy += dy * 0.7 - mag * 1.35 + uniform(rng, -1, 1) * 18;
    }
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return;
    let remaining = Math.min(dt, TUNING.maxFrame);
    while (remaining > 1e-12) {
      const h = Math.min(remaining, TUNING.substep);
      this.integrate(h);
      remaining -= h;
    }
  }

  integrate(dt) {
    this.elapsed += dt;
    this.shakeEnergy *= Math.max(0, 1 - 1.6 * dt);
    const floor = Math.min(TUNING.globeFloor, this.radius * 0.68);
    for (const flake of this.flakes) {
      flake.phase += dt;
      flake.vy += TUNING.globeGravity * dt;
      flake.vx *= Math.max(0, 1 - TUNING.globeDrag * dt);
      flake.vy *= Math.max(0, 1 - TUNING.globeDrag * 0.55 * dt);
      flake.x += flake.vx * dt;
      flake.y += flake.vy * dt;
      const dist = Math.hypot(flake.x, flake.y);
      const limit = this.radius - flake.size;
      if (dist > limit && dist > 0) {
        const nx = flake.x / dist;
        const ny = flake.y / dist;
        flake.x = nx * limit;
        flake.y = ny * limit;
        const vn = flake.vx * nx + flake.vy * ny;
        if (vn > 0) {
          flake.vx -= 1.4 * vn * nx;
          flake.vy -= 1.4 * vn * ny;
        }
      }
      if (flake.y > floor) {
        flake.y = floor;
        if (flake.vy > 0) flake.vy *= -0.18;
        flake.vx *= 0.72;
        if (Math.abs(flake.vy) < TUNING.globeSettleSpeed && Math.abs(flake.vx) < TUNING.globeSettleSpeed) {
          flake.vy = 0;
          flake.vx = 0;
          flake.settled = true;
        }
      }
    }
  }
}

export function twinkle(bulb, time, pattern, speed, allOn = 0, reduceMotion = false, count = TUNING.bulbCount) {
  const n = Math.max(count, 1);
  const i = ((bulb % n) + n) % n;
  const t = Number.isFinite(time) ? time : 0;
  const spd = Math.max(speed, 0.05);
  if (allOn > 0.5) return 1;
  if (reduceMotion) return 0.55 + 0.2 * sin(t * 0.7);
  if (pattern === "chase") {
    const phase = t * spd - i / n;
    return 0.22 + 0.78 * Math.max(0, sin(phase * TWO_PI)) ** 2;
  }
  if (pattern === "random") {
    const offset = hash01(i, 0xb01b51a7n);
    const phase = t * spd * (0.65 + offset * 0.7) + offset;
    return 0.18 + 0.82 * (0.5 + 0.5 * sin(phase * TWO_PI));
  }
  return 0.35 + 0.65 * (0.5 + 0.5 * sin(t * spd * TWO_PI));
}

export class Ornament {
  constructor() {
    this.isOn = false;
    this.theta = 0;
    this.omega = 0;
    this.glow = 0;
  }

  toggle() {
    this.isOn = !this.isOn;
    this.omega += this.isOn ? TUNING.ornamentKick : -TUNING.ornamentKick;
    this.glow = this.isOn ? 1 : 0;
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return;
    let remaining = Math.min(dt, TUNING.maxFrame);
    while (remaining > 1e-12) {
      const h = Math.min(remaining, TUNING.substep);
      const acc = -(TUNING.ornamentGravity / TUNING.ornamentLength) * sin(this.theta) - TUNING.ornamentDamping * this.omega;
      this.omega += acc * h;
      this.theta += this.omega * h;
      remaining -= h;
    }
    const target = this.isOn ? 1 : 0;
    this.glow += (target - this.glow) * Math.min(1, dt * 8);
  }
}

export class Gift {
  constructor(seed = 4, confettiAmount = 1, reduceMotion = false) {
    this.phase = "wrapped";
    this.untie = 0;
    this.lid = 0;
    this.lidVelocity = 0;
    this.confetti = [];
    this.sparkle = 0;
    this.reduceMotion = reduceMotion;
    this.confettiAmount = clamp(confettiAmount, 0, 2);
    this.seed = BigInt(seed);
    this.elapsed = 0;
  }

  beginUntie() {
    if (this.phase !== "wrapped") return false;
    if (this.reduceMotion) {
      this.phase = "open";
      this.untie = 1;
      this.lid = 1;
      this.sparkle = 0;
      return true;
    }
    this.phase = "untying";
    return true;
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return;
    this.elapsed += dt;
    if (this.reduceMotion) {
      if (this.phase === "open") this.lid = 1;
      return;
    }
    if (this.phase === "untying") {
      this.untie = Math.min(1, this.untie + dt / TUNING.untieDuration);
      if (this.untie >= 1) this.popLid();
    }
    if (this.phase === "open") {
      const target = 1;
      let remaining = Math.min(dt, TUNING.maxFrame);
      const damp = 2 * TUNING.lidDamping * Math.sqrt(TUNING.lidStiffness);
      while (remaining > 1e-12) {
        const h = Math.min(remaining, TUNING.substep);
        const acc = -TUNING.lidStiffness * (this.lid - target) - damp * this.lidVelocity;
        this.lidVelocity += acc * h;
        this.lid += this.lidVelocity * h;
        remaining -= h;
      }
      this.sparkle = Math.max(0, this.sparkle - dt * 1.4);
      this.stepConfetti(dt);
    }
  }

  popLid() {
    this.phase = "open";
    this.untie = 1;
    this.lidVelocity = 2.4;
    this.sparkle = 1;
    this.spawnConfetti();
  }

  spawnConfetti() {
    const rng = makeRng((this.seed + 0xc0ffeen) & MASK);
    const count = Math.max(0, Math.round(TUNING.confettiDefault * this.confettiAmount));
    this.confetti = [];
    for (let i = 0; i < count; i += 1) {
      const angle = uniform(rng, -2.4, -0.7);
      const speed = uniform(rng, 80, 220);
      this.confetti.push({
        x: 0,
        y: 0,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed,
        rotation: uniform(rng, 0, TWO_PI),
        spin: uniform(rng, -8, 8),
        life: TUNING.confettiLife * uniform(rng, 0.7, 1.1),
        hue: i % 4,
      });
    }
  }

  stepConfetti(dt) {
    for (const bit of this.confetti) {
      bit.life -= dt;
      bit.vy += TUNING.confettiGravity * dt;
      bit.x += bit.vx * dt;
      bit.y += bit.vy * dt;
      bit.rotation += bit.spin * dt;
    }
    this.confetti = this.confetti.filter((bit) => bit.life > 0);
  }
}

function utcDate(year, month, day, hour = 0, minute = 0, second = 0) {
  return Date.UTC(year, month - 1, day, hour, minute, second);
}

export function countdown(ms) {
  const date = new Date(ms);
  const year = date.getUTCFullYear();
  const month = date.getUTCMonth() + 1;
  const day = date.getUTCDate();
  if (month === 12 && day === 25) {
    return { days: 0, hours: 0, minutes: 0, seconds: 0, isChristmasDay: true, targetYear: year, remaining: 0 };
  }
  const targetYear = month === 12 && day > 25 ? year + 1 : year;
  const target = Date.UTC(targetYear, 11, 25, 0, 0, 0);
  const remaining = Math.max(0, (target - ms) / 1000);
  const whole = Math.floor(remaining);
  return {
    days: Math.floor(whole / 86400),
    hours: Math.floor((whole % 86400) / 3600),
    minutes: Math.floor((whole % 3600) / 60),
    seconds: whole % 60,
    isChristmasDay: false,
    targetYear,
    remaining,
  };
}

export function candyPhase(progress, time, reduceMotion = false) {
  const p = clamp01(Number.isFinite(progress) ? progress : 0);
  if (reduceMotion) return wrap(p, 1);
  const t = Number.isFinite(time) ? time : 0;
  return wrap(p * 2 + (t * TUNING.candyScroll) / 60, 1);
}

export class Pillars {
  constructor() {
    this.time = 0;
    this.ripples = [];
    this.palette = "cranberryGold";
  }

  sample(x, y) {
    const t = this.time * TUNING.liquidSpeed;
    const a = sin(x * 0.045 + t * 1.4);
    const b = sin(y * 0.038 - t * 1.1);
    const c = sin((x + y) * 0.03 + t * 0.7);
    let value = 0.5 + 0.22 * a + 0.18 * b + 0.12 * c;
    for (const ripple of this.ripples) {
      const age = Math.max(0, this.time - ripple.born);
      const radius = age * TUNING.rippleSpeed;
      const dist = Math.abs(x - ripple.x);
      const band = Math.exp(-(((dist - radius) / 18) ** 2));
      const fade = Math.max(0, 1 - age / TUNING.rippleLife);
      value += ripple.amplitude * band * fade;
    }
    return clamp01(value);
  }

  drag(x) {
    this.ripples.push({ x, born: this.time, amplitude: 0.35 });
    if (this.ripples.length > 6) this.ripples.shift();
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return;
    this.time += dt;
    this.ripples = this.ripples.filter((ripple) => this.time - ripple.born <= TUNING.rippleLife);
  }
}

export function goldenTrace() {
  const lines = [
    "v1",
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `snow ${TUNING.snowMaxFlakes} gravity ${fmt(TUNING.snowGravity)}`,
    `globe ${fmt(TUNING.globeRadius)} flakes ${TUNING.globeFlakes}`,
    `candy ${fmt(candyPhase(0.35, 1.2))}`,
    `twinkle ${fmt(twinkle(2, 0.4, "chase", 1))}`,
  ];
  const snow = new SnowField(TUNING.defaultSeed, TUNING.sceneWidth, TUNING.sceneHeight, 0.5, 0.2);
  lines.push(`s0 ${fmt(snow.flakes[0].x)} ${fmt(snow.flakes[0].y)} ${snow.flakes.length}`);
  for (let i = 0; i < 12; i += 1) snow.step(1 / 60);
  lines.push(`s1 ${fmt(snow.flakes[0].x)} ${fmt(snow.flakes[0].y)} ${fmt(snow.meanSpeed())}`);

  const globe = new Globe(TUNING.defaultSeed);
  globe.shake(36, -20);
  lines.push(`g0 ${fmt(globe.meanSpeed())} ${fmt(globe.flakes[0].x)} ${fmt(globe.flakes[0].y)}`);
  for (let i = 0; i < 20; i += 1) globe.step(1 / 60);
  lines.push(`g1 ${fmt(globe.meanSpeed())} ${fmt(globe.shakeEnergy)}`);

  const ornament = new Ornament();
  ornament.toggle();
  for (let i = 0; i < 15; i += 1) ornament.step(1 / 60);
  lines.push(`o ${fmt(ornament.theta)} ${fmt(ornament.omega)} ${ornament.isOn ? 1 : 0}`);

  const gift = new Gift(4);
  gift.beginUntie();
  for (let i = 0; i < 50; i += 1) gift.step(1 / 60);
  lines.push(`u ${gift.phase} ${fmt(gift.untie)} ${fmt(gift.lid)} ${gift.confetti.length}`);

  const eve = countdown(utcDate(2026, 12, 24, 18, 30, 15));
  lines.push(`c24 ${eve.days} ${eve.hours} ${eve.minutes} ${eve.seconds}`);
  const day = countdown(utcDate(2026, 12, 25, 8));
  lines.push(`c25 ${day.isChristmasDay ? 1 : 0}`);
  const next = countdown(utcDate(2026, 12, 26));
  lines.push(`c26 ${next.days} ${next.targetYear}`);

  lines.push("a 12 1");
  lines.push("a2 opened");
  lines.push("r 4 4 of 5 stars");

  const pillars = new Pillars();
  pillars.step(0.5);
  pillars.drag(48);
  lines.push(`p ${fmt(pillars.sample(48, 90))}`);
  return `${lines.join("\n")}\n`;
}

export const DEMO_DURATION = 12;
export const DEMO_STILLS = [
  { name: "Showcase with snow", time: 0.6 },
  { name: "Snow globe mid-shake", time: 2.35 },
  { name: "String lights border", time: 3.4 },
  { name: "Gift mid-unwrap", time: 5.0 },
  { name: "Advent door open", time: 6.6 },
  { name: "Countdown", time: 8.0 },
  { name: "Yule pillars", time: 9.5 },
  { name: "Settings panel", time: 11.2 },
];
