//  LiquidPillars.metal
//  Per-pixel liquid-metal field for the pillar apertures. `origin` is the
//  pillar's scene position so the same field continues across the gaps.
//  The Canvas grid is the fallback when this shader cannot load.
//
//  Use with:
//    .colorEffect(liquidPillarsField(size, origin, time, speed, viscosity,
//                                   sharpness, iridescence, rippleStrength,
//                                   palette, ripple0, ripple1, ripple2))

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float hash21(float2 p) {
    float3 p3 = fract(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

static float valueNoise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

static float fbm(float2 p) {
    float sum = 0.0;
    float amp = 0.5;
    float freq = 1.0;
    float norm = 0.0;
    for (int i = 0; i < 4; i++) {
        sum += amp * valueNoise(p * freq);
        norm += amp;
        amp *= 0.5;
        freq *= 2.0;
    }
    return sum / max(norm, 0.0001);
}

static float rippleAt(float2 p, float time, float4 ripple, float viscosity, float strength) {
    if (ripple.z < 0.0) return 0.0;
    float age = time - ripple.z;
    if (age < 0.0) return 0.0;
    float radius = length(p - ripple.xy);
    float front = radius - 148.0 * age;
    float width = 22.0 * (0.75 + 0.5 * viscosity);
    float envelope = exp(-(front * front) / (2.0 * width * width));
    float decay = exp(-age * (0.55 + viscosity * 1.7));
    return ripple.w * strength * envelope * decay * sin(front * 0.092);
}

static float fieldHeight(float2 p, float time, float speed, float viscosity, float strength, float4 r0, float4 r1, float4 r2) {
    float t = time * speed;
    float2 s = p * 0.009;
    float qx = fbm(s + float2(t * 0.31, t * 0.11));
    float qy = fbm(s + float2(5.2 + t * 0.17, 1.3 - t * 0.23));
    float rx = fbm(s + 1.55 * float2(qx, qy) + float2(1.7, 9.2));
    float ry = fbm(s + 1.55 * float2(qx, qy) + float2(8.3, 2.8));
    float h = fbm(s + 1.55 * float2(rx, ry) + float2(t * 0.08, -t * 0.05));
    h = (h - 0.5) * 2.0;
    h += rippleAt(p, time, r0, viscosity, strength);
    h += rippleAt(p, time, r1, viscosity, strength);
    h += rippleAt(p, time, r2, viscosity, strength);
    return h;
}

static float3 paletteStop(int palette, int index) {
    float3 mercury[5] = { float3(0.08, 0.09, 0.22), float3(0.70, 0.73, 0.80), float3(0.38, 0.30, 0.62), float3(0.74, 0.50, 0.24), float3(0.94, 0.95, 0.97) };
    float3 gold[5] = { float3(0.12, 0.12, 0.14), float3(0.70, 0.72, 0.76), float3(0.86, 0.68, 0.28), float3(0.96, 0.82, 0.42), float3(0.98, 0.96, 0.90) };
    float3 violet[5] = { float3(0.06, 0.05, 0.10), float3(0.18, 0.16, 0.38), float3(0.42, 0.24, 0.68), float3(0.62, 0.42, 0.86), float3(0.86, 0.78, 0.96) };
    float3 cobalt[5] = { float3(0.05, 0.10, 0.24), float3(0.12, 0.32, 0.72), float3(0.28, 0.58, 0.86), float3(0.62, 0.78, 0.92), float3(0.90, 0.94, 0.98) };
    float3 thermal[5] = { float3(0.08, 0.10, 0.28), float3(0.42, 0.12, 0.48), float3(0.86, 0.32, 0.18), float3(0.96, 0.68, 0.22), float3(0.98, 0.92, 0.70) };
    float3 pearl[5] = { float3(0.16, 0.16, 0.18), float3(0.72, 0.70, 0.68), float3(0.86, 0.78, 0.80), float3(0.92, 0.88, 0.90), float3(0.98, 0.97, 0.96) };
    int i = clamp(index, 0, 4);
    if (palette == 1) return gold[i];
    if (palette == 2) return violet[i];
    if (palette == 3) return cobalt[i];
    if (palette == 4) return thermal[i];
    if (palette == 5) return pearl[i];
    return mercury[i];
}

static float3 mixPalette(int palette, float t) {
    float u = clamp(t, 0.0, 1.0) * 4.0;
    int i = min(int(floor(u)), 3);
    float f = u - float(i);
    return mix(paletteStop(palette, i), paletteStop(palette, i + 1), f);
}

[[ stitchable ]] half4 liquidPillarsField(
    float2 position,
    half4 color,
    float2 size,
    float2 origin,
    float time,
    float speed,
    float viscosity,
    float sharpness,
    float iridescence,
    float rippleStrength,
    float palette,
    float4 ripple0,
    float4 ripple1,
    float4 ripple2
) {
    float2 p = origin + position;
    float eps = 1.6;
    float h = fieldHeight(p, time, speed, viscosity, rippleStrength, ripple0, ripple1, ripple2);
    float hL = fieldHeight(p + float2(-eps, 0.0), time, speed, viscosity, rippleStrength, ripple0, ripple1, ripple2);
    float hR = fieldHeight(p + float2(eps, 0.0), time, speed, viscosity, rippleStrength, ripple0, ripple1, ripple2);
    float hD = fieldHeight(p + float2(0.0, -eps), time, speed, viscosity, rippleStrength, ripple0, ripple1, ripple2);
    float hU = fieldHeight(p + float2(0.0, eps), time, speed, viscosity, rippleStrength, ripple0, ripple1, ripple2);
    float3 n = normalize(float3((hL - hR) * 11.0, (hD - hU) * 11.0, 1.0));
    float3 light = normalize(float3(-0.35, -0.55, 0.76));
    float3 halfV = normalize(light + float3(0.0, 0.0, 1.0));
    float ndoth = max(dot(n, halfV), 0.0);
    float shininess = 10.0 + sharpness * 86.0;
    float specular = clamp(0.72 * pow(ndoth, shininess) + 0.38 * pow(ndoth, max(4.0, shininess * 0.28)), 0.0, 1.0);
    int pal = int(palette + 0.5);
    float3 base = mixPalette(pal, 0.5 + 0.5 * h);
    float fresnel = pow(clamp(1.0 - n.z, 0.0, 1.0), 1.35);
    float iri = iridescence * (0.35 + 0.65 * fresnel);
    float3 shift = float3(
        clamp(base.b * 0.55 + paletteStop(pal, 3).r * 0.45, 0.0, 1.0),
        clamp(base.r * 0.35 + paletteStop(pal, 2).g * 0.65, 0.0, 1.0),
        clamp(base.g * 0.40 + paletteStop(pal, 1).b * 0.60, 0.0, 1.0)
    );
    float3 rgb = mix(base, shift, iri);
    float boost = specular * (0.45 + 0.55 * sharpness);
    rgb = clamp(rgb + float3(boost * 0.92, boost * 0.94, boost * 0.98), 0.0, 1.0);
    float2 uv = position / max(size, float2(1.0));
    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    rgb *= 0.92 + 0.08 * smoothstep(0.0, 0.12, edge);
    return half4(half3(rgb), color.a);
}
