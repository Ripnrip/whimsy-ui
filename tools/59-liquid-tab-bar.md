# 59 — LiquidTabBar tools

Intended gallery component 59. The README count word on this branch is Fifty-nine. Open PRs #29 to #33 also claim the next numbers, so the count is reconciled at merge.

## Core tests (Linux)

```sh
swift test --filter LiquidTabBarCoreTests
```

The parity fixture is `Tests/LiquidTabBarCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/liquidtabbar-parity.mjs
```

`webports/liquidtabbar-core.mjs` repeats the edge springs, the rubber band, the search morph and the scripted reel. `webports/liquidtabbar.html` draws that model. Tap a tab, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/liquidtabbar-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/liquidtabbar.gif` and `docs/liquidtabbar-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/LiquidTabBar/LiquidTabBar.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/LiquidTabGlass.metal` need an Xcode build and a device check.
