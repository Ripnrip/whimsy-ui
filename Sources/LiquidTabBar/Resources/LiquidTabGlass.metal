//  LiquidTabGlass.metal
//  Edge refraction for the liquid tab bar. Near the capsule rim the sample
//  is bent outward, so the photo behind the glass shifts and brightens.
//  `strength` is the configuration refraction, `progress` is a 0.44 s pulse.
//
//  Use with:
//    .distortionEffect(liquidTabRefract(size, strength, progress), maxSampleOffset: 18×18)
//    .colorEffect(liquidTabRim(size, strength, progress))
//  A gradient rim plus blur is the fallback when this is unavailable.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float capsuleSDF(float2 p, float2 size, float radius) {
    float2 halfSize = size * 0.5;
    float2 q = abs(p - halfSize) - (halfSize - float2(radius));
    return length(max(q, float2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
}

[[ stitchable ]] float2 liquidTabRefract(
    float2 position,
    float2 size,
    float strength,
    float progress
) {
    float radius = size.y * 0.5;
    float sdf = capsuleSDF(position, size, radius);
    float edge = 1.0 - smoothstep(-16.0, -1.5, sdf);
    if (edge <= 0.001) return position;
    float2 c = position - size * 0.5;
    float len = max(length(c), 0.001);
    float2 n = c / len;
    float pulse = 0.65 + 0.35 * clamp(progress, 0.0, 1.0);
    float bend = edge * clamp(strength, 0.0, 1.6) * 11.0 * pulse;
    return position + n * bend;
}

[[ stitchable ]] half4 liquidTabRim(
    float2 position,
    half4 color,
    float2 size,
    float strength,
    float progress
) {
    float radius = size.y * 0.5;
    float sdf = capsuleSDF(position, size, radius);
    float rim = smoothstep(-10.0, -1.2, sdf) * (1.0 - smoothstep(-0.4, 2.4, sdf));
    float spec = smoothstep(0.0, -18.0, sdf) * smoothstep(size.y, 0.0, position.y);
    float pulse = 0.7 + 0.3 * clamp(progress, 0.0, 1.0);
    half amount = half(rim * (0.35 + 0.55 * clamp(strength, 0.0, 1.6)) * pulse);
    half3 rgb = color.rgb + half3(amount) + half3(spec * 0.18);
    return half4(min(rgb, half3(1.0)), color.a);
}
