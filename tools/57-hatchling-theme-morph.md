# 57 — HatchlingThemeMorph tools

Intended gallery number 57. The README count word is Fifty-six because main has fifty-five components.

## Core tests (Linux)

```sh
swift test --filter HatchlingCoreTests
```

The parity fixture is `Tests/HatchlingCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/hatchling-parity.mjs
```

`webports/hatchling-core.mjs` repeats the wipe, the OKLab mix, the squash spring, the tilt and the scripted reel. `webports/hatchling.html` draws that model. Tap a tab or drag the hero, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/hatchling-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/hatchling.gif` and `docs/hatchling-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/HatchlingThemeMorph/HatchlingThemeMorph.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/HatchlingSheen.metal` need an Xcode build and a device check.
