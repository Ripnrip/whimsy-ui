# 57 — HatchlingThemeMorph

Intended gallery component 57. The README count word on this branch is Fifty-six, main plus this component. Two sibling component PRs are in flight, and the counts get reconciled at merge.

## API

`HatchlingThemeMorph(themes:selection:)` is the control. `themes` defaults to `[HatchTheme].samples`: Ember, Frost, Storm and Gold. `selection` is a `Binding<Int>`. `seed` defaults to `0xE66` and lays out the shard ring and the blink phase.

`HatchTheme` is `name`, `background`, `accent` and `gem` (`crystal`, `droplet`, `spike`, `round`).

A second initializer takes a creature view. The egg, the word and the gems stay. The built-in hatchling is the default. `import HatchlingThemeMorph` re-exports `HatchlingThemeMorphCore`.

`HatchlingThemeMorphDemo()` is the gallery page. It opens on Ember.

`HatchlingThemeMorphCore` is the pure-Swift model. `HatchlingTuning` holds the shared numbers. `HatchlingMath` mixes colour in OKLab and in linear light, and it owns the sine polynomial the web port copies. `HatchlingModel` runs the wipe, the word slide, the squash spring, the tilt and Reduce Motion. `HatchlingReel` is the scripted reel the canvas port plays.

## Constants

The values live on `HatchlingTuning` and are copied in `webports/hatchling-core.mjs`. `Tests/HatchlingCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. The word sits at (195, 268), travels 390 points, and scales to the width minus an 18-point margin. The egg is centred at (195, 468), 288 × 336. The creature is centred at (195, 348).
- Wipe lasts 0.64 s. Squash spring k = 220, ζ = 0.32, kick 12, gain 0.22. Tilt spring k = 140, ζ = 0.62. Parallax gain 0.55. Drag clamps at ±64.
- Six shell shards and five gems, pushed out of the creature. Depth is 0.28…1. Far pieces sit at depth 0.65 and up.
- Frames clamp at 0.1 s. Springs substep at 1/240 s. Blink period 3.6 s. The reel is 6.4 s at 1/60 s: drag, release, Frost, Storm, Gold.

## Behaviour

A tab starts a wipe. The field wipes from the old background to the new one. The old word slides left and the new word slides in from the right. The creature's colour is an OKLab mix, and the squash spring kicks so it stretches and squashes while keeping its area. Gems dip toward nothing at the halfway mark and return in the new shape. A drag tilts the ring; a deeper shard moves further. Release springs the tilt home. The same seed replays the ring.

## Accessibility

VoiceOver sees one adjustable element, "Hatchling". The value is the theme name and its place, for example "Ember, 1 of 4". Swiping up or down changes the theme. Each theme name is an action. Reduce Motion crossfades the themes, keeps the words in place, skips the bounce and ignores the drag.

## Verification

Linux runs `HatchlingCoreTests` (14 tests) as part of `swift test` (1790 tests, Swift 6.4.2). A shorter theme list clamps the selection and keeps that index when the full list returns. The view writes the clamped index back to the binding. `node webports/hatchling-parity.mjs` checks the fixture (66 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/HatchlingSheen.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/hatchling-capture.mjs`) at 390×844, using the JS core for every sample.
