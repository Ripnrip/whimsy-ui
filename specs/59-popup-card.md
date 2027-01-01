# 59 — PopUpCard

Intended gallery component 59. Main has 58. The README count word is Fifty-nine. Open pull requests #29–#32 also claim 59, and the counts are reconciled at merge.

## API

`PopUpCardView` shows the card. `PopUpCardConfiguration` holds the recipient, the message, the scene preset and a `PopUpCardStyle`. The presets are Village Night, Snowy Forest, Fireplace and Generic. Generic drops the Christmas title and greeting.

`PopUpCardStyle` is Sendable, Equatable and Codable. It covers paper tint, foil color, lamp angle, shadow strength, snow amount, window flicker, ink-writing speed, haptics and Reduce Motion behavior. `.popUpCardStyle(_:)` sets the style. `PopUpCardSettingsPanel` has the presets, the name field, the sliders, the toggles, and Open, Close and Reset. `PopUpCardShowcase` is the gallery page.

A second initializer takes a content slot drawn on the inner page.

## Geometry

Card angle 0 is shut and π is flat open. The back page lies in z = 0. A front-page point at distance `d` is `(d cos θ, y, d sin θ)`.

A V-fold ridge stays in the medial plane, so its rise is `θ / 2`. The rigid 45° rib identity is `z = x tan(θ / 2)`, with the tip on the sphere of the rib length.

A parallel fold is hinged on the back page. A tab glued to the front page pulls the free edge. The attachment distance is `d h / (2 d + h)`, chosen so the layer is flat when shut and upright when the card is flat open. The rise angle is found by bisection, 48 steps.

## Accessibility

Closed, the card is a button: "Pop-up Christmas card, closed. Double-tap to open." Open, the inner message is read. The pull tab is adjustable. Decorative layers are hidden. Reduce Motion skips to the open state and fades.

## Verification

Linux runs `PopUpCardCoreTests` and `node webports/popupcard-parity.mjs`. The SwiftUI file is parsed on Linux only. It needs an Xcode build and a device check.
