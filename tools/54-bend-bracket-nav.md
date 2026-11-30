# 54 — BendBracketNav tools

Intended gallery number 54, appended after LiquidRepDial. The README count word is Fifty-two (main plus one).

## Core tests (Linux)

```sh
swift test --filter BendBracketCoreTests
```

The parity fixture is `Tests/BendBracketCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/bendbracket-parity.mjs
```

`webports/bendbracket-core.mjs` repeats the springs, the bracket profile, the shimmer and the scripted reel. `webports/bendbracket.html` draws that model. Tap a title, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/bendbracket-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/bendbracketnav.gif` and `docs/bendbracketnav-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/BendBracketNav/BendBracketNav.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/BendBracketSheen.metal` need an Xcode build and a device check.
