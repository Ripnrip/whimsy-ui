#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 craneStoneGrain(float2 position, half4 color, float2 size, float time) {
    float2 uv = position / max(size, float2(1.0));
    float n = fract(sin(dot(floor(uv * float2(96.0, 128.0)), float2(12.9898, 78.233))) * 43758.5453);
    float grain = (n - 0.5) * 0.07;
    half3 rgb = color.rgb + half3(grain);
    float edge = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
    rgb *= half(0.9 + 0.1 * smoothstep(0.0, 0.18, edge));
    return half4(clamp(rgb, half3(0.0), half3(1.0)), color.a);
}
