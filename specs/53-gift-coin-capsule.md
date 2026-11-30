# 53 — GiftCoinCapsule

Component 53. Main has the fifty-one merged components. Parallel component PRs are still open, so this registration is appended and the README count word is Fifty-two (main plus this component). The gallery number is reconciled at merge.

## API

`GiftCoinCapsule(coins:unlockDate:recipient:seed:onGift:)` is the control. `coins` is a `Binding<[Coin]>`. `unlockDate` is the date printed on the card. `recipient` defaults to "For you". `seed` defaults to `0xC0FFEE` and drives the drop jitter. `onGift` fires when Gift is accepted, before the caps finish shutting.

`Coin` is `id`, `face` (crest, wreath, star, numeral) and a whole-dollar `value`. The model clamps a value to 1…999 and keeps at most six coins. `GiftCoinCatalog.coin(index:)` is the sequence the Add button appends.

`GiftCoinCapsuleDemo()` is the gallery page. It starts empty, and the unlock date is 1 June 2027 UTC.

`GiftCoinCapsuleCore` is the pure-Swift model. `GiftCoinTuning` holds the shared numbers. `GiftCoinMath` maps a seal and a flip onto the pose. `GiftCoinModel` runs the drop, the stack, the seal and Reduce Motion. `GiftCoinReel` is the scripted reel the canvas port plays.

## Constants

The values live on `GiftCoinTuning` and are copied in `webports/giftcoincapsule-core.mjs`. `Tests/GiftCoinCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Capsule 132 × 240, centred at (195, 392). Card 300 × 176, centred at (195, 404), corner radius 22.
- Coin radius 16. Stack pitch 29. Bottom slot centre y is 470. A new coin starts at y 210.
- Gravity 2400. Floor restitution 0.38, coin restitution 0.34, wall restitution 0.32. A contact slower than 96 points per second takes its slot.
- Seal spring k = 80, ζ = 0.42, so the caps overshoot past shut. Flip lasts 0.84 s. Reduce Motion crossfades each of those in 0.28 s.
- Frames clamp at 0.1 s, substeps at 1/240 s. The drop jitter is six `SeededRandom.uniform` draws.

## Behaviour

Add drops one coin. It falls, bounces, spins and settles on the coin below, or on the floor when it is the first. The landed total is the sum of seated values. The drawn total eases toward that sum. Gift starts the seal. Caps twist shut and the lid width overshoots, then the glass flips into the card. Confetti leaves the card once the flip is halfway. A second Gift, an Add after Gift, and a seventh coin do nothing.

## Accessibility

VoiceOver sees one element, "Gift coin capsule". Empty, it reads "Empty. Unlocks 1 Jun 2027." While coins are inside, the value is the landed total and the count. Sealing names the total. The card reads "Gift card, $15 for For you, unlocks 1 Jun 2027." Add coin and Gift are the actions. Reduce Motion seats the coins, crossfades the seal and the card, and skips the twist, the flip and the confetti.

## Verification

Linux runs `GiftCoinCoreTests` (14 tests) as part of `swift test` (1721 tests, Swift 6.4.2), and `node webports/giftcoincapsule-parity.mjs` (101 lines, exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/GiftCoinGlass.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/giftcoincapsule-capture.mjs`) at 390×844, using the JS core for every sample.
