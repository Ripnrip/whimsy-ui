//  HaloBloom.metal
//  Spreads the travelling edge light and keeps the colour of the stroke.
//  `radius` is the bloom radius in points. `amount` is the halo opacity, 0 when idle.
//
//  Use with:
//    .layerEffect(haloBloom(size, radius, amount), maxSampleOffset: ...)
//  A blurred copy of the same stroke is the fallback when this cannot load.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 haloBloom(
    float2 position,
    SwiftUI::Layer layer,
    float2 size,
    float radius,
    float amount
) {
    half4 base = layer.sample(position);
    float reach = clamp(radius, 0.0, 36.0);
    float gain = clamp(amount, 0.0, 1.0);
    if (reach < 0.5 || gain < 0.001) { return base; }
    half3 acc = half3(0.0);
    float wsum = 0.0;
    for (int j = -2; j <= 2; j++) {
        for (int i = -2; i <= 2; i++) {
            float w = exp(-float(i * i + j * j) / 3.0);
            acc += layer.sample(position + float2(float(i), float(j)) * reach * 0.35).rgb * w;
            wsum += w;
        }
    }
    half3 glow = acc / half(max(wsum, 0.001));
    half3 rgb = base.rgb + glow * half(gain);
    return half4(min(rgb, half3(1.0)), max(base.a, half(gain) * glow.r));
}
