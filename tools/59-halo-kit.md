# 59 — HaloKit tools

Intended gallery number 59, appended after CraneDropHero. The README count word is Fifty-nine because main has fifty-eight components.

## Core tests (Linux)

```sh
swift test --filter HaloKitCoreTests
```

The parity fixture is `Tests/HaloKitCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/halokit-parity.mjs
```

`webports/halokit-core.mjs` repeats the arcs, the palettes and the control state. `webports/halokit.html` draws that model. Open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/halokit-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/halokit.gif` and `docs/halokit-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/HaloKit/HaloKit.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/HaloBloom.metal` need an Xcode build and a device check.
