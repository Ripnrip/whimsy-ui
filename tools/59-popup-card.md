# 59 — PopUpCard tools

Intended gallery component 59. The README count word on this branch is Fifty-nine.

## Core tests (Linux)

```sh
swift test --filter PopUpCardCoreTests
```

The parity fixture is `Tests/PopUpCardCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/popupcard-parity.mjs
```

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/popupcard-capture.mjs
```

Writes `docs/popupcard.gif` and `docs/popupcard-stills.png`.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/PopUpCard/PopUpCard.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

The SwiftUI code and `Resources/PopUpPaperGrain.metal` need an Xcode build and a device check.
