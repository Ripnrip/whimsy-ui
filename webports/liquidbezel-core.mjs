// Port of LiquidBezelActionCore. Constants match LiquidBezelTuning.swift.
// The golden trace matches Tests/LiquidBezelActionCoreTests/Fixtures/golden-trace.txt.

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  defaultLiquid: 0.55,
  defaultNeckThickness: 16,
  minNeckThickness: 6,
  maxNeckThickness: 28,
  defaultPillCorner: 22,
  minPillCorner: 10,
  maxPillCorner: 28,
  popResponse: 0.4,
  popDamping: 1,
  retractResponse: 0.32,
  retractDamping: 0.8,
  minResponse: 0.18,
  maxResponse: 0.8,
  minDamping: 0.7,
  maxDamping: 1.2,
  idleTimeout: 1.8,
  minIdleTimeout: 0.8,
  maxIdleTimeout: 8,
  pressScale: 0.97,
  pressDuration: 0.12,
  pressHysteresis: 10,
  holdArm: 0.38,
  holdFillDuration: 1.2,
  holdReleaseDuration: 0.16,
  morphDuration: 0.22,
  morphBlur: 2,
  labelStagger: 0.045,
  reduceFadeDuration: 0.18,
  reduceScale: 0.97,
  settleTolerance: 0.0015,
  maxFrame: 0.1,
  maxSubstep: 1 / 240,
  phoneX: 52,
  phoneY: 86,
  phoneWidth: 286,
  phoneHeight: 620,
  phoneCorner: 52,
  bezel: 12,
  islandWidth: 108,
  islandHeight: 32,
  islandTop: 18,
  buttonWidth: 7,
  buttonHeight: 54,
  buttonOffsetY: 168,
  pillWidth: 176,
  pillHeight: 54,
  pillGap: 28,
  pillEnterScale: 0.94,
  buttonRadius: 16,
  pillBlobRadius: 22,
  islandGlyphSize: 18,
  islandGlow: 10,
  islandEnterResponse: 0.36,
  islandEnterDamping: 1,
  cropScale: 1.58,
  cropX: 22,
  cropY: 52,
  sdfBlend: 16,
};

TUNING.phoneCenterX = TUNING.phoneX + TUNING.phoneWidth / 2;
TUNING.screenX = TUNING.phoneX + TUNING.bezel;
TUNING.screenY = TUNING.phoneY + TUNING.bezel;
TUNING.screenWidth = TUNING.phoneWidth - TUNING.bezel * 2;
TUNING.screenHeight = TUNING.phoneHeight - TUNING.bezel * 2;
TUNING.screenCorner = TUNING.phoneCorner - 6;
TUNING.buttonCenter = { x: TUNING.phoneX + 1.5, y: TUNING.phoneY + TUNING.buttonOffsetY };
TUNING.islandCenter = {
  x: TUNING.phoneCenterX,
  y: TUNING.phoneY + TUNING.bezel + TUNING.islandTop + TUNING.islandHeight / 2,
};
TUNING.pillRestCenter = {
  x: TUNING.phoneX + TUNING.bezel + TUNING.pillGap + TUNING.pillWidth / 2,
  y: TUNING.buttonCenter.y,
};

export const MODES = [
  { id: "silent", symbol: "bell.slash.fill", tint: [0.92, 0.22, 0.24], title: "Silent", subtitle: "Ringer off" },
  { id: "flashlight", symbol: "flashlight.on.fill", tint: [0.22, 0.52, 0.98], title: "Flashlight", subtitle: "On" },
  { id: "focus", symbol: "moon.fill", tint: [0.62, 0.38, 0.96], title: "Focus", subtitle: "Do Not Disturb" },
  { id: "camera", symbol: "camera.fill", tint: [0.98, 0.78, 0.18], title: "Camera", subtitle: "Open" },
  { id: "translate", symbol: "translate", tint: [0.18, 0.74, 0.72], title: "Translate", subtitle: "Ready" },
  { id: "shortcut", symbol: "square.grid.2x2.fill", tint: [0.98, 0.52, 0.22], title: "Shortcut", subtitle: "Run" },
];

export const REEL = { dt: 1 / 60, totalFrames: 640 };
REEL.duration = REEL.totalFrames * REEL.dt;

export const DEMO_STILLS = [
  { name: "Idle", frame: 8 },
  { name: "Press-down", frame: 24 },
  { name: "Mid-stretch", frame: 36 },
  { name: "Silent", frame: 78 },
  { name: "Flashlight", frame: 150 },
  { name: "Focus", frame: 220 },
  { name: "Hold ring", frame: 330 },
  { name: "Retract", frame: 468 },
  { name: "Settings", frame: 600 },
];
export const DEMO_DURATION = REEL.duration;

function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}
function clamp01(x) {
  return clamp(x, 0, 1);
}
function lerp(a, b, t) {
  return a + (b - a) * t;
}
function easeOut(t) {
  const x = clamp01(t);
  return 1 - (1 - x) ** 3;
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

export function stiffness(response) {
  const r = Math.max(response, 0.05);
  const omega = (2 * Math.PI) / r;
  return omega * omega;
}

export function snapProgress(liquid) {
  return 0.58 + 0.26 * clamp01(liquid);
}

export function neckWidth(progress, liquid, thickness) {
  const snap = snapProgress(liquid);
  const p = clamp01(progress);
  if (p >= snap) return 0;
  const t = snap <= 0 ? 1 : p / snap;
  const linger = 0.42 + 0.7 * clamp01(liquid);
  return Math.max(thickness, 0) * (1 - t) ** linger;
}

export function pillPose(progress, pressScale, corner, reduceMotion) {
  const p = clamp01(progress);
  const w = TUNING.pillWidth;
  const h = TUNING.pillHeight;
  const restX = TUNING.pillRestCenter.x - w / 2;
  const restY = TUNING.pillRestCenter.y - h / 2;
  if (reduceMotion) {
    const scale = lerp(TUNING.reduceScale, 1, p);
    return { x: restX, y: restY, width: w, height: h, corner, scale, opacity: p, anchorX: 0, anchorY: 0.5 };
  }
  const scale = lerp(TUNING.pillEnterScale, 1, p) * pressScale;
  const collapsedX = TUNING.phoneX - 10;
  const x = lerp(collapsedX, restX, p);
  const y = TUNING.buttonCenter.y - h / 2;
  return {
    x, y, width: w, height: h, corner, scale,
    opacity: p > 0.01 ? 1 : 0,
    anchorX: 0, anchorY: 0.5,
  };
}

function smoothMin(a, b, k) {
  if (!(k > 0)) return Math.min(a, b);
  const h = Math.max(k - Math.abs(a - b), 0) / k;
  return Math.min(a, b) - h * h * k * 0.25;
}

function sdRoundRect(px, py, x, y, w, h, r) {
  const cx = x + w / 2;
  const cy = y + h / 2;
  const qx = Math.abs(px - cx) - w / 2 + r;
  const qy = Math.abs(py - cy) - h / 2 + r;
  const ox = Math.max(qx, 0);
  const oy = Math.max(qy, 0);
  return Math.hypot(ox, oy) + Math.min(Math.max(qx, qy), 0) - r;
}

function sdCapsule(px, py, ax, ay, bx, by, radius) {
  const abx = bx - ax;
  const aby = by - ay;
  const len2 = abx * abx + aby * aby;
  let t = 0;
  if (len2 > 0) t = Math.min(Math.max(((px - ax) * abx + (py - ay) * aby) / len2, 0), 1);
  return Math.hypot(px - (ax + abx * t), py - (ay + aby * t)) - radius;
}

export function fieldAt(px, py, progress, pill, bulge, liquid, thickness) {
  const p = clamp01(progress);
  const b = Math.max(bulge, 0);
  const rail = sdRoundRect(
    px, py,
    TUNING.phoneX + 1 - 5 - 7 * b,
    TUNING.buttonCenter.y - 46 - 10 * b,
    14 + 10 * b,
    92 + 20 * b,
    7 + 3 * b,
  );
  const neckR = Math.max(neckWidth(p, liquid, thickness) / 2, 0);
  const reach = neckR > 0.3 ? (15 + 8 * b + 3 * (1 - p)) : (11 + 7 * b);
  const button = Math.hypot(px - (TUNING.buttonCenter.x - 4 * b), py - TUNING.buttonCenter.y) - reach;
  const neck = neckR > 0.3
    ? sdCapsule(px, py, TUNING.buttonCenter.x, TUNING.buttonCenter.y, pill.x + 8, TUNING.buttonCenter.y, neckR)
    : 1000;
  const pillSDF = sdRoundRect(px, py, pill.x, pill.y, pill.width * pill.scale, pill.height * pill.scale, Math.min(pill.corner, pill.height * pill.scale / 2));
  const k = TUNING.sdfBlend + 14 * clamp01(liquid);
  let s = smoothMin(rail, button, k);
  s = smoothMin(s, neck, k);
  if (neckR > 0.3 && p > 0.02) {
    s = smoothMin(s, pillSDF, k * (0.35 + 0.65 * (1 - Math.min(1, p / Math.max(snapProgress(liquid), 0.01)))));
  }
  return s;
}

export function islandGlyph(progress) {
  const island = TUNING.islandCenter;
  const edge = island.x + TUNING.islandWidth / 2 - 10;
  const rest = island.x + 22;
  const p = clamp01(progress);
  return { x: lerp(edge, rest, p), y: island.y };
}

function springMake(value, response, damping) {
  return { value, velocity: 0, stiffness: stiffness(response), dampingRatio: damping };
}

function springStep(spring, target, dt) {
  if (!(dt > 0) || !Number.isFinite(dt) || !Number.isFinite(target)) return;
  let remaining = Math.min(dt, TUNING.maxFrame);
  const damping = 2 * spring.dampingRatio * Math.sqrt(Math.max(spring.stiffness, 0));
  while (remaining > 1e-12) {
    const h = Math.min(remaining, TUNING.maxSubstep);
    const acceleration = spring.stiffness * (target - spring.value) - damping * spring.velocity;
    spring.velocity += acceleration * h;
    spring.value += spring.velocity * h;
    remaining -= h;
  }
}

function springSettled(spring, target, tolerance) {
  return Math.abs(spring.value - target) < tolerance && Math.abs(spring.velocity) < tolerance * 10;
}

function springSnap(spring, target) {
  spring.value = target;
  spring.velocity = 0;
}

function defaultConfig() {
  return {
    liquid: TUNING.defaultLiquid,
    neckThickness: TUNING.defaultNeckThickness,
    pillCorner: TUNING.defaultPillCorner,
    popResponse: TUNING.popResponse,
    popDamping: TUNING.popDamping,
    retractResponse: TUNING.retractResponse,
    retractDamping: TUNING.retractDamping,
    idleTimeout: TUNING.idleTimeout,
    hapticsEnabled: true,
    bezelTone: "blackTitanium",
    reduceMotion: false,
  };
}

export class LiquidBezelModel {
  constructor(modes = MODES, configuration = defaultConfig(), reduceMotion = false) {
    this.configuration = { ...defaultConfig(), ...configuration };
    this.modes = modes.length ? modes : MODES;
    this.modeIndex = 0;
    this.previousModeIndex = 0;
    this.phase = "idle";
    this.reduceMotion = reduceMotion || this.configuration.reduceMotion;
    this.elapsed = 0;
    this.holdFill = 0;
    this.morph = 1;
    this.islandProgress = 0;
    this.pressScale = 1;
    this.bezelBulge = 0;
    this.fingerDown = false;
    this.progress = springMake(0, this.configuration.popResponse, this.configuration.popDamping);
    this.island = springMake(0, TUNING.islandEnterResponse, TUNING.islandEnterDamping);
    this.press = springMake(1, 0.22, 1);
    this.bulge = springMake(0, 0.28, 1);
    this.idleClock = 0;
    this.holdClock = 0;
    this.morphClock = TUNING.morphDuration;
    this.holdReleasing = false;
    this.holdReleaseFrom = 0;
    this.holdReleaseClock = 0;
    this.fadeClock = TUNING.reduceFadeDuration;
    this.fadeTarget = 0;
    this.fadeShown = 0;
    this.pendingCommit = false;
  }

  get mode() { return this.modes[this.modeIndex]; }
  get previousMode() { return this.modes[this.previousModeIndex]; }

  get displayedProgress() {
    if (this.reduceMotion) return this.fadeShown;
    return clamp01(this.progress.value);
  }

  get progressVelocity() {
    return this.reduceMotion ? 0 : this.progress.velocity;
  }

  get neckWidth() {
    if (this.reduceMotion) return 0;
    return neckWidth(Math.max(this.progress.value, 0), this.configuration.liquid, this.configuration.neckThickness);
  }

  field(x, y) {
    return fieldAt(
      x, y,
      Math.max(this.reduceMotion ? this.fadeShown : this.progress.value, 0),
      this.pill,
      this.bezelBulge,
      this.configuration.liquid,
      this.configuration.neckThickness,
    );
  }

  get pill() {
    return pillPose(this.displayedProgress, this.pressScale, this.configuration.pillCorner, this.reduceMotion);
  }

  get islandGlyph() {
    return islandGlyph(this.islandProgress);
  }

  get islandVisible() {
    return this.islandProgress > 0.02 && this.displayedProgress > 0.08;
  }

  get progressTarget() {
    if (this.fingerDown && this.phase === "pressed" && this.displayedProgress < 0.35) return 0;
    if (this.phase === "idle" || this.phase === "retracting") return 0;
    return 1;
  }

  get islandTarget() {
    return this.displayedProgress > 0.45 ? 1 : 0;
  }

  pressDown() {
    this.fingerDown = true;
    this.holdClock = 0;
    this.holdFill = 0;
    this.holdReleasing = false;
    this.pendingCommit = false;
    if (this.phase === "idle" || this.phase === "retracting" || this.phase === "open" || this.phase === "morphing") {
      this.phase = "pressed";
    }
    return this.configuration.hapticsEnabled ? ["press"] : [];
  }

  pressUp(moved = 0) {
    this.fingerDown = false;
    const events = [];
    if (moved > TUNING.pressHysteresis) {
      this.cancelHold();
      if (this.displayedProgress < 0.08) this.phase = "idle";
      else if (this.phase === "pressed") this.phase = this.displayedProgress > 0.9 ? "open" : "popping";
      return events;
    }
    if (this.pendingCommit) {
      this.pendingCommit = false;
      return this.commit();
    }
    if (this.holdFill > 0 && this.holdClock >= TUNING.holdArm) {
      this.beginHoldRelease();
      this.phase = this.displayedProgress > 0.9 ? "open" : "popping";
      this.idleClock = 0;
      return events;
    }
    return this.presentOrCycle();
  }

  activate() {
    this.pressDown();
    return this.pressUp();
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return [];
    const frame = Math.min(dt, TUNING.maxFrame);
    this.elapsed += frame;
    const events = [];

    const pressTarget = this.fingerDown ? TUNING.pressScale : 1;
    springStep(this.press, pressTarget, frame);
    this.pressScale = this.press.value;

    let bulgeTarget = 0;
    if (this.fingerDown) bulgeTarget = 1;
    else if (this.phase === "retracting" || this.phase === "idle") bulgeTarget = 0;
    else bulgeTarget = Math.max(0, 0.55 * (1 - this.displayedProgress));
    this.bulge.dampingRatio = (this.phase === "retracting" || (!this.fingerDown && this.phase === "idle"))
      ? TUNING.retractDamping
      : 1;
    springStep(this.bulge, bulgeTarget, frame);
    this.bezelBulge = this.bulge.value;

    if (this.fingerDown) {
      this.holdClock += frame;
      if (this.holdClock >= TUNING.holdArm) {
        if (this.phase !== "holding") {
          this.phase = "holding";
          if (this.displayedProgress < 0.2) events.push(...this.presentWithoutCycle());
        }
        const filled = (this.holdClock - TUNING.holdArm) / TUNING.holdFillDuration;
        this.holdFill = clamp01(filled);
        if (this.holdFill >= 1 && !this.pendingCommit) {
          this.pendingCommit = true;
          events.push(...this.commit());
          this.fingerDown = false;
        }
      }
    } else if (this.holdReleasing) {
      this.holdReleaseClock += frame;
      const t = clamp01(this.holdReleaseClock / TUNING.holdReleaseDuration);
      this.holdFill = this.holdReleaseFrom * (1 - easeOut(t));
      if (t >= 1) {
        this.holdFill = 0;
        this.holdReleasing = false;
      }
    }

    if (this.phase === "morphing") {
      this.morphClock += frame;
      this.morph = clamp01(this.morphClock / TUNING.morphDuration);
      if (this.morph >= 1) {
        this.morph = 1;
        this.phase = "open";
        this.idleClock = 0;
      }
    }

    if (this.reduceMotion) {
      this.fadeClock += frame;
      const rate = frame / TUNING.reduceFadeDuration;
      if (this.fadeShown < this.fadeTarget) this.fadeShown = Math.min(this.fadeTarget, this.fadeShown + rate);
      else if (this.fadeShown > this.fadeTarget) this.fadeShown = Math.max(this.fadeTarget, this.fadeShown - rate * 1.15);
      this.fadeShown = clamp01(this.fadeShown);
    } else {
      const target = this.progressTarget;
      const retracting = target < 0.5;
      this.progress.stiffness = stiffness(retracting ? this.configuration.retractResponse : this.configuration.popResponse);
      this.progress.dampingRatio = retracting ? this.configuration.retractDamping : this.configuration.popDamping;
      springStep(this.progress, target, frame);
    }

    springStep(this.island, this.islandTarget, frame);
    this.islandProgress = clamp01(this.island.value);

    if (this.phase === "pressed" && !this.fingerDown && this.displayedProgress > 0.02) {
      this.phase = "popping";
    }
    if ((this.phase === "popping" || this.phase === "pressed")
        && springSettled(this.progress, 1, 0.01) && this.displayedProgress > 0.98) {
      if (this.phase !== "holding" && this.phase !== "morphing") {
        this.phase = "open";
        this.idleClock = 0;
        events.push("popped");
      }
    }
    if (this.phase === "open" && !this.fingerDown) {
      this.idleClock += frame;
      if (this.idleClock >= this.configuration.idleTimeout) {
        this.phase = "retracting";
        this.fadeTarget = 0;
        this.fadeClock = 0;
      }
    }
    if (this.phase === "retracting") {
      const settled = this.reduceMotion
        ? this.fadeShown <= 0.01
        : springSettled(this.progress, 0, 0.01) && this.displayedProgress < 0.02;
      if (settled) {
        this.phase = "idle";
        springSnap(this.progress, 0);
        this.fadeShown = 0;
        springSnap(this.island, 0);
        this.islandProgress = 0;
        events.push("retracted");
      }
    }
    return events;
  }

  presentOrCycle() {
    const events = [];
    const alreadyOpen = this.displayedProgress > 0.35 && (
      this.phase === "open" || this.phase === "morphing" || this.phase === "pressed"
      || this.phase === "popping" || this.phase === "holding"
    );
    this.idleClock = 0;
    this.fadeTarget = 1;
    this.fadeClock = 0;
    if (alreadyOpen) {
      this.previousModeIndex = this.modeIndex;
      this.modeIndex = (this.modeIndex + 1) % this.modes.length;
      events.push(`mode${this.modeIndex}`);
      if (this.configuration.hapticsEnabled) events.push("modehaptic");
      events.push("announce");
      this.phase = "morphing";
      this.morph = 0;
      this.morphClock = 0;
    } else {
      if (this.configuration.hapticsEnabled) events.push("modehaptic");
      events.push("announce");
      this.phase = "popping";
      this.morph = 1;
    }
    return events;
  }

  presentWithoutCycle() {
    this.fadeTarget = 1;
    this.fadeClock = 0;
    this.phase = "holding";
    this.idleClock = 0;
    return ["announce"];
  }

  commit() {
    const events = [`committed${this.modeIndex}`, "announce"];
    if (this.configuration.hapticsEnabled) events.push("commit");
    this.phase = "open";
    this.idleClock = 0;
    this.holdFill = 1;
    return events;
  }

  cancelHold() {
    if (this.holdFill > 0) this.beginHoldRelease();
    this.holdClock = 0;
    this.pendingCommit = false;
  }

  beginHoldRelease() {
    this.holdReleasing = true;
    this.holdReleaseFrom = this.holdFill;
    this.holdReleaseClock = 0;
    this.holdClock = 0;
  }
}

export function applyCue(frame, model) {
  switch (frame) {
    case 18: model.pressDown(); break;
    case 28: model.pressUp(); break;
    case 118: model.pressDown(); break;
    case 122: model.pressUp(); break;
    case 188: model.pressDown(); break;
    case 192: model.pressUp(); break;
    case 268: model.pressDown(); break;
    case 348: model.pressUp(); break;
    default: break;
  }
}

export function modelAtFrame(frame, reduceMotion = false) {
  const model = new LiquidBezelModel(MODES, defaultConfig(), reduceMotion);
  const last = Math.min(Math.max(frame, 0), REEL.totalFrames);
  for (let i = 0; i < last; i += 1) {
    applyCue(i, model);
    model.step(REEL.dt);
  }
  applyCue(last, model);
  return model;
}

export function demoAt(time) {
  const frame = Math.round(time / REEL.dt);
  return modelAtFrame(frame);
}

function body(model) {
  const pill = model.pill;
  return [
    model.phase,
    `${model.modeIndex}`,
    fmt(model.displayedProgress),
    fmt(model.progressVelocity),
    fmt(model.neckWidth),
    fmt(model.holdFill),
    fmt(model.morph),
    fmt(model.islandProgress),
    fmt(model.pressScale),
    fmt(model.bezelBulge),
    fmt(pill.x),
    fmt(pill.y),
    fmt(pill.scale),
    fmt(pill.opacity),
    fmt(model.islandGlyph.x),
    fmt(model.elapsed),
    model.reduceMotion ? "1" : "0",
  ].join(" ");
}

function describe(events) {
  if (!events.length) return "e";
  return `e ${events.join(" ")}`;
}

export function goldenTrace() {
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `liquid ${fmt(TUNING.defaultLiquid)}`,
    `neck ${fmt(TUNING.defaultNeckThickness)} snap ${fmt(snapProgress(0.55))}`,
    `spring ${fmt(TUNING.popResponse)} ${fmt(TUNING.popDamping)} ${fmt(TUNING.retractResponse)} ${fmt(TUNING.retractDamping)}`,
    `stiffness ${fmt(stiffness(0.4))} ${fmt(stiffness(0.32))}`,
    `hold ${fmt(TUNING.holdArm)} ${fmt(TUNING.holdFillDuration)} ${fmt(TUNING.holdReleaseDuration)}`,
    `idle ${fmt(TUNING.idleTimeout)}`,
    `phone ${fmt(TUNING.phoneX)} ${fmt(TUNING.phoneY)} ${fmt(TUNING.phoneWidth)} ${fmt(TUNING.phoneHeight)}`,
    `button ${fmt(TUNING.buttonCenter.x)} ${fmt(TUNING.buttonCenter.y)}`,
    `reel ${REEL.totalFrames} ${fmt(REEL.duration)}`,
  ];
  for (const p of [0, 0.2, 0.4, 0.55, 0.7, 0.85, 1]) {
    lines.push(`n ${fmt(p)} ${fmt(neckWidth(p, 0.55, 16))}`);
  }

  const model = new LiquidBezelModel();
  const snap = (tag) => lines.push(`${tag} ${body(model)}`);
  const note = (tag, events) => lines.push(`${tag} ${describe(events)}`);
  snap("s");
  note("s", model.pressDown());
  snap("s");
  note("s", model.pressUp());
  snap("s");
  for (let i = 0; i < 18; i += 1) {
    note("s", model.step(REEL.dt));
    snap("s");
  }
  note("s", model.pressDown());
  note("s", model.pressUp());
  snap("s");
  for (let i = 0; i < 10; i += 1) {
    model.step(REEL.dt);
    snap("s");
  }
  const reduced = new LiquidBezelModel(MODES, defaultConfig(), true);
  note("r", reduced.activate());
  lines.push(`r ${body(reduced)}`);
  for (let i = 0; i < 8; i += 1) {
    reduced.step(REEL.dt);
    lines.push(`r ${body(reduced)}`);
  }

  const frames = [...DEMO_STILLS.map((s) => s.frame), 0, 24, 28, 36, 78, 122, 192, 330, 468, REEL.totalFrames - 1];
  const seen = [];
  for (const frame of frames) {
    if (seen.includes(frame)) continue;
    seen.push(frame);
    lines.push(`f ${frame} ${body(modelAtFrame(frame))}`);
  }
  return `${lines.join("\n")}\n`;
}
