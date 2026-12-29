# 59 — LiquidBezelAction tools

Intended component 59, appended after CraneDropHero.

## Core tests (Linux)

```sh
swift test --filter LiquidBezelActionCoreTests
```

The parity fixture is `Tests/LiquidBezelActionCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/liquidbezel-parity.mjs
```

`webports/liquidbezel-core.mjs` repeats the springs, the neck, the hold and the scripted reel. `webports/liquidbezel.html` draws that model. Press the Action Button, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/liquidbezel-capture.mjs
```

Writes `docs/liquidbezel.gif` and `docs/liquidbezel-stills.png` at a 390×844 phone frame.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/LiquidBezelAction/LiquidBezelAction.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false. A second parse with the condition forced on checks the view syntax only. This needs an Xcode build and a device check.
