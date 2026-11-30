# 53 — GiftCoinCapsule tools

Component 53, appended after LiquidRepDial. Main has fifty-one components, so the README count word is Fifty-two. The gallery number is reconciled at merge.

## Core tests (Linux)

```sh
swift test --filter GiftCoinCoreTests
```

The parity fixture is `Tests/GiftCoinCoreTests/Fixtures/golden-trace.txt`. `WRITE_GOLDEN=1` rewrites it from the core.

## Bit-identical preview

```sh
node webports/giftcoincapsule-parity.mjs
```

`webports/giftcoincapsule-core.mjs` repeats the drop, the stack, the seal and the scripted reel. `webports/giftcoincapsule.html` draws that model. Tap Add or Gift, or open `?drive=1` and call `renderAt(t)`.

## Capture

```sh
NODE_PATH=/tmp/node-tools/node_modules node webports/giftcoincapsule-capture.mjs
```

The script imports `puppeteer-core`. Chrome is `/usr/local/bin/google-chrome`.

Writes `docs/giftcoincapsule.gif` and `docs/giftcoincapsule-stills.png` at a 390×844 phone frame. Copy both to the artifacts directory for delivery.

## Syntax, not an Apple run

```sh
swiftc -parse Sources/GiftCoinCapsule/GiftCoinCapsule.swift
swiftc -parse Sources/WhimsyGallery/WhimsyGallery.swift
```

On Linux `canImport(SwiftUI)` is false, so that parse does not typecheck the view. A second parse with the condition forced on checks the view syntax only. Neither is a SwiftUI runtime, a haptic, or a VoiceOver pass. The SwiftUI code and `Resources/GiftCoinGlass.metal` need an Xcode build and a device check.
