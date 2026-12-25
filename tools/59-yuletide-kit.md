# 59 — YuletideKit tools

Intended gallery component 59. The README count word on this branch is Fifty-nine.

## Core tests (Linux)

```sh
swift test --filter YuletideKitCoreTests
```

The parity fixture is `Tests/YuletideKitCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/yuletidekit-parity.mjs
```

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/yuletidekit-capture.mjs
```

Writes `docs/yuletidekit.gif` and `docs/yuletidekit-stills.png` at a 390×844 phone frame.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/YuletideKit/YuletideKit.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

The SwiftUI code and `Resources/YuletideGlow.metal` need an Xcode build and a device check.
