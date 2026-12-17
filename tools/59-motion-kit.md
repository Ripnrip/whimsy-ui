# 59 — MotionKit tools

Intended gallery component 59. The README count word on this branch is Fifty-nine. Counts are reconciled at merge if another component lands on main first.

## Core tests (Linux)

```sh
swift test --filter MotionKitCoreTests
```

The parity fixture is `Tests/MotionKitCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/motionkit-parity.mjs
```

`webports/motionkit-core.mjs` repeats the spring, the dock curve, the border trail, the seeded scramble and the digit-roll plan. `webports/motionkit.html` draws that model. Open the page, or call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/motionkit-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/motionkit.gif` and `docs/motionkit-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/MotionKit/MotionKit.swift
swiftc -parse Sources/MotionKit/MorphingDialog.swift
swiftc -parse Sources/MotionKit/MotionType.swift
swiftc -parse Sources/MotionKit/MotionChrome.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code needs an Xcode build and a device check.
