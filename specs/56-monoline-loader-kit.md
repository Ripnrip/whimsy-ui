# 56 — MonolineLoaderKit

Intended gallery number 56. Main has fifty-five components, so the README count word on this branch is Fifty-six. Two sibling component pull requests are open in parallel and claim the numbers around this one. Package, gallery, and README registrations are appended so those diffs can be union-merged. Counts are reconciled at merge.

## API

`MonolineLoader(style:tint:size:)` is one loop. `style` is `MonolineLoader.Style`, a typealias of `MonolineStyle`. The sixteen cases are cradle, orbit, polygon, equalizer, pendulum, star, cube, chase, helix, radar, comet, bounce, hourglass, breath, figure and spiral. `tint` defaults to warm white. `size` defaults to 44. Pass `time` to drive the clock, and `accessibilityLabel` when the word "Loading" is not the right name. Both are optional, so the short call keeps compiling.

`MonolineLoaderGrid(seed:styles:time:accessibilityLabel:)` is the 6×9 showcase. An empty `styles` list cycles every loop. `seed` defaults to `0x4D0A0E11` and offsets each cell.

`MonolineLoaderDemo()` is the gallery page.

`MonolineLoaderCore` is the pure-Swift model. `MonolineTuning` holds the shared numbers. `MonolineGeometry.geometry(style:t:reduceMotion:)` returns the strokes and dots. `wave(column:row:time:)` is the diagonal glow. `cells(time:seed:reduceMotion:styles:)` is the grid.

## Constants

The values live on `MonolineTuning` and are copied in `webports/loaderkit-core.mjs`. `Tests/MonolineLoaderCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Grid 6 × 9. Cell 46, gap 12. Origin (27, 167).
- Stroke 1.5 pt. Paper #0B0B0C. Warm white #F6F1E8. Coral #FF6A3D. Peach #F4B9A0.
- The wave takes 4 s. Its crest is 0.10 of the wrapped diagonal. Every style period divides 4, so the loop is seamless.
- Reduce Motion pulses opacity over 2 s, from 0.45 to 1, and draws the rest pose. The grid freezes each cell on its seeded pose and sets the wave to 0.
- Geometry is unit space, centre origin, y down, inside about 0.98 so the hairline stays in the cell.

## Behaviour

Each style is its own loop. The cradle lifts the left bead, then the right. The polygon eases from triangle to square to pentagon to hexagon and back. The cube yaws once per period. The wave peaks at cell (0, 0) when `t` is 0, then walks toward (5, 8). A non-finite time draws the rest pose.

## Accessibility

VoiceOver reads one loader as "Loading", with the style name as the value, and the updates frequently trait. The grid is one element, "Loading", value "6 by 9". Reduce Motion is a slow opacity pulse. There is no travel and no coral wave.

## Verification

Linux runs `MonolineLoaderCoreTests` (22 tests) as part of `swift test` (1798 tests, Swift 6.4.2), and `node webports/loaderkit-parity.mjs` (146 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/MonolineBloom.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/loaderkit-capture.mjs`) at 390×844, using the JS core for every sample.
