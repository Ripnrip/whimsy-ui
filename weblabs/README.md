# weblabs

Standalone, web-native HTML experiments. These are not SwiftUI components, and they are not parity ports of the Swift cores. Those ports live in `webports/`.

Nothing here is part of the Swift package or the gallery. Each piece is plain HTML, CSS, and JavaScript with no build step. Open it through a local static server, because the modules do not load from `file://`.

## Pieces

### Astro Dither Field

`weblabs/astro-dither-field/`

An audio-reactive fluid field, stirred by the pointer and rendered through an ordered Bayer dither. Two or three neon inks on black, with a light scanline and the occasional glitch offset. Inspired by Robert Borghesi's [Astro Dither](https://astrodither.robertborghesi.is/); the simulation, shaders, and page are original.

```bash
python3 -m http.server 8080
# http://localhost:8080/weblabs/astro-dither-field/
```

Enter starts a built-in tone, or the microphone. Drag to stir the fluid, hold to rush it, and press P or the palette button to swap inks. `prefers-reduced-motion` holds a dithered frame, updates it slowly, and skips the glitch.

Preview: [`docs/astrodither.gif`](../docs/astrodither.gif). Stills, at 390×844 and 1280×800: [`docs/astrodither-stills.png`](../docs/astrodither-stills.png).

```bash
node --test weblabs/astro-dither-field/dither-fluid.test.mjs
node weblabs/astro-dither-field/capture.mjs
```

The capture script drives headless Chrome with the built-in tone, not the microphone. It needs a real browser or device to check audio output and touch.
