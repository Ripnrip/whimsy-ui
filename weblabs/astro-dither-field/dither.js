// Ordered Bayer dither and the neon palettes the field quantizes into.
// The same recurrence is inlined in the WebGL and WebGPU display shaders.

export const PALETTES = [
  {
    id: "signal",
    label: "Signal",
    colors: [
      [0.012, 0.006, 0.024],
      [1.0, 0.169, 0.839],
      [0.227, 1.0, 0.945],
    ],
  },
  {
    id: "ion",
    label: "Ion",
    colors: [
      [0.016, 0.02, 0.008],
      [0.847, 1.0, 0.145],
      [1.0, 0.29, 0.09],
    ],
  },
  {
    id: "wire",
    label: "Wire",
    colors: [
      [0.0, 0.0, 0.0],
      [0.49, 1.0, 0.86],
    ],
  },
];

function clamp01(value) {
  if (value < 0) return 0;
  if (value > 1) return 1;
  return value;
}

/**
 * Integer Bayer value at a pixel. `n` must be a power of two >= 2.
 * The largest quadrant is the least-significant pair of bits, matching
 * [[4M+0, 4M+2], [4M+3, 4M+1]] built from [[0, 2], [3, 1]].
 */
export function bayerValue(x, y, n = 8) {
  let v = 0;
  let xc = x & (n - 1);
  let yc = y & (n - 1);
  let size = n;
  let mult = 1;
  while (size > 1) {
    size >>= 1;
    const xb = xc >= size ? 1 : 0;
    const yb = yc >= size ? 1 : 0;
    const code = yb === 0 ? (xb === 0 ? 0 : 2) : (xb === 0 ? 3 : 1);
    v += code * mult;
    mult *= 4;
    xc -= xb * size;
    yc -= yb * size;
  }
  return v;
}

export function bayerMatrix(n) {
  if (!Number.isInteger(n) || n < 2 || (n & (n - 1)) !== 0) {
    throw new Error("bayerMatrix size must be a power of two >= 2");
  }
  const matrix = [];
  for (let y = 0; y < n; y += 1) {
    const row = [];
    for (let x = 0; x < n; x += 1) row.push(bayerValue(x, y, n));
    matrix.push(row);
  }
  return matrix;
}

/** Threshold in (0, 1) for the Bayer cell covering this pixel. */
export function bayerThreshold(x, y, n = 8) {
  return (bayerValue(x, y, n) + 0.5) / (n * n);
}

/**
 * Map a 0..1 field value through an ordered-dither threshold to palette index
 * 0..colorCount-1. colorCount is 2 or 3; anything else collapses to that range.
 * `threshold` is the Bayer cell in 0..1, typically `(bayer + 0.5) / (n*n)`.
 */
export function paletteIndex(value, threshold, colorCount) {
  const colors = colorCount <= 2 ? 2 : 3;
  const scaled = clamp01(value) * (colors - 1);
  let index = Math.floor(scaled);
  const frac = scaled - index;
  if (frac >= clamp01(threshold)) index += 1;
  if (index > colors - 1) index = colors - 1;
  if (index < 0) index = 0;
  return index;
}

export function cssColor(channels) {
  const [r, g, b] = channels;
  const byte = (channel) => Math.round(clamp01(channel) * 255);
  return `rgb(${byte(r)} ${byte(g)} ${byte(b)})`;
}
