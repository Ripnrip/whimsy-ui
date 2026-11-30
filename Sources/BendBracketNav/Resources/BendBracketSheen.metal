//  BendBracketSheen.metal
//  A cool lift on the bracket. `center` and `halfWidth` are the bulge, in the
//  view's points. The stroke is already the line, so this only brightens the
//  pixels that sit on the flat of the curve.
//
//  Use with:
//    .colorEffect(bendBracketSheen(size, center, halfWidth, reach))
//  The Canvas bloom is the fallback when this is unavailable.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 bendBracketSheen(
    float2 position,
    half4 color,
    float2 size,
    float center,
    float halfWidth,
    float reach
) {
    float span = max(halfWidth, 1.0);
    float along = 1.0 - smoothstep(0.15, 1.0, abs(position.y - center) / span);
    float gloss = smoothstep(0.0, 0.35, position.x / max(size.x, 1.0));
    half lift = half(along * (0.18 + 0.22 * gloss) * clamp(reach / 18.0, 0.4, 1.2));
    half3 ink = half3(0.62, 0.78, 1.0);
    half3 rgb = color.rgb + ink * lift;
    return half4(min(rgb, half3(1.0)), color.a);
}
