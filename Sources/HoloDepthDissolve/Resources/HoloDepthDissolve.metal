//  HoloDepthDissolve.metal
//  Curl-noise displacement and an oil-slick thin film. Near depth (the centre of
//  the procedural bowl) lifts first. Progress 0 and 1 are the photograph.
//  Progress 0.5 is the fluid peak. The CPU reference in HoloDepthMath is the
//  tested field; this shader repeats that recipe in float.
//
//  Use with:
//    .distortionEffect(holoDepthWarp(size, progress, time, seed), maxSampleOffset: ...)
//    .colorEffect(holoDepthFilm(size, progress, time, seed, role))
//  role 0 is collage A (and the film), role 1 is collage B, role 2 is a single view
//  that reforms into itself. The blur and hue crossfade is the fallback.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

constant float kRadialInner = 0.08;
constant float kRadialOuter = 0.62;
constant float kRadialWeight = 0.72;
constant float kNoiseWeight = 0.28;
constant float kNoiseFrequency = 3.4;
constant float kFarHalf = 0.20;
constant float kNearHalf = 0.50;
constant float kCurlFrequency = 2.6;
constant float kCurlEpsilon = 0.02;
constant float kFlowX = 0.17;
constant float kFlowY = 0.09;
constant float kMaxShift = 0.075;
constant float kDepthShift = 0.035;
constant float kLift = 0.028;
constant float kSpin = 0.045;
constant float kDrift = 0.012;
constant float kFilmPeak = 0.86;
constant float kFilmScroll = 0.23;
constant float kFilmFrequency = 2.3;
constant float kMixCenter = 0.50;
constant float kMixHalf = 0.09;
constant float kMixDepth = 0.07;

static float holoHash(int ix, int iy, int seed) {
    int n = ix * 374761393;
    n += iy * 668265263;
    n += seed * 1442695041;
    n = (n ^ (n >> 13)) * 1274126177;
    n = n ^ (n >> 16);
    return float(n & 0x00ffffff) * (1.0 / 16777215.0);
}

static float holoFade(float t) {
    return t * t * (3.0 - 2.0 * t);
}

static float holoNoise(float x, float y, int seed) {
    int x0 = int(floor(x));
    int y0 = int(floor(y));
    float fx = x - float(x0);
    float fy = y - float(y0);
    float sx = holoFade(fx);
    float sy = holoFade(fy);
    float v00 = holoHash(x0, y0, seed);
    float v10 = holoHash(x0 + 1, y0, seed);
    float v01 = holoHash(x0, y0 + 1, seed);
    float v11 = holoHash(x0 + 1, y0 + 1, seed);
    float a = mix(v00, v10, sx);
    float b = mix(v01, v11, sx);
    return mix(a, b, sy);
}

static float holoSmooth(float a, float b, float x) {
    float t = saturate((x - a) / max(b - a, 1e-5));
    return t * t * (3.0 - 2.0 * t);
}

static float holoDepth(float2 uv, int seed) {
    float2 d = uv - 0.5;
    float radius = length(d);
    float radial = 1.0 - holoSmooth(kRadialInner, kRadialOuter, radius);
    float n = holoNoise(uv.x * kNoiseFrequency, uv.y * kNoiseFrequency, seed);
    return saturate(radial * kRadialWeight + n * kNoiseWeight);
}

static float holoFluid(float progress, float depth) {
    float halfWidth = mix(kFarHalf, kNearHalf, saturate(depth));
    float raw = 1.0 - abs(progress - 0.5) / max(halfWidth, 1e-5);
    return holoSmooth(0.0, 1.0, saturate(raw));
}

static float holoSource(float progress, float depth) {
    float center = kMixCenter - kMixDepth * (depth - 0.5) * 2.0;
    return holoSmooth(center - kMixHalf, center + kMixHalf, progress);
}

static float2 holoOffset(float2 uv, float progress, float time, int seed) {
    float depth = holoDepth(uv, seed);
    float fluid = holoFluid(progress, depth);
    if (fluid <= 0.0) return float2(0.0);
    float x = uv.x * kCurlFrequency + time * kFlowX;
    float y = uv.y * kCurlFrequency - time * kFlowY;
    float e = kCurlEpsilon;
    float dx = (holoNoise(x + e, y, seed) - holoNoise(x - e, y, seed)) / (2.0 * e);
    float dy = (holoNoise(x, y + e, seed) - holoNoise(x, y - e, seed)) / (2.0 * e);
    float2 curl = float2(dy, -dx);
    float mag = length(curl);
    if (mag > 1.0) curl /= mag;
    float amp = fluid * (kMaxShift + depth * kDepthShift);
    float2 shift = curl * amp;
    float2 fromCenter = uv - 0.5;
    float reach = length(fromCenter);
    if (reach > 1e-4) shift += (fromCenter / reach) * (kLift * fluid * depth);
    float spin = kSpin * fluid;
    shift += float2(-(uv.y - 0.5) * spin, (uv.x - 0.5) * spin);
    shift += float2(kDrift * fluid, kDrift * 0.35 * fluid);
    return shift;
}

static float3 holoFilm(float2 uv, float depth, float progress, float time, int seed) {
    int filmSeed = seed + 17;
    float n = holoNoise(
        uv.x * kFilmFrequency + time * kFilmScroll,
        uv.y * kFilmFrequency - time * (kFilmScroll * 0.8),
        filmSeed
    );
    float phase = n * 6.2831853 + depth * 2.2 + progress * 1.15 + time * 0.65;
    float3 rgb = float3(
        saturate(0.46 + 0.42 * cos(phase)),
        saturate(0.40 + 0.36 * cos(phase + 2.15)),
        saturate(0.52 + 0.40 * cos(phase + 4.05))
    );
    return rgb;
}

[[ stitchable ]] float2 holoDepthWarp(
    float2 position,
    float2 size,
    float progress,
    float time,
    float seed
) {
    float2 safe = max(size, float2(1.0));
    float2 uv = saturate(position / safe);
    float2 shift = holoOffset(uv, saturate(progress), time, int(seed));
    return position - shift * safe;
}

[[ stitchable ]] half4 holoDepthFilm(
    float2 position,
    half4 color,
    float2 size,
    float progress,
    float time,
    float seed,
    float role
) {
    float2 safe = max(size, float2(1.0));
    float2 uv = saturate(position / safe);
    float p = saturate(progress);
    int cell = int(seed);
    float depth = holoDepth(uv, cell);
    float fluid = holoFluid(p, depth);
    float filmMix = fluid * kFilmPeak;
    float sourceB = holoSource(p, depth);
    float keep;
    if (role > 1.5) {
        keep = 1.0 - filmMix;
    } else if (role > 0.5) {
        keep = (1.0 - filmMix) * sourceB;
    } else {
        keep = (1.0 - filmMix) * (1.0 - sourceB);
    }
    half3 rgb = color.rgb * half(keep);
    half alpha = color.a * half(keep);
    if (role < 0.5 || role > 1.5) {
        float3 film = holoFilm(uv, depth, p, time, cell);
        half cover = half(filmMix) * color.a;
        rgb += half3(film) * cover;
        alpha += cover;
    }
    return half4(min(rgb, half3(alpha)), alpha);
}
