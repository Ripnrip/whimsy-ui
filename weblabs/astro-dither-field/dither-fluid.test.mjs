import assert from "node:assert/strict";
import test from "node:test";
import { bayerMatrix, bayerThreshold, paletteIndex, PALETTES } from "./dither.js";
import {
  checksum,
  createField,
  forcesFromSeed,
  meanAbsDivergence,
  stepFluid,
} from "./fluid.js";

const BAYER_4 = [
  [0, 8, 2, 10],
  [12, 4, 14, 6],
  [3, 11, 1, 9],
  [15, 7, 13, 5],
];

test("4x4 Bayer matrix matches the standard recurrence", () => {
  assert.deepEqual(bayerMatrix(4), BAYER_4);
});

test("8x8 Bayer matrix is a permutation of 0..63", () => {
  const matrix = bayerMatrix(8);
  const values = matrix.flat();
  assert.equal(values.length, 64);
  assert.equal(values[0], 0);
  assert.deepEqual([...values].sort((a, b) => a - b), [...Array(64).keys()]);
  assert.ok(bayerThreshold(0, 0, 8) > 0 && bayerThreshold(0, 0, 8) < 1);
});

test("palette mapping quantizes 2- and 3-color ramps", () => {
  assert.equal(paletteIndex(0, 0.5, 2), 0);
  assert.equal(paletteIndex(1, 0.5, 2), 1);
  assert.equal(paletteIndex(0.5, 0.25, 2), 1);
  assert.equal(paletteIndex(0.5, 0.75, 2), 0);
  assert.equal(paletteIndex(1, 0.5, 3), 2);
  assert.equal(paletteIndex(0.5, 0.4, 3), 1);
  assert.equal(paletteIndex(0.6, 0.1, 3), 2);
  assert.equal(paletteIndex(0.6, 0.5, 3), 1);
  assert.equal(paletteIndex(-2, 0.2, 3), 0);
  assert.equal(paletteIndex(4, 0.9, 2), 1);
  assert.equal(paletteIndex(0.5, 0.5, 9), paletteIndex(0.5, 0.5, 3));
});

test("a mid-grey 2-color dither lights half of the 4x4 cells", () => {
  const matrix = bayerMatrix(4);
  let on = 0;
  for (let y = 0; y < 4; y += 1) {
    for (let x = 0; x < 4; x += 1) {
      const threshold = (matrix[y][x] + 0.5) / 16;
      on += paletteIndex(0.5, threshold, 2);
    }
  }
  assert.equal(on, 8);
});

test("palettes are neon sets of two or three colors", () => {
  assert.ok(PALETTES.length >= 2);
  for (const palette of PALETTES) {
    assert.ok(palette.colors.length === 2 || palette.colors.length === 3);
    for (const color of palette.colors) {
      assert.equal(color.length, 3);
      for (const channel of color) assert.ok(channel >= 0 && channel <= 1);
    }
  }
});

const STEP = {
  iterations: 16,
  viscosity: 0.2,
  dissipation: 0.35,
  dyeDissipation: 0.45,
  confinement: 5,
};

function run(seed) {
  const state = createField(24);
  stepFluid(state, 1 / 30, { ...STEP, forces: forcesFromSeed(seed, 3) });
  stepFluid(state, 1 / 30, { ...STEP, forces: forcesFromSeed(seed + 17, 2) });
  return state;
}

test("fluid step is deterministic for a fixed seed", () => {
  const a = checksum(run(7));
  const b = checksum(run(7));
  const c = checksum(run(8));
  assert.equal(a, b);
  assert.notEqual(a, c);
  const state = run(7);
  for (const value of state.u) assert.ok(Number.isFinite(value));
  for (const value of state.v) assert.ok(Number.isFinite(value));
  for (const value of state.d) assert.ok(Number.isFinite(value) && value >= -1e-9);
});

test("projection inside the step reduces a divergent shove", () => {
  const state = createField(28);
  const forces = [];
  for (let i = 0; i < 8; i += 1) {
    const angle = (i / 8) * Math.PI * 2;
    forces.push({
      x: 0.5 + Math.cos(angle) * 0.08,
      y: 0.5 + Math.sin(angle) * 0.08,
      vx: Math.cos(angle) * 36,
      vy: Math.sin(angle) * 36,
      density: 0.4,
      radius: 0.07,
    });
  }
  stepFluid(state, 1 / 60, {
    forces,
    iterations: 4,
    viscosity: 0,
    dissipation: 0,
    dyeDissipation: 0,
    confinement: 0,
  });
  const before = meanAbsDivergence(state);
  stepFluid(state, 1 / 60, {
    forces: [],
    iterations: 40,
    viscosity: 0,
    dissipation: 0,
    dyeDissipation: 0,
    confinement: 0,
  });
  const after = meanAbsDivergence(state);
  assert.ok(before > 0.2, `expected a divergent field, got ${before}`);
  assert.ok(after < before * 0.45, `divergence ${after} did not fall below ${before}`);
});

test("viscosity smooths a velocity patch more than an inviscid step", () => {
  const patch = () => {
    const state = createField(20);
    for (let y = 7; y <= 12; y += 1) {
      for (let x = 7; x <= 12; x += 1) state.u[x + y * 20] = 10;
    }
    return state;
  };
  const soft = patch();
  const hard = patch();
  const opts = { iterations: 12, dissipation: 0, dyeDissipation: 0, confinement: 0, forces: [] };
  stepFluid(soft, 0.15, { ...opts, viscosity: 8 });
  stepFluid(hard, 0.15, { ...opts, viscosity: 0 });
  const variation = (state) => {
    let total = 0;
    const n = state.n;
    for (let y = 1; y < n - 1; y += 1) {
      for (let x = 1; x < n - 1; x += 1) {
        const i = x + y * n;
        total += Math.abs(state.u[i] - state.u[i - 1]) + Math.abs(state.u[i] - state.u[i - n]);
      }
    }
    return total;
  };
  assert.ok(variation(soft) < variation(hard) * 0.8);
});

test("dye deposited with no velocity fades under dissipation", () => {
  const state = createField(18);
  stepFluid(state, 0.1, {
    forces: [{ x: 0.5, y: 0.45, vx: 0, vy: 0, density: 1, radius: 0.12 }],
    iterations: 8,
    viscosity: 0,
    dissipation: 0,
    dyeDissipation: 0,
    confinement: 0,
  });
  const total = state.d.reduce((sum, value) => sum + value, 0);
  assert.ok(total > 1);
  stepFluid(state, 0.5, {
    iterations: 8,
    viscosity: 0,
    dissipation: 0,
    dyeDissipation: 2,
    confinement: 0,
  });
  const faded = state.d.reduce((sum, value) => sum + value, 0);
  assert.ok(faded < total * 0.6);
});
