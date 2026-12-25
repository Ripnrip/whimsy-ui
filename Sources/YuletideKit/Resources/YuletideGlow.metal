//  YuletideGlow.metal
//  A warm glass sheen: a pine-night rim, a candle-gold kiss on the upper left,
//  and a little cranberry in the lower glass. `shine` is the highlight.
//
//  Use with:
//    .colorEffect(yuletideGlow(size, shine, glow))
//  The Canvas highlight is the fallback when this is unavailable.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 yuletideGlow(
    float2 position,
    half4 color,
    float2 size,
    float shine,
    float glow
) {
    float2 uv = position / max(size, float2(1.0));
    float2 c = uv - 0.5;
    float r = length(c) * 2.0;
    float rim = smoothstep(0.72, 0.92, r) * (1.0 - smoothstep(0.98, 1.16, r));
    float spec = smoothstep(0.24, 0.0, length(c - float2(-0.18, -0.26)));
    half3 gold = half3(0.95, 0.77, 0.42);
    half3 ice = half3(0.75, 0.89, 0.95);
    half3 rgb = color.rgb;
    rgb += ice * half(rim * 0.35 * shine);
    rgb += gold * half(spec * 0.55 * shine);
    rgb += gold * half(glow * 0.18);
    return half4(clamp(rgb, half3(0.0), half3(1.0)), color.a);
}
