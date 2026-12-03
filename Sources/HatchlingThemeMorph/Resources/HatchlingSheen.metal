//  HatchlingSheen.metal
//  A soft kiss of light on the eggshell. `tiltX` and `tiltY` slide it with the
//  parallax drag. The Canvas highlight is the fallback when this is unavailable.
//
//  Use with:
//    .colorEffect(hatchlingSheen(size, tiltX, tiltY))

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 hatchlingSheen(
    float2 position,
    half4 color,
    float2 size,
    float tiltX,
    float tiltY
) {
    float2 uv = position / max(size, float2(1.0));
    float2 spot = float2(0.36 + clamp(tiltX, -64.0, 64.0) * 0.0016,
                          0.30 + clamp(tiltY, -64.0, 64.0) * 0.0016);
    float spec = smoothstep(0.46, 0.0, length(uv - spot));
    float rim = smoothstep(0.72, 0.98, length((uv - 0.5) * float2(1.0, 0.86)));
    half3 rgb = color.rgb;
    rgb += half3(1.0, 0.98, 0.94) * half(spec * 0.34);
    rgb = mix(rgb, rgb * 0.86, half(rim * 0.45));
    return half4(min(rgb, half3(1.0)), color.a);
}
