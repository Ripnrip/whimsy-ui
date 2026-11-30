// One deterministic stable-fluids step on a square grid.
// Velocity is in cells per second. Force positions are 0..1 across the grid.
// Order: gaussian forces, semi-Lagrangian advection, optional viscosity,
// optional vorticity confinement, pressure projection, dye advection.
// The GPU field follows the same discrete scheme (see renderer-gl.js).

export function mulberry32(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function createField(size) {
  if (!Number.isInteger(size) || size < 4) {
    throw new Error("field size must be an integer >= 4");
  }
  return {
    n: size,
    u: new Float64Array(size * size),
    v: new Float64Array(size * size),
    d: new Float64Array(size * size),
  };
}

export function forcesFromSeed(seed, count = 3) {
  const rand = mulberry32(seed >>> 0);
  const forces = [];
  for (let i = 0; i < count; i += 1) {
    const angle = rand() * Math.PI * 2;
    const speed = 8 + rand() * 28;
    forces.push({
      x: 0.2 + rand() * 0.6,
      y: 0.2 + rand() * 0.6,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed,
      density: 0.35 + rand() * 0.65,
      radius: 0.08 + rand() * 0.06,
    });
  }
  return forces;
}

function at(field, n, x, y) {
  if (x < 0) x = 0;
  else if (x >= n) x = n - 1;
  if (y < 0) y = 0;
  else if (y >= n) y = n - 1;
  return field[x + y * n];
}

function sample(field, n, x, y) {
  if (x < 0) x = 0;
  else if (x > n - 1) x = n - 1;
  if (y < 0) y = 0;
  else if (y > n - 1) y = n - 1;
  const x0 = Math.floor(x);
  const y0 = Math.floor(y);
  const tx = x - x0;
  const ty = y - y0;
  const x1 = x0 + 1 < n ? x0 + 1 : x0;
  const y1 = y0 + 1 < n ? y0 + 1 : y0;
  const i00 = field[x0 + y0 * n];
  const i10 = field[x1 + y0 * n];
  const i01 = field[x0 + y1 * n];
  const i11 = field[x1 + y1 * n];
  const a = i00 * (1 - tx) + i10 * tx;
  const b = i01 * (1 - tx) + i11 * tx;
  return a * (1 - ty) + b * ty;
}

export function applyForces(state, forces) {
  const { n, u, v, d } = state;
  for (const force of forces) {
    const cx = force.x * (n - 1);
    const cy = force.y * (n - 1);
    const rad = Math.max(0.75, (force.radius ?? 0.1) * n);
    const r2 = rad * rad;
    const reach = rad * 3;
    const x0 = Math.max(0, Math.floor(cx - reach));
    const x1 = Math.min(n - 1, Math.ceil(cx + reach));
    const y0 = Math.max(0, Math.floor(cy - reach));
    const y1 = Math.min(n - 1, Math.ceil(cy + reach));
    const vx = force.vx || 0;
    const vy = force.vy || 0;
    const density = force.density || 0;
    for (let y = y0; y <= y1; y += 1) {
      for (let x = x0; x <= x1; x += 1) {
        const dx = x - cx;
        const dy = y - cy;
        const w = Math.exp(-(dx * dx + dy * dy) / r2);
        const i = x + y * n;
        u[i] += vx * w;
        v[i] += vy * w;
        d[i] += density * w;
      }
    }
  }
}

function advectVelocity(state, dt, decay) {
  const { n, u, v } = state;
  const u0 = u.slice();
  const v0 = v.slice();
  const nu = new Float64Array(n * n);
  const nv = new Float64Array(n * n);
  for (let y = 0; y < n; y += 1) {
    for (let x = 0; x < n; x += 1) {
      const i = x + y * n;
      nu[i] = sample(u0, n, x - dt * u0[i], y - dt * v0[i]) * decay;
      nv[i] = sample(v0, n, x - dt * u0[i], y - dt * v0[i]) * decay;
    }
  }
  u.set(nu);
  v.set(nv);
}

function advectDye(state, dt, decay) {
  const { n, u, v, d } = state;
  const d0 = d.slice();
  const next = new Float64Array(n * n);
  for (let y = 0; y < n; y += 1) {
    for (let x = 0; x < n; x += 1) {
      const i = x + y * n;
      next[i] = sample(d0, n, x - dt * u[i], y - dt * v[i]) * decay;
    }
  }
  d.set(next);
}

function diffuseInto(field, n, dt, viscosity, iterations) {
  const alpha = 1 / (viscosity * dt);
  const beta = 4 + alpha;
  const center = Float64Array.from(field);
  const next = new Float64Array(n * n);
  for (let k = 0; k < iterations; k += 1) {
    for (let y = 0; y < n; y += 1) {
      for (let x = 0; x < n; x += 1) {
        const sum = at(field, n, x - 1, y) + at(field, n, x + 1, y)
          + at(field, n, x, y - 1) + at(field, n, x, y + 1);
        next[x + y * n] = (sum + alpha * center[x + y * n]) / beta;
      }
    }
    field.set(next);
  }
}

function confine(state, dt, epsilon) {
  const { n, u, v } = state;
  const curl = new Float64Array(n * n);
  for (let y = 1; y < n - 1; y += 1) {
    for (let x = 1; x < n - 1; x += 1) {
      const vR = v[x + 1 + y * n];
      const vL = v[x - 1 + y * n];
      const uT = u[x + (y + 1) * n];
      const uB = u[x + (y - 1) * n];
      curl[x + y * n] = 0.5 * ((vR - vL) - (uT - uB));
    }
  }
  const nu = u.slice();
  const nv = v.slice();
  for (let y = 1; y < n - 1; y += 1) {
    for (let x = 1; x < n - 1; x += 1) {
      const i = x + y * n;
      let etaX = 0.5 * (Math.abs(curl[i + 1]) - Math.abs(curl[i - 1]));
      let etaY = 0.5 * (Math.abs(curl[i + n]) - Math.abs(curl[i - n]));
      const mag = Math.hypot(etaX, etaY);
      if (mag < 1e-8) continue;
      etaX /= mag;
      etaY /= mag;
      const w = curl[i];
      nu[i] += epsilon * dt * etaY * w;
      nv[i] += epsilon * dt * -etaX * w;
    }
  }
  u.set(nu);
  v.set(nv);
}

function project(state, iterations) {
  const { n, u, v } = state;
  const div = new Float64Array(n * n);
  const p = new Float64Array(n * n);
  const next = new Float64Array(n * n);
  for (let y = 0; y < n; y += 1) {
    for (let x = 0; x < n; x += 1) {
      div[x + y * n] = 0.5 * (
        at(u, n, x + 1, y) - at(u, n, x - 1, y)
        + at(v, n, x, y + 1) - at(v, n, x, y - 1)
      );
    }
  }
  for (let k = 0; k < iterations; k += 1) {
    for (let y = 0; y < n; y += 1) {
      for (let x = 0; x < n; x += 1) {
        const i = x + y * n;
        const sum = at(p, n, x - 1, y) + at(p, n, x + 1, y)
          + at(p, n, x, y - 1) + at(p, n, x, y + 1);
        next[i] = (sum - div[i]) * 0.25;
      }
    }
    p.set(next);
  }
  for (let y = 0; y < n; y += 1) {
    for (let x = 0; x < n; x += 1) {
      const i = x + y * n;
      u[i] -= 0.5 * (at(p, n, x + 1, y) - at(p, n, x - 1, y));
      v[i] -= 0.5 * (at(p, n, x, y + 1) - at(p, n, x, y - 1));
    }
  }
}

export function meanAbsDivergence(state) {
  const { n, u, v } = state;
  if (n < 3) return 0;
  let acc = 0;
  let count = 0;
  for (let y = 1; y < n - 1; y += 1) {
    for (let x = 1; x < n - 1; x += 1) {
      const div = 0.5 * (
        u[x + 1 + y * n] - u[x - 1 + y * n]
        + v[x + (y + 1) * n] - v[x + (y - 1) * n]
      );
      acc += Math.abs(div);
      count += 1;
    }
  }
  return acc / count;
}

export function checksum(state) {
  let h = 2166136261;
  const mix = (value) => {
    const rounded = Math.round(value * 1e6) | 0;
    h ^= rounded + 0x9e3779b9;
    h = Math.imul(h, 16777619);
  };
  for (let i = 0; i < state.u.length; i += 1) {
    mix(state.u[i]);
    mix(state.v[i]);
    mix(state.d[i]);
  }
  return h >>> 0;
}

/**
 * Advance the field by `dt` seconds.
 * options.forces: {x, y, vx, vy, density, radius} in the units above.
 * options.iterations: Jacobi iterations for viscosity and pressure.
 */
export function stepFluid(state, dt, options = {}) {
  if (!(dt >= 0) || !Number.isFinite(dt)) {
    throw new Error("dt must be a finite, non-negative number");
  }
  const iterations = options.iterations ?? 20;
  const viscosity = options.viscosity ?? 0;
  const dissipation = options.dissipation ?? 0;
  const dyeDissipation = options.dyeDissipation ?? dissipation;
  const confinement = options.confinement ?? 0;
  applyForces(state, options.forces || []);
  advectVelocity(state, dt, Math.exp(-dissipation * dt));
  if (viscosity > 0) {
    diffuseInto(state.u, state.n, dt, viscosity, iterations);
    diffuseInto(state.v, state.n, dt, viscosity, iterations);
  }
  if (confinement > 0) confine(state, dt, confinement);
  project(state, iterations);
  advectDye(state, dt, Math.exp(-dyeDissipation * dt));
  return state;
}
