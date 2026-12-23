# 59 — LiquidPillars

Intended gallery component 59. Main had 58 components when this branch started. The README count word is fifty-nine. Counts are reconciled at merge.

## API

`LiquidPillarsView` draws the shared liquid-metal field through N pill apertures (default 7). Drag or tap injects a ripple. `LiquidPillarsConfiguration` (typealias `LiquidPillarsStyle`) is Sendable, Equatable and Codable. `.liquidPillarsStyle(_:)` cascades it. `LiquidPillarsSettingsPanel` edits the live look. `LiquidPillarsShowcase` is the gallery page.

`LiquidPillarsCore` is the pure-Swift model: `sampleField`, `DampedValue`, `pillarFrames(in:config:)`, `RippleField`, clamping and Codable.

## Constants

The values live on `LiquidPillarsTuning` and are copied in `webports/liquidpillars-core.mjs`. `Tests/LiquidPillarsCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Stage inset 24, top 248, height 420. Default spacing 10.
- Pillar count 3…9. Spacing 4…18. Wave speed 0…2.5. Viscosity 0.1…1. Specular 0.2…1. Iridescence 0…1. Ripple strength 0…1.5.
- Noise scale 0.009, warp 1.55, four octaves. Ripple speed 148 pt/s.

## Behaviour

The heightfield is domain-warped fbm plus radial ripples in scene space, so a wave crosses the gaps. Normals come from finite differences. Specular and Fresnel iridescence colour the active metallic palette. `DampedValue` eases live parameters. Reduce Motion `breathe` slows the clock; `still` freezes it.

## Accessibility

VoiceOver reads "Liquid metal pillars, Mercury palette, 7 pillars" with the hint "Double-tap to send a ripple." Send ripple is the action. Settings controls are labelled. The ambient glow is hidden.

## Verification

Linux runs `LiquidPillarsCoreTests` as part of `swift test`, and `node webports/liquidpillars-parity.mjs` (exact match). `swiftc -parse` of the view and the gallery file was run on Linux. The Metal file is excluded from the Linux build. No Apple build or device run was done. The SwiftUI code and `Resources/LiquidPillars.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port at 390×844.
