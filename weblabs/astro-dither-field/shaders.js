// Fullscreen passes for the WebGL2 stable-fluids field.
// Simulation UV is OpenGL y-up. The renderer flips pointer y on the way in.
// Bayer bits match bayerValue() in dither.js for an 8×8 matrix.

export const VERT = `#version 300 es
const vec2 POS[3] = vec2[3](vec2(-1.0, -1.0), vec2(3.0, -1.0), vec2(-1.0, 3.0));
void main() {
  gl_Position = vec4(POS[gl_VertexID], 0.0, 1.0);
}
`;

export const SPLAT = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uField;
uniform vec2 uSimSize;
uniform vec4 uPosRad[16];
uniform vec4 uValue[16];
uniform int uCount;
uniform int uMode;
out vec4 fragColor;
void main() {
  vec2 uv = gl_FragCoord.xy / uSimSize;
  vec2 acc = texture(uField, uv).xy;
  vec2 cell = gl_FragCoord.xy - 0.5;
  float shortSide = min(uSimSize.x, uSimSize.y);
  for (int i = 0; i < 16; i++) {
    if (i >= uCount) break;
    vec2 center = uPosRad[i].xy * (uSimSize - 1.0);
    float rad = max(uPosRad[i].z * shortSide, 0.75);
    vec2 d = cell - center;
    float w = exp(-dot(d, d) / (rad * rad));
    acc += (uMode == 0 ? uValue[i].xy : uValue[i].zw) * w;
  }
  fragColor = vec4(acc, 0.0, 1.0);
}
`;

export const ADVECT = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uSrc;
uniform sampler2D uVel;
uniform vec2 uSimSize;
uniform float uDt;
uniform float uDecay;
uniform float uMaxAbs;
uniform float uNonNegative;
out vec4 fragColor;

vec2 bilinear(sampler2D tex, vec2 cell) {
  vec2 p = clamp(cell, vec2(0.0), uSimSize - 1.0);
  vec2 ip = floor(p);
  vec2 f = p - ip;
  vec2 texel = 1.0 / uSimSize;
  vec2 base = (ip + 0.5) * texel;
  vec2 c00 = texture(tex, base).xy;
  vec2 c10 = texture(tex, base + vec2(texel.x, 0.0)).xy;
  vec2 c01 = texture(tex, base + vec2(0.0, texel.y)).xy;
  vec2 c11 = texture(tex, base + vec2(texel.x, texel.y)).xy;
  return mix(mix(c00, c10, f.x), mix(c01, c11, f.x), f.y);
}

void main() {
  vec2 cell = gl_FragCoord.xy - 0.5;
  vec2 vel = texture(uVel, gl_FragCoord.xy / uSimSize).xy;
  vec2 value = bilinear(uSrc, cell - vel * uDt) * uDecay;
  if (uNonNegative > 0.5) value = clamp(value, vec2(0.0), vec2(uMaxAbs));
  else value = clamp(value, vec2(-uMaxAbs), vec2(uMaxAbs));
  fragColor = vec4(value, 0.0, 1.0);
}
`;

export const DIVERGENCE = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uVel;
uniform vec2 uSimSize;
out vec4 fragColor;
void main() {
  vec2 uv = gl_FragCoord.xy / uSimSize;
  vec2 t = 1.0 / uSimSize;
  float uL = texture(uVel, uv - vec2(t.x, 0.0)).x;
  float uR = texture(uVel, uv + vec2(t.x, 0.0)).x;
  float vB = texture(uVel, uv - vec2(0.0, t.y)).y;
  float vT = texture(uVel, uv + vec2(0.0, t.y)).y;
  fragColor = vec4(0.5 * (uR - uL + vT - vB), 0.0, 0.0, 1.0);
}
`;

export const JACOBI = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uPressure;
uniform sampler2D uDiv;
uniform vec2 uSimSize;
out vec4 fragColor;
void main() {
  vec2 uv = gl_FragCoord.xy / uSimSize;
  vec2 t = 1.0 / uSimSize;
  float L = texture(uPressure, uv - vec2(t.x, 0.0)).x;
  float R = texture(uPressure, uv + vec2(t.x, 0.0)).x;
  float B = texture(uPressure, uv - vec2(0.0, t.y)).x;
  float T = texture(uPressure, uv + vec2(0.0, t.y)).x;
  float div = texture(uDiv, uv).x;
  fragColor = vec4((L + R + B + T - div) * 0.25, 0.0, 0.0, 1.0);
}
`;

export const GRADIENT = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uVel;
uniform sampler2D uPressure;
uniform vec2 uSimSize;
out vec4 fragColor;
void main() {
  vec2 uv = gl_FragCoord.xy / uSimSize;
  vec2 t = 1.0 / uSimSize;
  float L = texture(uPressure, uv - vec2(t.x, 0.0)).x;
  float R = texture(uPressure, uv + vec2(t.x, 0.0)).x;
  float B = texture(uPressure, uv - vec2(0.0, t.y)).x;
  float T = texture(uPressure, uv + vec2(0.0, t.y)).x;
  vec2 vel = texture(uVel, uv).xy - 0.5 * vec2(R - L, T - B);
  float edge = smoothstep(0.0, 0.02, uv.x) * smoothstep(0.0, 0.02, uv.y)
    * smoothstep(0.0, 0.02, 1.0 - uv.x) * smoothstep(0.0, 0.02, 1.0 - uv.y);
  vel = clamp(vel * edge, vec2(-180.0), vec2(180.0));
  fragColor = vec4(vel, 0.0, 1.0);
}
`;

export const VORTICITY = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uVel;
uniform vec2 uSimSize;
uniform float uDt;
uniform float uConfinement;
out vec4 fragColor;

float curlAt(vec2 uv) {
  vec2 t = 1.0 / uSimSize;
  float vL = texture(uVel, uv - vec2(t.x, 0.0)).y;
  float vR = texture(uVel, uv + vec2(t.x, 0.0)).y;
  float uB = texture(uVel, uv - vec2(0.0, t.y)).x;
  float uT = texture(uVel, uv + vec2(0.0, t.y)).x;
  return 0.5 * ((vR - vL) - (uT - uB));
}

void main() {
  vec2 uv = gl_FragCoord.xy / uSimSize;
  vec2 t = 1.0 / uSimSize;
  float c = curlAt(uv);
  vec2 eta = 0.5 * vec2(
    abs(curlAt(uv + vec2(t.x, 0.0))) - abs(curlAt(uv - vec2(t.x, 0.0))),
    abs(curlAt(uv + vec2(0.0, t.y))) - abs(curlAt(uv - vec2(0.0, t.y)))
  );
  float mag = length(eta) + 1e-5;
  vec2 vel = texture(uVel, uv).xy + uConfinement * uDt * vec2(eta.y, -eta.x) * c / mag;
  fragColor = vec4(clamp(vel, vec2(-180.0), vec2(180.0)), 0.0, 1.0);
}
`;

export const DISPLAY = `#version 300 es
precision highp float;
precision highp sampler2D;
uniform sampler2D uDye;
uniform vec2 uViewSize;
uniform vec2 uSimSize;
uniform vec3 uPalette[3];
uniform float uColorCount;
uniform float uGlitch;
uniform float uTime;
uniform float uGain;
uniform float uScan;
out vec4 fragColor;

int bayerValue(int x, int y) {
  int v = 0;
  int xc = x & 7;
  int yc = y & 7;
  int size = 8;
  int mult = 1;
  while (size > 1) {
    size >>= 1;
    int xb = xc >= size ? 1 : 0;
    int yb = yc >= size ? 1 : 0;
    int code = yb == 0 ? (xb == 0 ? 0 : 2) : (xb == 0 ? 3 : 1);
    v += code * mult;
    mult *= 4;
    xc -= xb * size;
    yc -= yb * size;
  }
  return v;
}

float hash11(float p) {
  p = fract(p * 0.1031);
  p *= p + 33.33;
  p *= p + p;
  return fract(p);
}

vec2 bilinear(vec2 cell) {
  vec2 p = clamp(cell, vec2(0.0), uSimSize - 1.0);
  vec2 ip = floor(p);
  vec2 f = p - ip;
  vec2 texel = 1.0 / uSimSize;
  vec2 base = (ip + 0.5) * texel;
  vec2 c00 = texture(uDye, base).xy;
  vec2 c10 = texture(uDye, base + vec2(texel.x, 0.0)).xy;
  vec2 c01 = texture(uDye, base + vec2(0.0, texel.y)).xy;
  vec2 c11 = texture(uDye, base + vec2(texel.x, texel.y)).xy;
  return mix(mix(c00, c10, f.x), mix(c01, c11, f.x), f.y);
}

float tonemap(float e) {
  e = max(e, 0.0) * uGain;
  return e / (1.0 + e);
}

void main() {
  vec2 cell = gl_FragCoord.xy - 0.5;
  vec2 uv = gl_FragCoord.xy / uViewSize;
  if (uGlitch > 0.001) {
    float band = floor(gl_FragCoord.y / 18.0);
    float tick = floor(uTime * 6.0);
    float h = hash11(band * 0.73 + tick * 1.7);
    if (h > 0.92) {
      float shift = (hash11(band * 4.2 + tick) - 0.5) * 22.0 * uGlitch;
      cell.x += shift;
      float tear = hash11(band + tick * 2.1);
      if (tear > 0.7) cell.y += (tear - 0.5) * 6.0 * uGlitch;
    }
  }
  vec2 dyeCell = cell * (uSimSize / uViewSize);
  vec2 dye = bilinear(dyeCell);
  int x = int(gl_FragCoord.x);
  int y = int(gl_FragCoord.y);
  float thresh = (float(bayerValue(x, y)) + 0.5) / 64.0;
  vec3 col = uPalette[0];
  if (uColorCount < 2.5) {
    if (tonemap(dye.x + dye.y) >= thresh) col = uPalette[1];
  } else {
    bool rOn = tonemap(dye.x) >= thresh;
    bool gOn = tonemap(dye.y) >= thresh;
    if (rOn && gOn) {
      float share = dye.y / (dye.x + dye.y + 1e-4);
      float mixT = (float(bayerValue(x + 3, y + 5)) + 0.5) / 64.0;
      col = share >= mixT ? uPalette[2] : uPalette[1];
    } else if (rOn) col = uPalette[1];
    else if (gOn) col = uPalette[2];
  }
  if (uScan > 0.5 && (y - 3 * (y / 3)) == 2) col = uPalette[0];
  fragColor = vec4(col, 1.0);
}
`;
