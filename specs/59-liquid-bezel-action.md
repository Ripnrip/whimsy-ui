# 59 — LiquidBezelAction

Intended gallery component 59. Main has 58 components. Open PRs also claim the next numbers. The README count word is Fifty-nine. Counts are reconciled at merge. Package, gallery, and README registrations are appended so a parallel diff can be union-merged.

## API

`LiquidBezelActionView(modes:configuration:onSelect:content:)` is the phone. `modes` defaults to Silent, Flashlight, Focus, Camera, Translate and Shortcut. `configuration` is a binding to `LiquidBezelConfiguration`. `onSelect` fires when a mode is presented, cycled, or confirmed. `content` is a slot drawn in the pill.

`LiquidBezelSettingsPanel(configuration:)` edits the live configuration. `LiquidBezelShowcase()` stacks the phone and the panel. `LiquidBezelActionDemo()` is the gallery page.

`LiquidBezelActionCore` is the pure-Swift model. `LiquidBezelTuning` holds the shared numbers. `LiquidBezelGoo` is the neck. `LiquidBezelAnchor` is the pill pose. `LiquidBezelModel` runs press, cycle, hold, idle retract and Reduce Motion. `LiquidBezelReel` is the scripted reel the canvas port plays.

## Constants

The values live on `LiquidBezelTuning` and `LiquidBezelConfiguration`, and are copied in `webports/liquidbezel-core.mjs`. `Tests/LiquidBezelActionCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Phone at (52, 86), 286 × 620, corner 52, bezel 12. Action Button centre (53.5, 254).
- Liquid viscosity default 0.55. Neck thickness default 16. Pill 176 × 54, corner 22. Enter scale 0.94, anchored on the leading edge.
- Pop spring response 0.4, damping 1.0. Retract response 0.32, damping 0.8, so the bezel bulge relaxes with a small overshoot. Stiffness is (2π / response)².
- Hold arms at 0.38 s, fills linearly over 1.2 s, and releases an unfinished hold over 0.16 s. Idle timeout 1.8 s. Press scale 0.97. Hysteresis 10 pt.
- The bezel rail, the press bulge, the neck and the pill are one smooth-min SDF. The pill starts under the bezel edge and slides out on the button's centre line.
- Neck snap progress is 0.58 + 0.26 × liquid. Width is thickness × (1 − t) ^ (0.42 + 0.70 × liquid), and 0 at snap.
- Reduce Motion fades opacity and scale 0.97 over 0.18 s, with no goo.

## Behaviour

The first press presents the current mode. A repeat press while the pill is open cycles and morphs. A hold presents the current mode if needed, fills the ring, and commits on completion. After idle the pill retracts along the same path. A new press during retract keeps the spring velocity.

## Accessibility

VoiceOver sees a button, "Action button, Silent mode. Double-tap to switch." The pill announces the new mode. Decorative goo is hidden.

## Verification

Linux runs `LiquidBezelActionCoreTests` as part of `swift test`, and `node webports/liquidbezel-parity.mjs`. `swiftc -parse` of the view and the gallery file is a syntax check only. SwiftUI needs an Xcode build and a device check. The GIF and the contact sheet are the canvas port at 390×844.
