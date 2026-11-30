# 54 — BendBracketNav

Intended gallery number 54. Main has the fifty-one merged components through LiquidRepDial. This branch adds one, so the README count word is Fifty-two. Package, gallery, and README registrations are appended so a parallel diff can be union-merged. Parallel component PRs sit between 51 and 54; the counts are reconciled at merge.

## API

`BendBracketNav(items:selection:seed:onUserSelect:)` is the control. `items` is the section titles. `selection` is an `Int` binding. `seed` defaults to 54 and only changes the travelling shimmer. `onUserSelect` fires when a tap or an accessibility action changes the row. A change that arrives through the binding, such as a scroll, does not call it back.

`BendBracketNavDemo()` is the gallery page. It places the nav in the margin of a scrolling field book. Tapping a title scrolls to that section. Scrolling the article writes `selection` when a section top passes the anchor.

`BendBracketCore` is the pure-Swift model. `BendBracketTuning` holds the shared numbers. `BendBracketMath` builds the bracket profile and maps a scroll offset to a row. `BendBracketModel` runs the two springs, the shimmer and Reduce Motion. `BendBracketStroke` is the animatable path. `BendBracketReel` is the scripted reel the canvas port plays.

## Constants

The values live on `BendBracketTuning` and are copied in `webports/bendbracket-core.mjs`. `Tests/BendBracketCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. The line is at x = 22. Seven rows start at y = 196 and sit 74 points apart. The spine runs 0.78 of a row past the first and last centers.
- Settled bracket: half-width 22, reach 18. The outer 0.40 of that half-width is the shoulder. The middle is flat, so the curve wraps the title.
- Center spring k = 84, ζ = 0.64, which is bounce 0.36. A new row adds 1.05 points per second of velocity per point of travel, capped at 240, and the stored velocity is capped at 520. Frames clamp at 0.1 s, substeps at 1/240 s.
- Width spring k = 150, ζ = 0.76. Its target is the settled half plus 0.10 points of extra half-width per point per second of center speed, capped at 36 extra points. Reach is the settled reach times the square root of settled half over the drawn half, and it does not grow when the half-width undershoots.
- Shimmer amplitude is 0.35 points at a full envelope, from a seeded SplitMix value, one per sample. The envelope rises at 7/s and falls at 3.2/s. At rest it is 0, so the idle line does not depend on the seed.
- Reduce Motion crossfades the old bracket into the new one over 0.34 s. Both are settled. The center does not travel and the width does not stretch.
- A section becomes active once its origin passes `scrollOffset + 72`.

## Behaviour

A tap, `select`, or a scroll that lands on a new row ticks once. The same row emits nothing. The center springs toward that row and runs past it a little. While the center is moving, the half-width grows, so the bracket lengthens, and the reach pulls in. As the speed falls, the width springs back and the title under the bulge is the one that has slid right and brightened.

The field book has seven sections. Their origins are fixed, so the scroll mapping does not depend on how a font wraps the prose.

## Accessibility

VoiceOver sees a group, "Table of contents", and one button per title. The value is the section and its place, for example "Method, 4 of 7". The selected title carries the selected trait. Adjustable, and the Next section and Previous section actions, move the row. Reduce Motion crossfades two settled brackets and does not stretch.

## Verification

Linux runs `BendBracketCoreTests` (15 tests) as part of `swift test` (1722 tests, Swift 6.4.2), and `node webports/bendbracket-parity.mjs` (50 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/BendBracketSheen.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/bendbracket-capture.mjs`) at 390×844, using the JS core for every sample.
