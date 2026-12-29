// Port of LiquidTabBarCore. Constants match LiquidTabTuning.swift.
// The golden trace matches Tests/LiquidTabBarCoreTests/Fixtures/golden-trace.txt.

export const TUNING = {
  sceneWidth: 390,
  sceneHeight: 844,
  barInset: 15.6,
  barHeight: 64,
  homeIndicatorY: 826,
  barBottom: 34,
  blobInsetY: 6,
  blobPadX: 4,
  defaultSpringResponse: 0.4,
  defaultSpringDamping: 1,
  flickDamping: 0.8,
  sheetResponse: 0.3,
  sheetDamping: 0.8,
  defaultBlobStretch: 0.74,
  minBlobStretch: 0,
  maxBlobStretch: 0.85,
  minSpringResponse: 0.18,
  maxSpringResponse: 0.8,
  minSpringDamping: 0.7,
  maxSpringDamping: 1.2,
  defaultGlassThickness: 1,
  defaultGlassBlur: 18,
  defaultRefraction: 0.72,
  minGlassThickness: 0.4,
  maxGlassThickness: 1.8,
  minGlassBlur: 6,
  maxGlassBlur: 32,
  minRefraction: 0,
  maxRefraction: 1.4,
  refractionDuration: 0.44,
  pressScale: 0.97,
  pressDuration: 0.12,
  pressHysteresis: 10,
  selectBounce: 1.06,
  enterScale: 0.94,
  crossfadeBlur: 2,
  staggerMin: 0.03,
  staggerMax: 0.08,
  morphDuration: 0.5,
  morphExitDuration: 0.28,
  searchFadeDuration: 0.28,
  sheetDuration: 0.42,
  typeInterval: 0.078,
  caretPeriod: 0.53,
  typedPlaceholder: "sunset",
  rubberbandC: 0.55,
  deceleration: 0.998,
  dragSlop: 8,
  badgeSpringResponse: 0.32,
  badgeSpringDamping: 0.78,
  maxBadge: 99,
  defaultAlertCount: 3,
  maxFrame: 0.1,
  maxSubstep: 1 / 240,
};

TUNING.barY = TUNING.sceneHeight - TUNING.barBottom - TUNING.barHeight;
TUNING.tabsBarWidth = TUNING.sceneWidth * 0.92;
TUNING.searchBarWidth = TUNING.sceneWidth - 8;
TUNING.barRadius = TUNING.barHeight / 2;
TUNING.blobHeight = TUNING.barHeight - TUNING.blobInsetY * 2;

export const DEFAULT_TABS = [
  { id: "home", symbol: "house.fill", title: "Home", badge: null, isSearch: false },
  { id: "saved", symbol: "bookmark.fill", title: "Saved", badge: null, isSearch: false },
  { id: "trips", symbol: "suitcase.fill", title: "Trips", badge: null, isSearch: false },
  { id: "alerts", symbol: "bell.fill", title: "Alerts", badge: 3, isSearch: false },
  { id: "search", symbol: "magnifyingglass", title: "Search", badge: null, isSearch: true },
];

export function defaultConfiguration() {
  return {
    tabs: DEFAULT_TABS.map((tab) => ({ ...tab })),
    tint: [0.12, 0.46, 0.96],
    glassThickness: TUNING.defaultGlassThickness,
    glassBlur: TUNING.defaultGlassBlur,
    refractionStrength: TUNING.defaultRefraction,
    blobStretch: TUNING.defaultBlobStretch,
    springResponse: TUNING.defaultSpringResponse,
    springDamping: TUNING.defaultSpringDamping,
    showsLabels: true,
    background: "auto",
    searchEnabled: true,
    haptics: true,
    reduceMotion: false,
  };
}

export const REEL = {
  dt: 1 / 60,
  motionFrames: 620,
  reduceSpan: 70,
};
REEL.reduceStart = REEL.motionFrames;
REEL.totalFrames = REEL.motionFrames + REEL.reduceSpan;
REEL.duration = REEL.totalFrames * REEL.dt;

export const STILLS = [
  { name: "Home over ocean", frame: 8 },
  { name: "Blob mid-stretch", frame: 37 },
  { name: "Long jump stretch", frame: 163 },
  { name: "Alerts badge", frame: 148 },
  { name: "Rubber-band drag", frame: 248 },
  { name: "Search morph", frame: 306 },
  { name: "Sunset suggestions", frame: 400 },
  { name: "Dark mode", frame: 500 },
  { name: "Settings panel", frame: 560 },
];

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

function clamp(x, lo, hi) {
  return Math.min(Math.max(x, lo), hi);
}
function clamp01(x) {
  return clamp(x, 0, 1);
}
function lerp(a, b, t) {
  return a + (b - a) * t;
}

export function rubberband(overshoot, dim, c = TUNING.rubberbandC) {
  if (!Number.isFinite(overshoot) || !Number.isFinite(dim)) return 0;
  const d = Math.max(dim, 1e-6);
  const coeff = Math.max(c, 0);
  return (overshoot * d * coeff) / (d + coeff * Math.abs(overshoot));
}

export function project(velocity) {
  if (!Number.isFinite(velocity)) return 0;
  const d = TUNING.deceleration;
  return (velocity / 1000) * d / (1 - d);
}

function easeOut(t) {
  const x = clamp01(t);
  return 1 - (1 - x) ** 3;
}

export function staggerDelay(order, count) {
  const n = Math.max(count, 1);
  const i = clamp(order, 0, n - 1);
  if (n === 1) return TUNING.staggerMin;
  const u = i / (n - 1);
  const shaped = u * u * (3 - 2 * u);
  return lerp(TUNING.staggerMin, TUNING.staggerMax, shaped);
}

function tabSlotWidth(barWidth, count) {
  return barWidth / Math.max(count, 1);
}

export function tabCenterX(index, barX, barWidth, count) {
  const slot = tabSlotWidth(barWidth, count);
  return barX + slot * (index + 0.5);
}

function blobWidth(barWidth, count) {
  return Math.max(28, tabSlotWidth(barWidth, count) - TUNING.blobPadX * 2);
}

function restEdges(index, barX, barWidth, count) {
  const width = blobWidth(barWidth, count);
  const center = tabCenterX(index, barX, barWidth, count);
  return { left: center - width / 2, right: center + width / 2 };
}

export function nearestTab(x, barX, barWidth, count) {
  const n = Math.max(count, 1);
  let best = 0;
  let bestDist = Infinity;
  for (let i = 0; i < n; i += 1) {
    const d = Math.abs(x - tabCenterX(i, barX, barWidth, n));
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}

export function draggedCenter(fingerX, barX, barWidth, count) {
  const n = Math.max(count, 1);
  const first = tabCenterX(0, barX, barWidth, n);
  const last = tabCenterX(n - 1, barX, barWidth, n);
  const dim = Math.max(barWidth, 1);
  if (fingerX < first) return first + rubberband(fingerX - first, dim);
  if (fingerX > last) return last + rubberband(fingerX - last, dim);
  return fingerX;
}

function leadingResponse(response, stretch) {
  const s = clamp(stretch, 0, TUNING.maxBlobStretch);
  return Math.max(TUNING.minSpringResponse, response * (1 - 0.52 * s));
}

function trailingResponse(response, stretch) {
  const s = clamp(stretch, 0, TUNING.maxBlobStretch);
  return Math.min(TUNING.maxSpringResponse, response * (1 + 0.85 * s));
}

export function stretchBounds(restWidth, stretch) {
  const rest = Math.max(restWidth, 1);
  const s = clamp(stretch, 0, TUNING.maxBlobStretch);
  return { min: rest * 0.86, max: rest * (1 + s) };
}

function constrainEdges(left, right, restWidth, stretch) {
  const bounds = stretchBounds(restWidth, stretch);
  let lo = left;
  let hi = right;
  if (hi < lo) {
    const swap = lo;
    lo = hi;
    hi = swap;
  }
  let width = hi - lo;
  const mid = (lo + hi) / 2;
  if (width < bounds.min) width = bounds.min;
  else if (width > bounds.max) width = bounds.max;
  return { left: mid - width / 2, right: mid + width / 2 };
}

function stiffness(response) {
  const r = Math.max(response, 0.05);
  const omega = (2 * Math.PI) / r;
  return omega * omega;
}

function springMake(value, stiff, dampingRatio) {
  return {
    value,
    velocity: 0,
    stiffness: Math.max(stiff, 0),
    dampingRatio: Math.max(dampingRatio, 0),
  };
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

function springSnap(spring, target) {
  spring.value = target;
  spring.velocity = 0;
}

function springSettled(spring, target, tolerance) {
  return Math.abs(spring.value - target) < tolerance && Math.abs(spring.velocity) < tolerance * 10;
}

function clamp01ch(x) {
  return clamp(x, 0, 1);
}

function clampItem(tab) {
  const copy = { ...tab };
  if (copy.badge != null) {
    copy.badge = Math.min(Math.max(copy.badge, 0), TUNING.maxBadge);
    if (copy.badge === 0) copy.badge = null;
  }
  if (!copy.id) copy.id = copy.title ? copy.title.toLowerCase() : "tab";
  if (!copy.title) copy.title = "Tab";
  if (!copy.symbol) copy.symbol = "circle";
  return copy;
}

export function clampConfiguration(config) {
  const copy = { ...config, tabs: (config.tabs || []).map(clampItem), tint: (config.tint || [0, 0, 0]).map(clamp01ch) };
  if (copy.tabs.length < 2) copy.tabs = DEFAULT_TABS.map((tab) => ({ ...tab }));
  if (copy.tabs.length > 6) copy.tabs = copy.tabs.slice(0, 6);
  if (!copy.searchEnabled) {
    copy.tabs = copy.tabs.map((tab) => ({ ...tab, isSearch: false }));
  } else if (!copy.tabs.some((tab) => tab.isSearch)) {
    copy.tabs[copy.tabs.length - 1].isSearch = true;
  }
  copy.glassThickness = clamp(copy.glassThickness, TUNING.minGlassThickness, TUNING.maxGlassThickness);
  copy.glassBlur = clamp(copy.glassBlur, TUNING.minGlassBlur, TUNING.maxGlassBlur);
  copy.refractionStrength = clamp(copy.refractionStrength, TUNING.minRefraction, TUNING.maxRefraction);
  copy.blobStretch = clamp(copy.blobStretch, TUNING.minBlobStretch, TUNING.maxBlobStretch);
  copy.springResponse = clamp(copy.springResponse, TUNING.minSpringResponse, TUNING.maxSpringResponse);
  copy.springDamping = clamp(copy.springDamping, TUNING.minSpringDamping, TUNING.maxSpringDamping);
  return copy;
}

function layout(config, morph) {
  const t = clamp01(morph);
  const width = lerp(TUNING.tabsBarWidth, TUNING.searchBarWidth, t);
  const x = (TUNING.sceneWidth - width) / 2;
  return { barX: x, barWidth: width };
}

export class LiquidTabModel {
  constructor(configuration = defaultConfiguration(), selection = 0) {
    this.configuration = clampConfiguration(configuration);
    this.phase = "tabs";
    const count = this.configuration.tabs.length;
    this.selectedIndex = Math.min(Math.max(selection, 0), Math.max(count - 1, 0));
    this.previousIndex = this.selectedIndex;
    this.elapsed = 0;
    this.dragging = false;
    this.query = "";
    const placed = layout(this.configuration, 0);
    const edges = restEdges(this.selectedIndex, placed.barX, placed.barWidth, count);
    const k = stiffness(this.configuration.springResponse);
    this.left = springMake(edges.left, k, this.configuration.springDamping);
    this.right = springMake(edges.right, k, this.configuration.springDamping);
    this.height = springMake(TUNING.blobHeight, k, this.configuration.springDamping);
    this.morph = springMake(0, stiffness(TUNING.sheetResponse), TUNING.sheetDamping);
    this.chevron = springMake(0, k, this.configuration.springDamping);
    this.sheet = springMake(0, stiffness(TUNING.sheetResponse), TUNING.sheetDamping);
    const startBadge = this.configuration.tabs.find((tab) => (tab.badge || 0) > 0)?.badge || 0;
    this.badgeCount = startBadge;
    this.badge = springMake(startBadge > 0 ? 1 : 0, stiffness(TUNING.badgeSpringResponse), TUNING.badgeSpringDamping);
    this.refractionSpring = springMake(0, stiffness(TUNING.refractionDuration), 1);
    this.press = Array.from({ length: count }, () => springMake(1, stiffness(0.18), 1));
    this.bounce = Array.from({ length: count }, () => springMake(1, stiffness(0.28), 0.82));
    this.crossfade = springMake(1, k, 1);
    this.leftTarget = edges.left;
    this.rightTarget = edges.right;
    this.dampingNow = this.configuration.springDamping;
    this.morphElapsed = 0;
    this.typeElapsed = 0;
    this.typedCount = 0;
    this.caretElapsed = 0;
    this.pressIndex = null;
    this.dragOriginX = 0;
    this.dragLastX = 0;
    this.dragVelocity = 0;
    this.squashArmed = false;
  }

  get count() {
    return this.configuration.tabs.length;
  }

  get leftEdge() {
    return this.left.value;
  }
  get rightEdge() {
    return this.right.value;
  }
  get leftVelocity() {
    return this.left.velocity;
  }
  get rightVelocity() {
    return this.right.velocity;
  }

  pose() {
    const morphValue = this.morph.value;
    const placed = layout(this.configuration, morphValue);
    const rest = blobWidth(placed.barWidth, this.count);
    let blobL = this.left.value;
    let blobR = this.right.value;
    if (!this.configuration.reduceMotion) {
      const constrained = constrainEdges(blobL, blobR, rest, this.configuration.blobStretch);
      blobL = constrained.left;
      blobR = constrained.right;
    }
    const searchP = clamp01(morphValue);
    const tabOpacity = [];
    const tabOffsetX = [];
    const tabScale = [];
    const pressScale = [];
    const iconBounce = [];
    const searchSide = Math.max(this.count - 1, 0);
    for (let i = 0; i < this.count; i += 1) {
      const order = searchSide - i;
      const delay = staggerDelay(Math.max(order, 0), this.count);
      let local = 0;
      if (this.phase === "morphing" || (this.phase === "search" && searchP < 1)) {
        local = easeOut(clamp01((this.morphElapsed - delay) / TUNING.morphExitDuration));
      } else if (this.phase === "back") {
        local = 1 - easeOut(clamp01((this.morphElapsed - delay) / TUNING.morphExitDuration));
      } else if (this.phase === "search") {
        local = 1;
      }
      let hide = this.configuration.reduceMotion ? searchP : local;
      if (this.phase === "back" && this.sheet.value > 0.08) hide = 1;
      tabOpacity.push(this.configuration.reduceMotion ? 1 - searchP : 1 - hide);
      tabOffsetX.push(this.configuration.reduceMotion ? 0 : hide * 34);
      tabScale.push(lerp(1, TUNING.enterScale, hide));
      pressScale.push(this.press[i].value);
      iconBounce.push(this.bounce[i].value);
    }
    const typed = TUNING.typedPlaceholder.slice(0, this.typedCount);
    const caret = this.phase === "search" && this.caretElapsed % TUNING.caretPeriod < TUNING.caretPeriod * 0.5;
    return {
      phase: this.phase,
      barX: placed.barX,
      barY: TUNING.barY,
      barWidth: placed.barWidth,
      barHeight: TUNING.barHeight,
      blobLeft: blobL,
      blobRight: blobR,
      blobHeight: (() => {
        const ratio = rest > 1 ? (blobR - blobL) / rest : 1;
        const thin = this.configuration.reduceMotion ? 1 : Math.max(0.78, 1 - Math.max(0, ratio - 1) * 0.28);
        return this.height.value * thin;
      })(),
      blobOpacity: this.phase === "tabs" || this.phase === "back" ? (this.configuration.reduceMotion ? this.crossfade.value : 1) : Math.max(0, 1 - searchP * 1.4),
      selectedIndex: this.selectedIndex,
      searchProgress: searchP,
      chevronOpacity: easeOut(clamp01((searchP - 0.28) / 0.42)),
      chevronScale: lerp(TUNING.enterScale, 1, clamp01((searchP - 0.28) / 0.42)),
      chevronX: placed.barX + 22 - (1 - clamp01((searchP - 0.28) / 0.42)) * 14,
      fieldOpacity: easeOut(clamp01((searchP - 0.46) / 0.40)),
      caretOn: caret,
      typedPlaceholder: this.query ? this.query : typed,
      suggestionsProgress: this.sheet.value,
      refraction: this.refractionSpring.value * this.configuration.refractionStrength,
      badgeScale: lerp(TUNING.enterScale, 1, this.badge.value),
      badgeOpacity: this.badge.value,
      badgeCount: this.badgeCount,
      tabOpacity,
      tabOffsetX,
      tabScale,
      pressScale,
      iconBounce,
      reduceMotion: this.configuration.reduceMotion,
      dark: this.configuration.background === "dark",
      blobWidth: Math.max(0, blobR - blobL),
      blobCenter: (blobL + blobR) / 2,
    };
  }

  apply(configuration) {
    const next = clampConfiguration(configuration);
    const oldCount = this.count;
    this.configuration = next;
    if (next.tabs.length !== oldCount) {
      this.press = Array.from({ length: next.tabs.length }, () => springMake(1, stiffness(0.18), 1));
      this.bounce = Array.from({ length: next.tabs.length }, () => springMake(1, stiffness(0.28), 0.82));
    }
    this.selectedIndex = Math.min(this.selectedIndex, next.tabs.length - 1);
    this.retuneSprings();
    this.seatBlob(false);
    this.syncBadge();
  }

  select(index) {
    if (index < 0 || index >= this.count) return [];
    if (this.configuration.tabs[index].isSearch && this.configuration.searchEnabled) return this.openSearch();
    if (this.phase !== "tabs" && this.phase !== "back") return [];
    if (this.phase === "back") return [];
    const changed = index !== this.selectedIndex;
    this.previousIndex = this.selectedIndex;
    this.selectedIndex = index;
    this.dampingNow = this.configuration.springDamping;
    if (this.configuration.reduceMotion) {
      springSnap(this.crossfade, 0);
      this.crossfade.velocity = 0;
      this.seatBlob(false);
    } else {
      this.aimBlob(index, true);
      this.squashArmed = changed;
      if (changed) {
        this.bounce[index].velocity += 3.2;
        springSnap(this.refractionSpring, 1);
      }
    }
    const events = [];
    if (changed) {
      events.push(`selected:${index}`);
      if (this.configuration.haptics) events.push("haptic");
    }
    return events;
  }

  openSearch() {
    if (!this.configuration.searchEnabled) return [];
    if (this.phase !== "tabs") return [];
    this.phase = "morphing";
    this.morphElapsed = 0;
    this.typeElapsed = 0;
    this.typedCount = 0;
    this.query = "";
    springSnap(this.refractionSpring, 1);
    const events = ["searchOpened"];
    if (this.configuration.haptics) events.push("haptic");
    return events;
  }

  closeSearch() {
    if (this.phase !== "search" && this.phase !== "morphing") return [];
    this.phase = "back";
    this.morphElapsed = 0;
    this.typedCount = 0;
    this.query = "";
    const events = ["searchClosed"];
    if (this.configuration.haptics) events.push("haptic");
    return events;
  }

  dragBegan(x) {
    if (this.phase !== "tabs") return;
    this.dragging = true;
    this.dragOriginX = x;
    this.dragLastX = x;
    this.dragVelocity = 0;
    this.followFinger(x);
  }

  dragMoved(x, dt) {
    if (!this.dragging) return;
    if (dt > 1e-6) this.dragVelocity = (x - this.dragLastX) / dt;
    this.dragLastX = x;
    this.followFinger(x);
  }

  dragEnded() {
    if (!this.dragging) return [];
    this.dragging = false;
    const placed = layout(this.configuration, 0);
    const center = (this.left.value + this.right.value) / 2;
    const projected = center + project(this.dragVelocity);
    let index = nearestTab(projected, placed.barX, placed.barWidth, this.count);
    const released = nearestTab(this.dragLastX, placed.barX, placed.barWidth, this.count);
    if (this.configuration.searchEnabled && released < this.count && this.configuration.tabs[released].isSearch) {
      this.dampingNow = TUNING.flickDamping;
      this.aimBlob(this.selectedIndex, false);
      this.left.velocity = this.dragVelocity;
      this.right.velocity = this.dragVelocity;
      return this.openSearch();
    }
    if (index < this.count && this.configuration.tabs[index].isSearch) index = Math.max(0, index - 1);
    this.dampingNow = TUNING.flickDamping;
    this.previousIndex = this.selectedIndex;
    const changed = index !== this.selectedIndex;
    this.selectedIndex = index;
    if (this.configuration.reduceMotion) {
      this.seatBlob(false);
    } else {
      this.aimBlob(index, true);
      this.left.velocity = this.dragVelocity;
      this.right.velocity = this.dragVelocity;
      this.bounce[index].velocity += 2.4;
      this.squashArmed = true;
    }
    const events = [];
    if (changed) {
      events.push(`selected:${index}`);
      if (this.configuration.haptics) events.push("haptic");
    }
    return events;
  }

  step(dt) {
    if (!(dt > 0) || !Number.isFinite(dt)) return [];
    const step = Math.min(dt, TUNING.maxFrame);
    this.elapsed += step;
    this.caretElapsed += step;
    if (!this.dragging) {
      springStep(this.left, this.leftTarget, step);
      springStep(this.right, this.rightTarget, step);
      if (!this.configuration.reduceMotion) {
        const placed = layout(this.configuration, this.morph.value);
        const rest = blobWidth(placed.barWidth, this.count);
        const constrained = constrainEdges(this.left.value, this.right.value, rest, this.configuration.blobStretch);
        this.left.value = constrained.left;
        this.right.value = constrained.right;
      }
      const arrived = springSettled(this.left, this.leftTarget, 0.45) && springSettled(this.right, this.rightTarget, 0.45);
      if (this.squashArmed && arrived && this.phase === "tabs" && !this.configuration.reduceMotion) {
        this.height.velocity -= 22;
        this.squashArmed = false;
      }
      springStep(this.height, TUNING.blobHeight, step);
    }
    this.stepMorph(step);
    springStep(this.chevron, this.phase === "search" || this.phase === "morphing" ? 1 : 0, step);
    const sheetTarget = this.phase === "search" && this.typedCount >= TUNING.typedPlaceholder.length ? 1 : 0;
    if (this.phase === "back") {
      this.sheet.stiffness = stiffness(0.18);
      this.sheet.dampingRatio = 1;
    } else {
      this.sheet.stiffness = stiffness(TUNING.sheetResponse);
      this.sheet.dampingRatio = TUNING.sheetDamping;
    }
    springStep(this.sheet, this.configuration.reduceMotion ? (this.phase === "search" ? 1 : 0) : sheetTarget, step);
    springStep(this.badge, this.badgeCount > 0 ? 1 : 0, step);
    springStep(this.refractionSpring, 0, step);
    springStep(this.crossfade, 1, step);
    for (let i = 0; i < this.count; i += 1) {
      springStep(this.press[i], this.pressIndex === i ? TUNING.pressScale : 1, step);
      springStep(this.bounce[i], 1, step);
    }
    if (this.phase === "morphing" && this.morph.value > 0.98) {
      this.phase = "search";
      springSnap(this.morph, 1);
    }
    if (this.phase === "back" && this.morph.value < 0.02) {
      this.phase = "tabs";
      springSnap(this.morph, 0);
      this.seatBlob(false);
    }
    if (this.phase === "search") {
      this.typeElapsed += step;
      this.typedCount = Math.min(TUNING.typedPlaceholder.length, Math.trunc(this.typeElapsed / TUNING.typeInterval));
    }
    return [];
  }

  retuneSprings() {
    const k = stiffness(this.configuration.springResponse);
    this.left.stiffness = k;
    this.right.stiffness = k;
    this.left.dampingRatio = this.dampingNow;
    this.right.dampingRatio = this.dampingNow;
    this.height.stiffness = k;
    this.height.dampingRatio = this.configuration.springDamping;
  }

  seatBlob(animated) {
    const placed = layout(this.configuration, this.morph.value);
    const edges = restEdges(this.selectedIndex, placed.barX, placed.barWidth, this.count);
    this.leftTarget = edges.left;
    this.rightTarget = edges.right;
    if (!animated) {
      springSnap(this.left, edges.left);
      springSnap(this.right, edges.right);
      springSnap(this.height, TUNING.blobHeight);
    }
  }

  aimBlob(index, leadingFaster) {
    const placed = layout(this.configuration, 0);
    const edges = restEdges(index, placed.barX, placed.barWidth, this.count);
    this.leftTarget = edges.left;
    this.rightTarget = edges.right;
    const goingRight = edges.left + edges.right > this.left.value + this.right.value;
    const stretch = this.configuration.reduceMotion ? 0 : this.configuration.blobStretch;
    const leadR = leadingFaster ? leadingResponse(this.configuration.springResponse, stretch) : this.configuration.springResponse;
    const trailR = leadingFaster ? trailingResponse(this.configuration.springResponse, stretch) : this.configuration.springResponse;
    if (this.configuration.reduceMotion) {
      this.left.stiffness = stiffness(this.configuration.springResponse);
      this.right.stiffness = this.left.stiffness;
      this.left.dampingRatio = 1;
      this.right.dampingRatio = 1;
    } else if (goingRight) {
      this.right.stiffness = stiffness(leadR);
      this.left.stiffness = stiffness(trailR);
      this.right.dampingRatio = this.dampingNow;
      this.left.dampingRatio = this.dampingNow;
    } else {
      this.left.stiffness = stiffness(leadR);
      this.right.stiffness = stiffness(trailR);
      this.left.dampingRatio = this.dampingNow;
      this.right.dampingRatio = this.dampingNow;
    }
    if (!this.configuration.reduceMotion) this.height.velocity -= 18;
  }

  followFinger(x) {
    const placed = layout(this.configuration, 0);
    const center = draggedCenter(x, placed.barX, placed.barWidth, this.count);
    const width = blobWidth(placed.barWidth, this.count);
    springSnap(this.left, center - width / 2);
    springSnap(this.right, center + width / 2);
    this.leftTarget = this.left.value;
    this.rightTarget = this.right.value;
  }

  stepMorph(dt) {
    this.morphElapsed += dt;
    let target = 0;
    if (this.phase === "morphing" || this.phase === "search") target = 1;
    if (this.configuration.reduceMotion) {
      this.morph.dampingRatio = 1;
      this.morph.stiffness = stiffness(TUNING.searchFadeDuration);
    } else {
      this.morph.dampingRatio = TUNING.sheetDamping;
      this.morph.stiffness = stiffness(TUNING.sheetResponse);
    }
    springStep(this.morph, target, dt);
    this.morph.value = clamp01(this.morph.value);
  }

  syncBadge() {
    const next = Math.max(0, ...this.configuration.tabs.map((tab) => tab.badge || 0));
    this.badgeCount = next;
    if (this.configuration.reduceMotion) springSnap(this.badge, next > 0 ? 1 : 0);
  }
}

function applyReel(frame, model) {
  switch (frame) {
    case 30:
      model.select(1);
      break;
    case 78:
      model.select(2);
      break;
    case 112:
      model.select(3);
      break;
    case 156:
      model.select(0);
      break;
    case 162:
      model.select(3);
      break;
    case 210:
      model.select(0);
      break;
    case 228:
      model.dragBegan(tabCenterX(0, (TUNING.sceneWidth - TUNING.tabsBarWidth) / 2, TUNING.tabsBarWidth, 5));
      break;
    case 259:
      model.dragEnded();
      break;
    case 300:
      model.select(4);
      break;
    case 450:
      model.closeSearch();
      break;
    case 470: {
      const dark = { ...model.configuration, background: "dark", tabs: model.configuration.tabs.map((tab) => ({ ...tab })) };
      model.apply(dark);
      break;
    }
    case 540: {
      const light = { ...model.configuration, background: "light", tabs: model.configuration.tabs.map((tab) => ({ ...tab })) };
      model.apply(light);
      break;
    }
    default:
      if (frame >= 229 && frame <= 258) {
        const t = (frame - 228) / 30;
        const home = tabCenterX(0, (TUNING.sceneWidth - TUNING.tabsBarWidth) / 2, TUNING.tabsBarWidth, 5);
        model.dragMoved(lerp(home, home - 150, t), REEL.dt);
      }
      break;
  }
}

export function showsSettings(frame) {
  return frame >= 540 && frame < REEL.reduceStart;
}

export function modelAtFrame(frame) {
  if (frame >= REEL.reduceStart) {
    const config = defaultConfiguration();
    config.reduceMotion = true;
    const model = new LiquidTabModel(config);
    const local = frame - REEL.reduceStart;
    for (let i = 0; i < Math.max(0, local); i += 1) {
      if (i === 8) model.select(1);
      if (i === 28) model.openSearch();
      if (i === 60) model.closeSearch();
      model.step(REEL.dt);
    }
    return model;
  }
  const model = new LiquidTabModel();
  for (let i = 0; i < Math.max(0, frame); i += 1) {
    applyReel(i, model);
    model.step(REEL.dt);
  }
  return model;
}

export function demoAt(time) {
  const frame = !Number.isFinite(time) || time <= 0 ? 0 : Math.floor(time / REEL.dt + 0.5);
  return { model: modelAtFrame(frame), frame };
}

function body(model) {
  const pose = model.pose();
  return [
    model.phase,
    String(model.selectedIndex),
    fmt(pose.barWidth),
    fmt(pose.blobLeft),
    fmt(pose.blobRight),
    fmt(pose.blobHeight),
    fmt(model.leftVelocity),
    fmt(model.rightVelocity),
    fmt(pose.searchProgress),
    fmt(pose.chevronOpacity),
    fmt(pose.suggestionsProgress),
    pose.typedPlaceholder,
    String(pose.badgeCount),
    fmt(pose.badgeOpacity),
    pose.reduceMotion ? "1" : "0",
    pose.dark ? "1" : "0",
  ].join(" ");
}

function note(tag, events) {
  if (events.length === 0) return `${tag} e`;
  return `${tag} e ${events.join(" ")}`;
}

export function goldenTrace() {
  const lines = [
    "v1",
    `dt ${fmt(REEL.dt)}`,
    `rubber ${fmt(rubberband(40, 358))} ${fmt(rubberband(-24, 358))}`,
    `project ${fmt(project(900))} ${fmt(project(-420))}`,
    `stagger ${fmt(staggerDelay(0, 5))} ${fmt(staggerDelay(4, 5))}`,
    `spring ${fmt(stiffness(0.4))} ${fmt(TUNING.defaultSpringDamping)}`,
    `reel ${REEL.totalFrames} ${fmt(REEL.duration)}`,
  ];
  const model = new LiquidTabModel();
  lines.push(`s ${body(model)}`);
  lines.push(note("s", model.select(1)));
  lines.push(`s ${body(model)}`);
  for (let i = 0; i < 12; i += 1) {
    lines.push(note("s", model.step(REEL.dt)));
    lines.push(`s ${body(model)}`);
  }
  lines.push(note("s", model.select(3)));
  for (let i = 0; i < 8; i += 1) {
    lines.push(note("s", model.step(REEL.dt)));
    lines.push(`s ${body(model)}`);
  }
  const reducedConfig = defaultConfiguration();
  reducedConfig.reduceMotion = true;
  const reduced = new LiquidTabModel(reducedConfig);
  lines.push(note("r", reduced.select(1)));
  lines.push(`r ${body(reduced)}`);
  lines.push(note("r", reduced.openSearch()));
  for (let i = 0; i < 8; i += 1) {
    lines.push(note("r", reduced.step(REEL.dt)));
    lines.push(`r ${body(reduced)}`);
  }
  const frames = STILLS.map((still) => still.frame).concat([0, 30, 31, 300, 301, REEL.totalFrames - 1]);
  const seen = [];
  for (const frame of frames) {
    if (seen.includes(frame)) continue;
    seen.push(frame);
    lines.push(`f ${frame} ${body(modelAtFrame(frame))}`);
  }
  return `${lines.join("\n")}\n`;
}
