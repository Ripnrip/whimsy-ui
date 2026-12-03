//  MonolineBloom.metal
//  Spreads the hairline a few pixels and warms the spill with peach and coral.
//  `amount` is the cell's wave, 0 off the crest and 1 when the diagonal glow is on it.
//
//  Use with:
//    .layerEffect(monolineBloom(size, amount), maxSampleOffset: ...)
//  A blurred copy of the same canvas is the fallback when this cannot load.

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

[[ stitchable ]] half4 monolineBloom(
    float2 position,
    SwiftUI::Layer layer,
    float2 size,
    float amount
) {
    half4 base = layer.sample(position);
    float wave = clamp(amount, 0.0, 1.0);
    float reach = 1.4 + 5.5 * wave;
    half3 acc = half3(0.0);
    float wsum = 0.0;
    for (int j = -2; j <= 2; j++) {
        for (int i = -2; i <= 2; i++) {
            float w = exp(-float(i * i + j * j) / 3.0);
            acc += layer.sample(position + float2(float(i), float(j)) * reach).rgb * w;
            wsum += w;
        }
    }
    half3 glow = acc / half(max(wsum, 0.001));
    half3 peach = half3(0.957, 0.725, 0.627);
    half3 coral = half3(1.0, 0.416, 0.239);
    half3 tint = mix(peach, coral, half(wave));
    half lift = half(0.22 + 0.78 * wave);
    half3 rgb = base.rgb + tint * glow * lift * 0.55;
    return half4(min(rgb, half3(1.0)), base.a);
}
