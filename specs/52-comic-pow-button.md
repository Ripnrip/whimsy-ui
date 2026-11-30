# 52 — ComicPowButton

Component 52. Main has the fifty-one merged components through LiquidRepDial. Package, gallery, and README registrations are appended so a parallel diff can be union-merged.

## API

`ComicPowButton(_ title:words:soundEnabled:action:)` is the control. `title` is the label, defaulting to PUNCH! when it is blank. `words` defaults to POW!, BAM!, and ZAP!, and cycles one per punch. `soundEnabled` defaults to false. `action` runs on each punch, including the VoiceOver action.

`ComicPowButtonDemo()` is the gallery page.

`ComicPowCore` is the pure-Swift model. `ComicPowTuning` holds the shared numbers. `ComicPowMath` builds the seeded cast and the halftone dots, and it owns the sine polynomial the web port copies. `ComicPowModel` runs the squash spring, the burst, the debris, the smoke, the word and the shake. `ComicPowReel` is the scripted reel the canvas port plays.

## Constants

The values live on `ComicPowTuning` and are copied in `webports/comicpow-core.mjs`. `Tests/ComicPowCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

The neighbourhood comes from Justin Finkelman's Sakuga VFX button (MIT): squash spring k = 520 with damping coefficient 15, a held scale near 0.72, a burst of about half a second, and a word spring that starts near 0.2. The numbers below are original, on `WhimsySpring`'s 1/240 s stepper. Stiffness values are perfect squares so the damping coefficient is exact.

- Canvas 390 × 844. Button 200 × 64, origin (95, 368), so the centre is (195, 400). Corner 10. Ink 5. Shadow offset (8, 9).
- Squash spring k = 484, ζ = 0.25. Held scaleY is 0.7. scaleX is `1 + (1 - scaleY) * 1.15`, so the button widens as it flattens and narrows when the release overshoots tall.
- Word spring k = 196, ζ = 0.25, starting at 0.22 and aiming at 1. Rotation spring k = 256, ζ = 0.5, aiming at −0.16 rad. The word lives 0.72 s.
- Burst: 14 spikes, outer radius 98, inner ratio 0.46, life 0.58 s, grown over 0.12 s. Eight speed lines.
- Debris: 7 dots, gravity 860 pt/s², life up to 0.86 s. Smoke: 5 lobes, drift (14, −46), life 0.8 s.
- Shake: 0.3 s, amplitude 4.4, ω = 48, envelope `(1 - u)²`. No library exponential.
- The cast is cleared at 0.92 s. Reduce Motion crossfades a still burst and the word over 0.36 s.
- Halftone spacing 6.5, dot radius 1.65. The grid is deterministic.

## Behaviour

`press` aims the spring at the squash and does not fire. `lift` sends it home and does not fire. `punch` fires even without a press, which is the VoiceOver path: the spring lets go, the cast spawns from `seed` mixed with the punch index, and one `fired` event is returned. Words cycle. A blank title becomes PUNCH!. A blank word list becomes the default three.

The same seed and the same punches draw the same vertices, dots, puffs and word rotation. Debris is integrated with semi-implicit Euler under gravity, in the same 1/240 s substeps as the spring. Smoke position is `origin + drift * age`. The word scale runs past 1. The shake is on the button only.

Reduce Motion keeps scale at 1, reports no shake, draws no debris and no smoke, and hides the speed lines. The starburst and the word fade in and out. Turning Reduce Motion on mid-punch drops the debris and restarts that fade.

## Accessibility

VoiceOver sees one button. The label is the title. The default action punches. The comic word is decorative. Reduce Motion drops the squash, the shake and the debris, and crossfades a still burst and the word.

## Verification

Linux runs `ComicPowCoreTests` (16 tests) as part of `swift test` (1723 tests, Swift 6.4.2), and `node webports/comicpow-parity.mjs` (68 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/ComicPowHalftone.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/comicpow-capture.mjs`) at 390×844, using the JS core for every sample.
