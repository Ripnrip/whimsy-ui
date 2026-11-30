# 52 — ComicPowButton tools

Component 52, appended after LiquidRepDial.

## Core tests (Linux)

```sh
swift test --filter ComicPowCoreTests
```

The parity fixture is `Tests/ComicPowCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/comicpow-parity.mjs
```

`webports/comicpow-core.mjs` repeats the squash spring, the cast, the debris, the smoke, the word and the scripted reel. `webports/comicpow.html` draws that model. Press the button, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/comicpow-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/comicpow.gif` and `docs/comicpow-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/ComicPowButton/ComicPowButton.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/ComicPowHalftone.metal` need an Xcode build and a device check.
