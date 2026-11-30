# 55 — HoloDepthDissolve

Intended gallery number 55. Main has fifty-one components, so the README count word on this branch is Fifty-two. ComicPowButton and its sibling pull requests are open in parallel and claim the numbers in between. Package, gallery, and README registrations are appended so those diffs can be union-merged. Counts are reconciled at merge.

## API

`HoloDepthDissolve(progress:depthMap:seed:autoplay:source:destination:)` is the control. `progress` is a `Double` binding, 0 for the source view and 1 for the destination. `depthMap` is an optional `HoloDepthMap`. With none, the depth is a radial bowl (centre near) plus value noise from `seed`. `autoplay` ping-pongs the progress. Drag sideways to scrub; releasing resumes playback when autoplay is on.

`HoloCollageView(slot:)` draws one of the two procedural collages. Slot 0 is the warm sheet. Any other slot is the cool sheet.

`View.holoDepthDissolve(progress:time:seed:)` dissolves a single view into the fluid and back. The ends are the picture. The middle is the fluid.

`HoloDepthDissolveDemo()` is the gallery page. It plays collage A into collage B.

`HoloDepthDissolveCore` is the pure-Swift model. `HoloDepthTuning` holds the shared numbers. `HoloDepthMath` is the depth, the curl displacement and the thin film. `HoloDepthModel` runs the clock, the scrub and Reduce Motion. `HoloDepthReel` is the scripted reel the canvas port plays. `HoloCollage` is the tile list, including seeded specks.

## Constants

The values live on `HoloDepthTuning` and are copied in `webports/holodepthdissolve-core.mjs`. `Tests/HoloDepthCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Card 300 × 420 at (45, 188).
- One way takes 3.6 s, which is 216 frames of 1/60 s. Playback turns around at 0 and at 1.
- Depth is `0.72 * radial + 0.28 * noise`. The radial term is 1 at the centre and 0 past radius 0.62.
- Fluid is a tent around progress 0.5. Near pixels use a half-width of 0.50, so they are already moving at 0.25. Far pixels use 0.20, so they are quiet until the peak. At 0.5 every pixel is fully fluid. At 0 and 1 every pixel is a photograph.
- Displacement is the curl of value noise, plus a lift away from the centre and a slow spin, in card units. It is zero when the fluid is zero.
- Thin film replaces `0.86` of a fully fluid pixel. The rest keeps the displaced photograph, so the collage is still visible as it liquifies. The palette is a cosine oil-slick, not a tilt rainbow.
- The photograph commits from A to B in a short window around 0.5. Near depth commits a little earlier. Under the peak the film hides that swap.
- Reduce Motion sets fluid, displacement and film mix to 0. `sourceB` is the progress itself.
- The non-Metal blur and hue peak at progress 0.5 (16 pt, 128°) and are zero at the ends and under Reduce Motion.

## Behaviour

As progress rises, near-depth samples report a higher fluid and a longer offset than far samples. At 0.5 both are at the peak. At 0.75 the near sample is still fluid and the far sample has settled. Reversing the progress runs the same function backward, so the first collage reforms.

A drag sets `scrubbing`, pauses playback and clamps the progress to 0…1. Releasing clears the scrub and resumes. Non-finite steps and progress writes do nothing. A frame longer than 0.05 s advances by 0.05 s.

The two collages are geometry plus six specks from `SeededRandom`. The same seed is the same dust.

## Accessibility

VoiceOver sees one element, "Holographic depth dissolve". The value is "Collage A", "Collage B", "Holographic fluid, 25 percent", or "Crossfade, 50 percent" under Reduce Motion. Adjusting steps by 0.05. Show collage A, Show collage B and Play are actions. Reduce Motion is a plain crossfade: no curl, no film, no blur and no hue.

## Verification

Linux runs `HoloDepthCoreTests` (17 tests) as part of `swift test` (1724 tests, Swift 6.4.2), and `node webports/holodepthdissolve-parity.mjs` (78 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/HoloDepthDissolve.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/holodepthdissolve-capture.mjs`) at 390×844, using the JS core for every sample.
