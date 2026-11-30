# 55 — HoloDepthDissolve tools

Intended gallery number 55, appended after LiquidRepDial. The README count word is Fifty-two because main has fifty-one components.

## Core tests (Linux)

```sh
swift test --filter HoloDepthCoreTests
```

The parity fixture is `Tests/HoloDepthCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/holodepthdissolve-parity.mjs
```

`webports/holodepthdissolve-core.mjs` repeats the depth, the curl, the thin film and the scripted reel. `webports/holodepthdissolve.html` draws that model. Drag the card, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/holodepthdissolve-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/holodepthdissolve.gif` and `docs/holodepthdissolve-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/HoloDepthDissolve/HoloDepthDissolve.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/HoloDepthDissolve.metal` need an Xcode build and a device check.
