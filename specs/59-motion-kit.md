# 59 — MotionKit

Intended gallery number 59. Main has fifty-eight components, so the README count word on this branch is Fifty-nine. A sibling HaloKit pull request may land first and claim the number around this one. Package, gallery, and README registrations are appended so those diffs can be union-merged. Counts are reconciled at merge.

## API

`MotionKitShowcase()` is the gallery page: ten numbered sections and a `MotionSettingsPanel`.

`MotionSettings` carries the spring preset (snappy, smooth, bouncy, custom), custom response and damping, a speed multiplier, a stagger amount and light or dark. `.motionKitStyle(_:)` writes that value into the environment. Primitives read it.

`MorphingDialog(isPresented:title:subtitle:accessibilityLabel:onDismiss:art:detail:)` morphs a card into a sheet. The default art is `LampArt` and the default copy is `LampDetail`, catalog title EB27, subtitle Desk lamp. The picture is drawn. There is no photograph and no brand mark.

`TextEffect(_:unit:preset:trigger:accessibilityLabel:)` reveals by character or word. Presets are fade, blur, slide, scale and fadeInBlur.

`TextShimmer(_:speed:spread:highlight:base:trigger:accessibilityLabel:)` sweeps a highlight.

`TextScramble(text:seed:steps:trigger:)` resolves to the target. `TextMorph(from:to:trigger:)` glides shared graphemes.

`AnimatedNumber(value:format:fractionDigits:)` rolls digits. `SlidingNumber` is the same view. Formats are decimal, currency and percent.

`MotionDock(items:onSelect:icon:)` magnifies by pointer distance. The default icon is the item's SF Symbol. `onSelect` fires when an item is tapped.

`BorderTrail` walks a light around a rounded rectangle. `GlowEffect(mode:)` sits behind a card. Modes are rotate, pulse, breathe, colorShift and static (`GlowMode.steady`).

`.magnetic(radius:strength:maxPull:)` and `.tilt(maxDegrees:spotlight:)` follow a drag and spring back.

`.progressiveBlur(_:maxRadius:)` frosts an edge from `MotionBlur.stops`. `InfiniteSlider` is the marquee.

`TransitionPanel(selection:titles:onSelect:content:)` crossfades steps. `MotionDisclosure(title:isExpanded:content:)` springs its height.

`MotionKitCore` is the pure-Swift model. `MotionKitTuning` holds the shared numbers.

## Constants

The values live on `MotionKitTuning` and are copied in `webports/motionkit-core.mjs`. `Tests/MotionKitCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844.
- Springs: snappy response 0.32 damping 0.86, smooth 0.55 / 1.0, bouncy 0.50 / 0.55. Integration substep 1/240 s, frame clamp 0.1 s.
- Dock peak scale 1.72, influence 140 pt.
- Trail box 280 × 72, corner 22, lap 2.4 s. Travel starts at the left of the top edge and runs clockwise.
- Magnetic radius 120, strength 0.35, max pull 28. Tilt clamps at ±12°.
- Dialog dismiss distance 120 pt or velocity 900 pt/s.
- Scramble alphabet `A–Z` and `0–9`. Seed `0x4D0710A7C0FEE111`.
- Marquee speed 48 pt/s, distance 520, hover factor 0.22.

## Behaviour

Smooth damping, released from rest, stays at or under the target. Bouncy damping passes it. A non-finite spring step is ignored. Stagger delays increase with index. Grapheme splits keep a combining accent and a family emoji whole. Scramble's last frame is the target, and a seed repeats. The morph diff keeps shared letters, drops the rest and adds the new ones. 99 → 100 is three columns, a blank rolling into 1 and both 9s rolling into 0. Negatives keep a sign column. The dock scale peaks at the pointer, is symmetric, and is 1 outside the influence. A border position repeats every perimeter. Magnetic offset is 0 at the center and outside the radius, and never longer than the max pull. Marquee offset wraps into `[0, distance)`. The dialog runs collapsed → expanding → expanded → dismissing → collapsed. A short drag springs back.

## Accessibility

VoiceOver reads animated text as its final string, a number as its value, the dialog as a modal (focus moves to Close and returns to the card), and each dock item as a button. Trails and glows are hidden. Reduce Motion crossfades or shows the final state: no scramble, no digit roll, no dock magnification, no magnetic pull, no tilt.

## Verification

Linux runs `MotionKitCoreTests` (21 tests) as part of `swift test` (1852 tests, Swift 6.4.2). `node webports/motionkit-parity.mjs` checks the fixture (exact match). `swiftc -parse` of the views and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. There is no Metal file. No Apple build or device run was done for this component. The SwiftUI code needs an Xcode build and a device check. The GIF and the contact sheet are the web port (`webports/motionkit-capture.mjs`) at 390×844, using the JS core for every sample.
