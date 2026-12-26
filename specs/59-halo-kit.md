# 59 — HaloKit

Intended gallery number 59. Main has fifty-eight components, so the README count word on this branch is Fifty-nine. Sibling component pull requests may be open in parallel. Package, gallery, and README registrations are appended so those diffs can be union-merged. Counts are reconciled at merge.

## API

`HaloConfiguration` (also `HaloStyle`) is the shared value. It is `Sendable`, `Equatable` and `Codable`. `clamped()` pulls every field into range. `.haloStyle(_:)` writes it into the environment, and every control reads that.

Palettes: Spectrum, Aurora, Sunset, Ocean, Mono White, Candy, Ember, and a custom list of 2 to 8 colours. Also: start hue, hue shift per second, line width 0.5–4 pt, bloom radius, bloom opacity, halo length 0.1–1.0 (1.0 is a full ring), light count 1–4, rotation speed in revolutions per second (negative reverses), direction, curve (linear, ease in out, pulse, spring), idle and active intensity, saturation, background (OLED black, graphite, midnight), corner style, tilt-reactive hue, and the Reduce Motion pulse period.

`HaloStroke.pose` returns one arc per light: start angle, sweep, intensity, and colour stops. `HaloStroke.trackPose` parks a comet on a progress head. `HaloColor.sample` reads a palette at a position.

The nine controls are `GlowSwitch`, `GlowSearchField`, `GlowUploadBar`, `GlowSlider`, `HoloPassCard`, `GlowStepper`, `GlowRating`, `GlowSegmented` and `GlowFocusRing`. `HaloKitShowcase` is the 3×3 grid. `HaloSettingsPanel` edits the configuration live, with Randomize and Reset. `HoloPassCard` takes an art slot. `GlowFocusRing` takes a center slot. Rating and the segmented control take `onSelect`. The stepper takes `onChange`.

## Constants

The values live on `HaloTuning` and are copied in `webports/halokit-core.mjs`. `Tests/HaloKitCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Grid 3 × 3. Cell 110 × 214, control height 176. Origin margin 18, top 78.
- Surface #0A0A0C. Raised card #121216. Ink #F4F1EA.
- Default speed 0.25 rev/s, so the travelling pose repeats every 4 s when the hue shift is zero. Halo length 0.34. Line width 1.5 pt. Bloom radius 12.
- Reduce Motion pulses opacity over 2.4 s and draws the angle at rest.

## Behaviour

The light is an angular stroke, not a fill. A second, wider copy is the bloom. Active controls use `activeIntensity`. Idle controls use `idleIntensity`. Upload and the slider anchor the head of a comet to the top edge. Rating covers the filled fraction. The segmented window follows the selection. The focus timer shows 0:05 at rest, counts down, and at 5 s shows 0:00 with a check. The stepper will not step past its bounds. A drag on the pass card shifts the orb hue when tilt is on.

## Accessibility

VoiceOver: the switch is a toggle. The slider, stepper and rating are adjustable. The rating value is "3 of 5 stars". The timer reads the remaining seconds, then "Complete". The card combines its children. The halo is hidden. Reduce Motion holds the stroke still and pulses its opacity.

## Verification

Linux runs `HaloKitCoreTests` (22 tests) as part of `swift test` (1853 tests, Swift 6.4.2), and `node webports/halokit-parity.mjs` (45 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/HaloBloom.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/halokit-capture.mjs`) at 390×844, using the JS core for every sample.
