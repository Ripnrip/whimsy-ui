# 56 — MonolineLoaderKit tools

Intended gallery number 56, appended after GiftCoinCapsule. The README count word is Fifty-six because main has fifty-five components.

## Core tests (Linux)

```sh
swift test --filter MonolineLoaderCoreTests
```

The parity fixture is `Tests/MonolineLoaderCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/loaderkit-parity.mjs
```

`webports/loaderkit-core.mjs` repeats the strokes, the wave and the seeded grid. `webports/loaderkit.html` draws that model. Open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/loaderkit-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/loaderkit.gif` and `docs/loaderkit-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/MonolineLoader/MonolineLoader.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/MonolineBloom.metal` need an Xcode build and a device check.
