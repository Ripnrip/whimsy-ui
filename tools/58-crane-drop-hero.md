# 58 — CraneDropHero tools

Intended gallery component 58. The README count word on this branch is fifty-six.

## Core tests (Linux)

```sh
swift test --filter CraneDropCoreTests
```

The parity fixture is `Tests/CraneDropCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/cranedrophero-parity.mjs
```

`webports/cranedrophero-core.mjs` repeats the pendulum, the cable tween, the lattice and the scripted reel. `webports/cranedrophero.html` draws that model. Drag the block, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/cranedrophero-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/crane.gif` and `docs/crane-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/CraneDropHero/CraneDropHero.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/CraneStoneGrain.metal` need an Xcode build and a device check.
