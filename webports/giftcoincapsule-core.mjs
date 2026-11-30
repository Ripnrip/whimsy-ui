// Port of GiftCoinCapsuleCore. Constants match GiftCoinTuning.swift.
// The golden trace matches Tests/GiftCoinCoreTests/Fixtures/golden-trace.txt.

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  defaultSeed: 0xc0ffeen,
  maxCoins: 6,
  minimumValue: 1,
  maximumValue: 999,
  coinRadius: 16,
  stackPitch: 29,
  gravity: 2400,
  floorRestitution: 0.38,
  wallRestitution: 0.32,
  coinRestitution: 0.34,
  friction: 0.42,
  settleSpeed: 96,
  maxFlight: 2.4,
  initialDrop: 20,
  speedCap: 4000,
  maxFrame: 0.1,
  substep: 1 / 240,
  springMaxFrame: 0.1,
  springSubstep: 1 / 240,
  capsuleWidth: 132,
  capsuleHeight: 240,
  capsuleCenter: { x: 195, y: 392 },
  wallLimit: 36,
  floorY: 470,
  spawnY: 210,
  sealStiffness: 80,
  sealDamping: 0.42,
  flipDuration: 0.84,
  crossfadeDuration: 0.28,
  totalStiffness: 110,
  totalDamping: 0.82,
  totalKick: 6,
  ribbonOmega: 5.2,
  flipAngle: 1.05,
  revealSpawn: 0.5,
  cardWidth: 300,
  cardHeight: 176,
  cardCenter: { x: 195, y: 404 },
  cardRadius: 22,
  confettiCount: 14,
  confettiLife: 1.15,
  confettiGravity: 720,
  confettiSalt: 0xa5a5c0ffn,
  demoUnlockUnix: 1811808000,
  addButton: { x: 46, y: 690, width: 140, height: 52 },
  giftButton: { x: 204, y: 690, width: 140, height: 52 },
  wordmark: "CAPSULE",
  caption: "A GIFT IN GLASS",
  recipient: "For you",
  addLabel: "Add",
  giftLabel: "Gift",
  unlockPrefix: "Unlocks",
  wordmarkY: 108,
  captionY: 138,
  totalY: 196,
  sampleValues: [5, 10, 25, 50, 10, 5],
  months: ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
  backgroundTop: [0.973, 0.953, 0.918],
  backgroundBottom: [0.902, 0.871, 0.816],
  glassInner: [0.97, 0.985, 1],
  glassOuter: [0.74, 0.84, 0.9],
  glassEdge: [1, 1, 1],
  glassShade: [0.55, 0.66, 0.75],
  gold: [0.93, 0.74, 0.3],
  goldDeep: [0.62, 0.4, 0.1],
  goldBright: [1, 0.92, 0.62],
  ink: [0.18, 0.14, 0.1],
  ribbonRed: [0.7, 0.16, 0.22],
  ribbonDeep: [0.45, 0.08, 0.12],
  card: [0.992, 0.976, 0.952],
  cardInk: [0.16, 0.13, 0.1],
  muted: [0.45, 0.4, 0.34],
  buttonInk: [0.18, 0.15, 0.12],
  buttonGift: [0.86, 0.66, 0.22],
  cream: [0.96, 0.94, 0.88],
  navy: [0.18, 0.28, 0.42],
  accessibilityLabel: "Gift coin capsule",
  accessibilityHint: "Adds a coin, or seals the capsule into a gift card.",
  sealedHint: "The gift card is sealed.",
  addCoinAction: "Add coin",
  giftAction: "Gift",
};

TUNING.capsuleX = TUNING.capsuleCenter.x - TUNING.capsuleWidth / 2;
TUNING.capsuleY = TUNING.capsuleCenter.y - TUNING.capsuleHeight / 2;
TUNING.innerLeft = TUNING.capsuleCenter.x - TUNING.wallLimit;
TUNING.innerRight = TUNING.capsuleCenter.x + TUNING.wallLimit;

export const REEL = {
  dt: 1 / 60,
  seed: TUNING.defaultSeed,
  motionFrames: 520,
  reduceCueAdd: 8,
  reduceCueGift: 28,
  reduceSpan: 100,
};

REEL.reduceStart = REEL.motionFrames;
REEL.totalFrames = REEL.motionFrames + REEL.reduceSpan;
REEL.duration = REEL.totalFrames * REEL.dt;

const CUES = [
  { frame: 24, kind: "add", index: 0 },
  { frame: 100, kind: "add", index: 1 },
  { frame: 176, kind: "add", index: 2 },
  { frame: 252, kind: "add", index: 3 },
  { frame: 340, kind: "gift" },
];

export const STILLS = [
  { name: "Empty capsule", frame: 8 },
  { name: "First coin falling", frame: 40 },
  { name: "Stacked coins", frame: 334 },
  { name: "Sealing", frame: 348 },
  { name: "Gift card reveal", frame: 450 },
  { name: "Reduce Motion", frame: 590 },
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

function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}

function clamp01(x) {
  return clamp(x, 0, 1);
}

function lerp(a, b, t) {
  return a + (b - a) * t;
}

function smoothstep(edge0, edge1, x) {
  const span = edge1 - edge0;
  const t = span === 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span);
  return t * t * (3 - 2 * t);
}

function hypot(x, y) {
  return Math.sqrt(x * x + y * y);
}

export function lidWidth(seal) {
  const twist = Math.max(seal, 0) * HALF_PI;
  return Math.abs(sin(twist)) * TUNING.capsuleWidth;
}

export function poseFor(seal, flip, reduceMotion) {
  const t = reduceMotion ? clamp01(flip) : smoothstep(0.12, 0.88, flip);
  const angle = reduceMotion ? 0 : sin(clamp01(flip) * PI) * TUNING.flipAngle;
  const scaleX = reduceMotion ? 1 : Math.max(0.12, cos(angle));
  const cardOpacity = reduceMotion ? clamp01(flip) : smoothstep(0.46, 0.66, flip);
  const capsuleOpacity = reduceMotion ? 1 - clamp01(flip) : 1 - smoothstep(0.4, 0.72, flip);
  const width = lerp(TUNING.capsuleWidth, TUNING.cardWidth, t);
  const height = lerp(TUNING.capsuleHeight, TUNING.cardHeight, t);
  return {
    center: {
      x: lerp(TUNING.capsuleCenter.x, TUNING.cardCenter.x, t),
      y: lerp(TUNING.capsuleCenter.y, TUNING.cardCenter.y, t),
    },
    width,
    height,
    radius: lerp(TUNING.capsuleWidth / 2, TUNING.cardRadius, t),
    scaleX,
    capsuleOpacity,
    cardOpacity,
    seal,
    capTwist: Math.max(seal, 0) * HALF_PI,
    lidWidth: lidWidth(seal),
  };
}

function foreshorten(tumble) {
  return Math.max(0.2, Math.abs(cos(tumble)));
}

export function unlockText(unixSeconds) {
  const date = new Date(unixSeconds * 1000);
  const month = TUNING.months[date.getUTCMonth()];
  return `${date.getUTCDate()} ${month} ${date.getUTCFullYear()}`;
}

export function money(amount) {
  return `$${amount}`;
}

export function sampleCoin(index) {
  const i = Math.max(index, 0);
  return {
    id: i + 1,
    face: i % 4,
    value: TUNING.sampleValues[i % TUNING.sampleValues.length],
  };
}

function contains(rect, point) {
  return point.x >= rect.x && point.x <= rect.x + rect.width && point.y >= rect.y && point.y <= rect.y + rect.height;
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

function makeSpring(value, stiffness, dampingRatio) {
  return { value, velocity: 0, stiffness, dampingRatio };
}

function springDamping(spring) {
  return 2 * spring.dampingRatio * Math.sqrt(spring.stiffness);
}

function springSubstep(spring, target, h) {
  const acceleration = spring.stiffness * (target - spring.value) - springDamping(spring) * spring.velocity;
  spring.velocity += acceleration * h;
  spring.value += spring.velocity * h;
}

function springStep(spring, target, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return;
  let remaining = Math.min(dt, TUNING.springMaxFrame);
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.springSubstep);
    springSubstep(spring, target, h);
    remaining -= h;
  }
}

function springSnap(spring, target) {
  spring.value = target;
  spring.velocity = 0;
}

function springSettled(spring, target, tolerance) {
  return Math.abs(spring.value - target) < tolerance && Math.abs(spring.velocity) < tolerance * 10;
}

export class GiftCoinModel {
  constructor(coins = [], unlockUnix = TUNING.demoUnlockUnix, recipient = TUNING.recipient, seed = TUNING.defaultSeed, reduceMotion = false) {
    this.phase = "filling";
    this.reduceMotion = reduceMotion;
    this.elapsed = 0;
    this.seal = 0;
    this.flip = 0;
    this.landedTotal = 0;
    this.shownTotal = 0;
    this.recipient = recipient === "" ? TUNING.recipient : recipient;
    this.unlockUnix = unlockUnix;
    this.bodies = [];
    this.bits = [];
    this.seed = seed;
    this.rng = { state: seed };
    this.sealSpring = makeSpring(0, TUNING.sealStiffness, TUNING.sealDamping);
    this.totalSpring = makeSpring(0, TUNING.totalStiffness, TUNING.totalDamping);
    this.sealElapsed = 0;
    this.flipElapsed = 0;
    this.didSeal = false;
    this.didGift = false;
    this.confettiSpawned = false;
    for (const coin of coins) this.addCoin(coin);
  }

  get pose() {
    return poseFor(this.seal, this.flip, this.reduceMotion);
  }

  get ribbon() {
    if (this.reduceMotion || this.pose.cardOpacity < 0.5) return 0;
    return sin(this.elapsed * TUNING.ribbonOmega);
  }

  get canAdd() {
    return this.phase === "filling" && this.bodies.length < TUNING.maxCoins;
  }

  get canGift() {
    return this.phase === "filling" && this.bodies.length > 0;
  }

  settledCount() {
    return this.bodies.filter((body) => body.settled).length;
  }

  allTotal() {
    return this.bodies.reduce((sum, body) => sum + body.value, 0);
  }

  coins() {
    return this.bodies.map((body) => ({ id: body.id, face: body.face, value: body.value }));
  }

  draws() {
    return this.bodies
      .map((body) => ({
        id: body.id,
        x: body.x,
        y: body.y,
        vx: body.vx,
        vy: body.vy,
        rotation: body.rotation,
        foreshorten: foreshorten(body.tumble),
        face: body.face,
        value: body.value,
        settled: body.settled,
        slot: body.slot,
      }))
      .sort((a, b) => (a.y === b.y ? a.id - b.id : b.y - a.y));
  }

  confetti() {
    return this.bits
      .filter((bit) => bit.life > 0)
      .map((bit) => ({
        x: bit.x,
        y: bit.y,
        rotation: bit.rotation,
        life: bit.life,
        width: bit.width,
        height: bit.height,
        hue: bit.hue,
      }));
  }

  unlockLine() {
    return unlockText(this.unlockUnix);
  }

  readoutAmount() {
    if (this.phase === "revealing" || this.phase === "gifted") return this.allTotal();
    if (this.reduceMotion) return this.landedTotal;
    return Math.max(0, Math.round(this.shownTotal));
  }

  readout() {
    return money(this.readoutAmount());
  }

  addCoin(coin) {
    if (!this.canAdd) return [];
    if (this.bodies.some((body) => body.id === coin.id)) return [];
    const body = this.roll(coin);
    if (this.reduceMotion) {
      this.seat(body, this.bodies.filter((item) => item.settled).length);
      this.bodies.push(body);
      return this.noteLanded(body);
    }
    this.bodies.push(body);
    return [];
  }

  gift() {
    if (!this.canGift) return [];
    this.phase = "sealing";
    this.sealElapsed = 0;
    if (this.reduceMotion) {
      const landed = this.snapFlying();
      this.seal = 0;
      springSnap(this.sealSpring, 0);
      return landed;
    }
    return [];
  }

  setReduceMotion(on) {
    if (on === this.reduceMotion) return [];
    this.reduceMotion = on;
    if (!on) return [];
    const landed = this.snapFlying();
    this.bits = [];
    this.confettiSpawned = true;
    springSnap(this.totalSpring, this.landedTotal);
    this.shownTotal = this.landedTotal;
    springSnap(this.sealSpring, Math.min(Math.max(this.seal, 0), 1));
    this.seal = this.sealSpring.value;
    if (this.phase === "gifted") {
      this.flip = 1;
      this.seal = 1;
    }
    return landed;
  }

  step(dt) {
    if (!Number.isFinite(dt) || !(dt > 0)) return [];
    const frame = Math.min(dt, TUNING.maxFrame);
    this.elapsed += frame;
    if (this.reduceMotion) return this.reduceStep(frame);
    let events = [];
    let remaining = frame;
    while (remaining > 1e-12) {
      const h = Math.min(remaining, TUNING.substep);
      events = events.concat(this.substep(h));
      remaining -= h;
    }
    springStep(this.totalSpring, this.landedTotal, frame);
    this.shownTotal = this.totalSpring.value;
    if (this.phase === "sealing") {
      springStep(this.sealSpring, 1, frame);
      this.seal = this.sealSpring.value;
      if (!this.didSeal && springSettled(this.sealSpring, 1, 0.02) && this.seal > 0.98) {
        this.didSeal = true;
        events = events.concat(this.snapFlying());
        this.phase = "revealing";
        this.flipElapsed = 0;
        this.flip = 0;
        events.push({ kind: "sealed" });
      }
    }
    if (this.phase === "revealing") {
      this.flipElapsed += frame;
      this.flip = clamp01(this.flipElapsed / TUNING.flipDuration);
      if (!this.confettiSpawned && this.flip >= TUNING.revealSpawn) this.spawnConfetti();
      if (!this.didGift && this.flip >= 1) {
        this.didGift = true;
        this.phase = "gifted";
        events.push({ kind: "gifted" });
      }
    }
    return events;
  }

  hit(point) {
    if (contains(TUNING.addButton, point)) return "add";
    if (contains(TUNING.giftButton, point)) return "gift";
    return "none";
  }

  reduceStep(frame) {
    const events = [];
    this.shownTotal = this.landedTotal;
    springSnap(this.totalSpring, this.shownTotal);
    if (this.phase === "sealing") {
      this.sealElapsed += frame;
      const t = clamp01(this.sealElapsed / TUNING.crossfadeDuration);
      this.seal = t;
      springSnap(this.sealSpring, t);
      if (!this.didSeal && this.sealElapsed >= TUNING.crossfadeDuration) {
        this.didSeal = true;
        this.seal = 1;
        this.phase = "revealing";
        this.flipElapsed = 0;
        this.flip = 0;
        events.push({ kind: "sealed" });
      }
    } else if (this.phase === "revealing") {
      this.flipElapsed += frame;
      this.flip = clamp01(this.flipElapsed / TUNING.crossfadeDuration);
      if (!this.didGift && this.flipElapsed >= TUNING.crossfadeDuration) {
        this.didGift = true;
        this.flip = 1;
        this.phase = "gifted";
        events.push({ kind: "gifted" });
      }
    }
    return events;
  }

  substep(h) {
    for (let index = 0; index < this.bodies.length; index += 1) {
      if (this.bodies[index].settled) continue;
      const coin = this.bodies[index];
      coin.vy += TUNING.gravity * h;
      coin.vy = clamp(coin.vy, -TUNING.speedCap, TUNING.speedCap);
      coin.vx = clamp(coin.vx, -TUNING.speedCap, TUNING.speedCap);
      coin.x += coin.vx * h;
      coin.y += coin.vy * h;
      coin.rotation += coin.omega * h;
      coin.tumble += coin.tumbleV * h;
      coin.age += h;
      this.contain(coin);
    }
    this.collideFlying();
    const events = [];
    for (let index = 0; index < this.bodies.length; index += 1) {
      if (this.bodies[index].settled) continue;
      if (this.shouldSettle(this.bodies[index])) events.push(...this.seatAt(index));
    }
    for (const coin of this.bodies) {
      if (!coin.settled || coin.tumble === 0) continue;
      coin.tumble *= Math.max(0, 1 - 10 * h);
      if (Math.abs(coin.tumble) < 0.002) coin.tumble = 0;
    }
    if (this.confettiSpawned) {
      for (const bit of this.bits) {
        if (!(bit.life > 0)) continue;
        bit.vy += TUNING.confettiGravity * h;
        bit.x += bit.vx * h;
        bit.y += bit.vy * h;
        bit.rotation += bit.omega * h;
        bit.life -= h;
        if (bit.life < 0) bit.life = 0;
      }
    }
    return events;
  }

  contain(coin) {
    if (coin.x < TUNING.innerLeft) {
      coin.x = TUNING.innerLeft;
      if (coin.vx < 0) coin.vx = -coin.vx * TUNING.wallRestitution;
    } else if (coin.x > TUNING.innerRight) {
      coin.x = TUNING.innerRight;
      if (coin.vx > 0) coin.vx = -coin.vx * TUNING.wallRestitution;
    }
    const top = this.topSettled();
    if (top) this.resolve(coin, top);
    if (coin.y > TUNING.floorY) {
      coin.y = TUNING.floorY;
      if (coin.vy > 0) {
        coin.vy = -coin.vy * TUNING.floorRestitution;
        coin.vx *= 1 - TUNING.friction;
        coin.omega *= 1 - TUNING.friction;
      }
    }
  }

  collideFlying() {
    const count = this.bodies.length;
    if (count < 2) return;
    for (let i = 0; i < count; i += 1) {
      for (let j = i + 1; j < count; j += 1) {
        if (!this.bodies[i].settled && !this.bodies[j].settled) this.separate(this.bodies[i], this.bodies[j]);
      }
    }
  }

  separate(a, b) {
    const dx = b.x - a.x;
    const dy = b.y - a.y;
    const dist2 = dx * dx + dy * dy;
    const minDist = TUNING.coinRadius * 2;
    if (!(dist2 < minDist * minDist) || !(dist2 > 1e-8)) return;
    const dist = Math.sqrt(dist2);
    const nx = dx / dist;
    const ny = dy / dist;
    const overlap = (minDist - dist) * 0.5;
    a.x -= nx * overlap;
    a.y -= ny * overlap;
    b.x += nx * overlap;
    b.y += ny * overlap;
    const vn = (b.vx - a.vx) * nx + (b.vy - a.vy) * ny;
    if (!(vn < 0)) return;
    const impulse = -(1 + TUNING.coinRestitution) * vn * 0.5;
    a.vx -= impulse * nx;
    a.vy -= impulse * ny;
    b.vx += impulse * nx;
    b.vy += impulse * ny;
  }

  resolve(coin, top) {
    const dx = coin.x - top.x;
    const dy = coin.y - top.y;
    const dist2 = dx * dx + dy * dy;
    const minDist = TUNING.coinRadius * 2;
    if (!(dist2 < minDist * minDist) || !(dist2 > 1e-8)) return;
    const dist = Math.sqrt(dist2);
    const nx = dx / dist;
    const ny = dy / dist;
    const overlap = minDist - dist;
    coin.x += nx * overlap;
    coin.y += ny * overlap;
    const vn = coin.vx * nx + coin.vy * ny;
    if (!(vn < 0)) return;
    const delta = -(1 + TUNING.coinRestitution) * vn;
    coin.vx += delta * nx;
    coin.vy += delta * ny;
    const tx = -ny;
    const ty = nx;
    const vt = coin.vx * tx + coin.vy * ty;
    coin.vx -= vt * TUNING.friction * tx;
    coin.vy -= vt * TUNING.friction * ty;
  }

  shouldSettle(coin) {
    if (coin.age >= TUNING.maxFlight) return true;
    const speed = hypot(coin.vx, coin.vy);
    if (!(speed < TUNING.settleSpeed)) return false;
    if (coin.y >= TUNING.floorY - 0.8) return true;
    const top = this.topSettled();
    if (top) {
      const dx = coin.x - top.x;
      const dy = coin.y - top.y;
      const dist = hypot(dx, dy);
      if (dist < TUNING.coinRadius * 2 + 1.5 && coin.y < top.y - 8) return true;
    }
    return false;
  }

  topSettled() {
    let best = null;
    for (const body of this.bodies) {
      if (!body.settled) continue;
      if (!best || body.slot >= best.slot) best = body;
    }
    return best;
  }

  seatAt(index) {
    const slot = this.bodies.filter((body) => body.settled).length;
    this.seat(this.bodies[index], slot);
    return this.noteLanded(this.bodies[index]);
  }

  snapFlying() {
    const events = [];
    for (let index = 0; index < this.bodies.length; index += 1) {
      if (!this.bodies[index].settled) events.push(...this.seatAt(index));
    }
    return events;
  }

  seat(coin, slot) {
    coin.settled = true;
    coin.slot = slot;
    coin.x = TUNING.capsuleCenter.x;
    coin.y = TUNING.floorY - slot * TUNING.stackPitch;
    coin.vx = 0;
    coin.vy = 0;
    coin.omega = 0;
    coin.tumbleV = 0;
    if (this.reduceMotion) {
      coin.rotation = 0;
      coin.tumble = 0;
    }
  }

  noteLanded(coin) {
    this.landedTotal += coin.value;
    if (this.reduceMotion) {
      springSnap(this.totalSpring, this.landedTotal);
      this.shownTotal = this.landedTotal;
    } else {
      this.totalSpring.velocity += TUNING.totalKick;
    }
    return [{ kind: "landed", id: coin.id }];
  }

  roll(coin) {
    const face = clamp(coin.face, 0, 3);
    const jitter = uniform(this.rng, -10, 10);
    const vx = uniform(this.rng, -36, 36);
    const omega = uniform(this.rng, -7, 7);
    const tumbleV = uniform(this.rng, -5.5, 5.5);
    const rotation = uniform(this.rng, -0.4, 0.4);
    const tumble = uniform(this.rng, -0.6, 0.6);
    return {
      id: coin.id,
      face,
      value: clamp(coin.value, TUNING.minimumValue, TUNING.maximumValue),
      x: TUNING.capsuleCenter.x + jitter,
      y: TUNING.spawnY,
      vx,
      vy: TUNING.initialDrop,
      rotation,
      omega,
      tumble,
      tumbleV,
      settled: false,
      slot: -1,
      age: 0,
    };
  }

  spawnConfetti() {
    if (this.confettiSpawned) return;
    this.confettiSpawned = true;
    if (this.reduceMotion) return;
    const burst = { state: (this.seed + TUNING.confettiSalt) & MASK };
    this.bits = [];
    for (let i = 0; i < TUNING.confettiCount; i += 1) {
      this.bits.push({
        x: TUNING.cardCenter.x + uniform(burst, -36, 36),
        y: TUNING.cardCenter.y + uniform(burst, -16, 16),
        vx: uniform(burst, -240, 240),
        vy: uniform(burst, -520, -60),
        rotation: uniform(burst, 0, TWO_PI),
        omega: uniform(burst, -9, 9),
        life: TUNING.confettiLife,
        width: uniform(burst, 4, 10),
        height: uniform(burst, 6, 14),
        hue: uniform(burst, 0, 3.999),
      });
    }
  }
}

function applyCue(model, cue) {
  if (cue.kind === "add") model.addCoin(sampleCoin(cue.index));
  else if (cue.kind === "gift") model.gift();
}

function motionModel(steps) {
  const model = new GiftCoinModel([], TUNING.demoUnlockUnix, TUNING.recipient, REEL.seed, false);
  const limit = Math.max(0, steps);
  for (let frame = 0; frame < limit; frame += 1) {
    for (const cue of CUES) {
      if (cue.frame === frame) applyCue(model, cue);
    }
    model.step(REEL.dt);
  }
  return model;
}

function reduceModel(local) {
  const model = new GiftCoinModel([], TUNING.demoUnlockUnix, TUNING.recipient, REEL.seed, true);
  const limit = Math.max(0, local);
  for (let frame = 0; frame < limit; frame += 1) {
    if (frame === REEL.reduceCueAdd) {
      model.addCoin(sampleCoin(0));
      model.addCoin(sampleCoin(1));
    }
    if (frame === REEL.reduceCueGift) model.gift();
    model.step(REEL.dt);
  }
  return model;
}

export function frameCount(time) {
  if (!Number.isFinite(time) || !(time > 0)) return 0;
  return Math.floor(time / REEL.dt + 0.5);
}

export function modelAtFrame(frame) {
  if (frame >= REEL.reduceStart) return reduceModel(frame - REEL.reduceStart);
  return motionModel(Math.max(0, frame));
}

export function demoAt(time) {
  return modelAtFrame(frameCount(time));
}

export const DEMO_DURATION = REEL.duration;
export const DEMO_STILLS = STILLS;

function describe(event) {
  if (event.kind === "landed") return `landed:${event.id}`;
  return event.kind;
}

function body(model) {
  const pose = model.pose;
  const coins = model.coins();
  const draws = model.draws();
  const first = coins.length ? draws.find((draw) => draw.id === coins[0].id) : null;
  const second = coins.length > 1 ? draws.find((draw) => draw.id === coins[1].id) : null;
  const burst = model.confetti()[0];
  return [
    model.phase,
    String(coins.length),
    String(model.settledCount()),
    String(model.landedTotal),
    fmt(model.shownTotal),
    fmt(model.seal),
    fmt(model.flip),
    fmt(pose.scaleX),
    fmt(pose.cardOpacity),
    fmt(pose.capsuleOpacity),
    fmt(pose.lidWidth),
    fmt(pose.width),
    fmt(pose.height),
    fmt(first ? first.x : 0),
    fmt(first ? first.y : 0),
    fmt(first ? first.rotation : 0),
    fmt(first ? first.foreshorten : 0),
    first && first.settled ? "1" : "0",
    fmt(second ? second.x : 0),
    fmt(second ? second.y : 0),
    second && second.settled ? "1" : "0",
    String(model.confetti().length),
    fmt(burst ? burst.x : 0),
    fmt(burst ? burst.y : 0),
    fmt(model.ribbon),
    model.reduceMotion ? "1" : "0",
  ].join(" ");
}

function note(tag, events) {
  if (events.length === 0) return `${tag} e`;
  return `${tag} e ${events.map(describe).join(" ")}`;
}

export function goldenTrace() {
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `gravity ${fmt(TUNING.gravity)} bounce ${fmt(TUNING.floorRestitution)} ${fmt(TUNING.coinRestitution)}`,
    `capsule ${fmt(TUNING.capsuleCenter.x)} ${fmt(TUNING.capsuleCenter.y)} ${fmt(TUNING.capsuleWidth)} ${fmt(TUNING.capsuleHeight)}`,
    `floor ${fmt(TUNING.floorY)} spawn ${fmt(TUNING.spawnY)} pitch ${fmt(TUNING.stackPitch)}`,
    `seal ${fmt(TUNING.sealStiffness)} ${fmt(TUNING.sealDamping)} flip ${fmt(TUNING.flipDuration)}`,
    `sin ${fmt(sin(0))} ${fmt(sin(HALF_PI))} ${fmt(sin(PI))}`,
    `lid ${fmt(lidWidth(0))} ${fmt(lidWidth(1))} ${fmt(lidWidth(1.2))}`,
    `unlock ${unlockText(TUNING.demoUnlockUnix)}`,
    `reel ${REEL.totalFrames} ${fmt(REEL.duration)}`,
  ];
  const model = new GiftCoinModel([], TUNING.demoUnlockUnix, TUNING.recipient, TUNING.defaultSeed, false);
  lines.push(`s ${body(model)}`);
  lines.push(note("s", model.addCoin(sampleCoin(0))));
  lines.push(`s ${body(model)}`);
  for (let i = 0; i < 18; i += 1) {
    lines.push(note("s", model.step(REEL.dt)));
    lines.push(`s ${body(model)}`);
  }
  lines.push(note("s", model.addCoin(sampleCoin(1))));
  for (let i = 0; i < 10; i += 1) {
    lines.push(note("s", model.step(REEL.dt)));
    lines.push(`s ${body(model)}`);
  }
  const reduced = new GiftCoinModel([], TUNING.demoUnlockUnix, TUNING.recipient, 7n, true);
  lines.push(note("r", reduced.addCoin(sampleCoin(0))));
  lines.push(`r ${body(reduced)}`);
  lines.push(note("r", reduced.gift()));
  for (let i = 0; i < 8; i += 1) {
    lines.push(note("r", reduced.step(REEL.dt)));
    lines.push(`r ${body(reduced)}`);
  }
  const frames = STILLS.map((still) => still.frame).concat([0, 24, 25, 340, 341, REEL.totalFrames - 1]);
  const seen = [];
  for (const frame of frames) {
    if (seen.includes(frame)) continue;
    seen.push(frame);
    lines.push(`f ${frame} ${body(modelAtFrame(frame))}`);
  }
  return `${lines.join("\n")}\n`;
}
