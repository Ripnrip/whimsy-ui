//  GiftCoinGlass.metal
//  A glass capsule: a cool rim, a specular kiss on the upper left, and a little
//  gold in the rim once coins are stacked. `fill` is the seated fraction,
//  `seal` is how far the caps have twisted shut, and `sheen` is the highlight.
//
//  Use with:
//    .colorEffect(giftCoinGlass(size, fill, seal, sheen))
//  The Canvas highlight is the fallback when this is unavailable.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 giftCoinGlass(
    float2 position,
    half4 color,
    float2 size,
    float fill,
    float seal,
    float sheen
) {
    float2 uv = position / max(size, float2(1.0));
    float2 c = uv - 0.5;
    float2 stretched = float2(c.x, c.y * 0.72);
    float r = length(stretched) * 2.0;
    float rim = smoothstep(0.70, 0.90, r) * (1.0 - smoothstep(0.98, 1.14, r));
    float spec = smoothstep(0.22, 0.0, length(c - float2(-0.16, -0.28)));
    float inner = smoothstep(0.34, 0.02, length(c - float2(0.12, 0.18))) * 0.35;
    half3 glass = half3(0.72, 0.84, 0.94);
    half3 gold = half3(1.0, 0.84, 0.42);
    half amount = half(rim * (0.28 + 0.55 * clamp(sheen, 0.0, 1.0)));
    half3 rgb = color.rgb;
    rgb += glass * (amount + half(spec * 0.34));
    rgb += glass * half(inner);
    rgb += gold * half(rim * clamp(fill, 0.0, 1.0) * 0.22);
    float lid = smoothstep(0.15, 0.9, seal);
    rgb = mix(rgb, rgb + glass * 0.16, half(lid));
    return half4(min(rgb, half3(1.0)), color.a);
}
