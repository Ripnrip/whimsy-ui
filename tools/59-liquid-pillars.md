# 59 — LiquidPillars tools

Intended gallery component 59. The README count word on this branch is fifty-nine.

## Core tests (Linux)

```sh
swift test --filter LiquidPillarsCoreTests
```

The parity fixture is `Tests/LiquidPillarsCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/liquidpillars-parity.mjs
```

`webports/liquidpillars-core.mjs` repeats the field, layout, ripples and damped interpolator. `webports/liquidpillars.html` draws that model. Drag the strip, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/liquidpillars-capture.mjs
```

Writes `docs/liquidpillars.gif` and `docs/liquidpillars-stills.png` at a 390×844 phone frame.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/LiquidPillars/LiquidPillars.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. The SwiftUI code and `Resources/LiquidPillars.metal` need an Xcode build and a device check.
