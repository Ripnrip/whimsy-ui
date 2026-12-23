//  LiquidPillars.metal
//  Extra specular sheen over the Canvas liquid-metal field. `time` is the
//  shared field clock, `sharpness` is specularSharpness, and `ripple` is the
//  live ripple energy. The Canvas field is the fallback when this cannot load.
//
//  Use with:
//    .colorEffect(liquidPillarsSheen(size, time, sharpness, ripple))

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 liquidPillarsSheen(
    float2 position,
    half4 color,
    float2 size,
    float time,
    float sharpness,
    float ripple
) {
    float2 uv = position / max(size, float2(1.0));
    float band = 0.5 + 0.5 * sin((uv.x * 7.4 + uv.y * 2.1) - time * 1.35);
    float ridge = pow(clamp(band, 0.0, 1.0), 6.0 + sharpness * 18.0);
    float pulse = 0.55 + 0.45 * clamp(ripple, 0.0, 1.0);
    half amount = half(ridge * pulse * (0.10 + 0.16 * clamp(sharpness, 0.0, 1.0)));
    half3 rgb = color.rgb + half3(amount);
    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    rgb *= half(0.92 + 0.08 * smoothstep(0.0, 0.12, edge));
    return half4(clamp(rgb, half3(0.0), half3(1.0)), color.a);
}
