# 59 — YuletideKit

Intended gallery component 59. Main currently has 58 components, so the README count word on this branch is Fifty-nine. Open pull requests #29 MotionKit, #30 HaloKit and #31 LiquidPillars also claim 59. Package, gallery, and README registrations are appended so those diffs can be union-merged. Counts are reconciled at merge.

## API

Each piece stands alone.

`SnowGlobeCard(seed:)` is the glass dome. Drag shakes it.

`StringLightsBorder(cornerRadius:content:)` wraps a rounded rect in bulbs.

`OrnamentToggle(isOn:)` is the bauble. It is a toggle.

`GiftUnwrap(seed:onOpen:reveal:)` holds a content slot. The default reveal is "For you".

`AdventCalendar(now:onSelect:door:)` is the 24-door grid. `now` locks later doors. The default door content is a star.

`CandyCaneProgress(progress:)` fills from 0 to 1.

`TreeStarRating(rating:onSelect:)` is five stars.

`ChristmasCountdown(now:)` counts down to 25 December. A nil `now` uses the live clock.

`YuleLiquidPillars(palette:)` is seven windows over one field. Palettes are Cranberry & Gold, Evergreen Velvet and Frost Silver. This code lives in YuletideKit and does not import LiquidPillars.

`SnowfallLayer(seed:)` sits behind anything.

`YuletideConfiguration` (`YuletideStyle`) is Sendable, Equatable and Codable. `.yuletideStyle(_:)` cascades it. `YuletideSettingsPanel` edits it.

`YuletideKitShowcase` and `YuletideKitDemo()` are the gallery page.

`YuletideKitCore` is the pure-Swift model.

## Constants

The values live on `YuletideTuning` and are copied in `webports/yuletidekit-core.mjs`. `Tests/YuletideKitCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Pine night #0B1410. Cranberry #C8323C. Evergreen #1F6B45. Candle gold #F2C46B. Frost #F4F7F6. Ice #BFE3F2.
- Snow gravity 28. Globe radius 92, 42 flakes, gravity 118, drag 0.42.
- 18 bulbs. Ornament length 54, gravity 980, damping 1.15.
- Untie 0.72 s. Lid spring k = 140, ζ = 0.48.
- Advent 24 doors, 6 columns. Doors after the injected December day stay locked.
- Countdown uses Gregorian UTC. 25 December is Merry Christmas. 26 December rolls to the next year.
- Seven pillars, width 36, gap 10, height 220.
- Frames clamp at 0.1 s, substeps at 1/240 s.

## Behaviour

A seed replays the snow and the globe. A shake adds an impulse; drag and gravity settle the flakes. Twinkle patterns are periodic. The ornament is a damped pendulum. The gift moves wrapped → untying → open. Reduce Motion holds snow still, breathes the lights, skips the swing, and opens the gift without confetti.

## Accessibility

The ornament is a toggle. The rating is adjustable, "4 of 5 stars". The countdown reads the time remaining, or Merry Christmas. Advent doors read "Day 12, locked" or "Day 12, opened". The gift reads Wrapped, Untying or Open. Snow and lights are accessibilityHidden.

## Verification

Linux runs `YuletideKitCoreTests` (24 tests) as part of `swift test` (1855 tests, Swift 6.4.2), and `node webports/yuletidekit-parity.mjs` (19 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/YuletideGlow.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/yuletidekit-capture.mjs`) at 390×844.
