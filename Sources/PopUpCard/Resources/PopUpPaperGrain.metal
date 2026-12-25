#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 popUpPaperGrain(float2 position, half4 color, float amount) {
    float n = fract(sin(dot(floor(position * 0.85), float2(12.9898, 78.233))) * 43758.5453);
    float grain = (n - 0.5) * 0.08 * amount;
    half3 rgb = color.rgb + half3(grain);
    return half4(clamp(rgb, half3(0.0), half3(1.0)), color.a);
}
