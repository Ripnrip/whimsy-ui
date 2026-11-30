//  ComicPowHalftone.metal
//  Halftone dots across the button fill. `spacing` and `radius` are in points.
//  The Canvas dot grid is the fallback when this stitchable is unavailable.
//
//  Use with:
//    .colorEffect(comicPowHalftone(spacing, radius))

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 comicPowHalftone(
    float2 position,
    half4 color,
    float spacing,
    float radius
) {
    float gap = max(spacing, 1.0);
    float2 cell = fmod(position, gap);
    float d = length(cell - gap * 0.5);
    float dot = 1.0 - smoothstep(radius * 0.62, radius, d);
    half3 ink = half3(0.55, 0.07, 0.06);
    half3 rgb = mix(color.rgb, ink, half(dot) * 0.88);
    return half4(rgb, color.a);
}
