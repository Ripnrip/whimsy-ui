# 58 — CraneDropHero

Intended gallery component 58. Main had 55 components when this branch started. The README count word is fifty-six (main + 1). Two sibling components are landing in parallel, and the counts are reconciled at merge.

## API

`CraneDropHero(word:tagline:marquee:stats:seed:onCTA:)` is the hero. `word` defaults to ONYX. The first O is the stone; a word with no O uses the middle glyph. `tagline` defaults to "Quarried, cut, and finished." `marquee` defaults to MARBLE SLABS, GRANITE, LIMESTONE, joined with ` o `. `stats` defaults to 86 Years, 40 Quarries and 12 Finishes. `onCTA` runs from the built-in See the stone button.

A second initializer takes a `cta` view and replaces that button. The crane, the word and the band stay. Existing call sites keep the button.

`CraneDropHeroDemo()` is the gallery page.

`CraneDropCore` is the pure-Swift model. `CraneTuning` holds the shared numbers. `CraneMath` is the sine, the arctangent, the cable tween and the lattice. `CranePendulum` is the damped pendulum. `CraneDropModel` runs the jib, the sway, the drop, the scroll and Reduce Motion. `CraneDropReel` is the scripted reel the canvas port plays.

## Constants

The values live on `CraneTuning` and are copied in `webports/cranedrophero-core.mjs`. `Tests/CraneDropCoreTests/Fixtures/golden-trace.txt` is the trace both the Swift tests and the JS port match.

- Canvas 390 × 844. Mast at x 58, top y 140. Letter cells are 46 × 86 from y 400 when the word fits. The stone is a 46 × 46 rounded square with a 26-point hole, the cap size and stem weight of the bold O. A longer word shrinks the cell so every glyph stays between the mast clearance and 16 points from the right edge, and the stone centre stays at least 64 points right of the mast. ONYX's O is the first glyph, centred at (126, 443). The drawn letters and the stone scale with that cell.
- Hang length 168. Seat length 303, the distance from the mast top down to that slot. Gravity 2100. Damping 1.35 per second.
- The jib starts at −0.78 rad and eases home over 1.05 s. The block sways until 2.3 s, then the cable eases to the slot over 0.9 s.
- A drag may pull the block 130 points sideways. Release damps the pendulum and starts the drop.
- Frames clamp at 0.1 s, substeps at 1/240 s. The opening angle and the four veins are `SeededRandom.uniform` draws.
- Counters use ease-out cubic of the scroll. The marquee advances 42 points per second. Each letter keeps its own width, so tracking inside a word is even, and the only wide pause is the dot between items. The run wraps on the sum of those widths.

## Behaviour

The block is a pendulum, θ = 0 straight down, on a cable whose length eases with a smoothstep. Energy is ½(Lω)² + gL(1 − cos θ). Damping makes that fall. When the cable is at the seat and the angle and rate are small, the block snaps onto the slot. If it has not taken the slot within 6.4 s of the current drop (`elapsed - dropAt`), it is seated. A drag held past the opening clock, or a second lift, starts that window again, so the release still eases the cable. Scroll then eases from 0 to 1 and the counters follow. Reduce Motion starts seated, with the band in place and the counters already final.

## Accessibility

VoiceOver sees one element. The label is the word and the tagline. The value names the stone and each stat, for example "Stone seated. 86 Years. 40 Quarries. 12 Finishes." Drop the stone is the action that starts the drop. See the stone calls `onCTA`. Reduce Motion seats the block, skips the sway, shows the final counts and holds the marquee.

## Verification

Linux runs `CraneDropCoreTests` as part of `swift test`, and `node webports/cranedrophero-parity.mjs` (exact match). `swiftc -parse` of the view and the gallery file was run on Linux. A second parse with the SwiftUI condition forced on checks the view syntax only. That parse does not typecheck SwiftUI. The Metal file is excluded from the Linux build. No Apple build or device run was done for this component. The SwiftUI code and `Resources/CraneStoneGrain.metal` need an Xcode build and a device check. The GIF and the contact sheet are the canvas port (`webports/cranedrophero-capture.mjs`) at 390×844, using the JS core for every sample.
