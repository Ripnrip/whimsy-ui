export type SourceId = "whimsy" | "vibekit" | "motionkit" | "orion" | "lottie" | "studio";

export type PreviewKind =
  | "gif"
  | "image"
  | "symbols"
  | "onair"
  | "flare"
  | "waveform"
  | "aura"
  | "orbit"
  | "context"
  | "spring"
  | "typewriter"
  | "counter"
  | "scroll"
  | "dream"
  | "lottie";

export type ComponentEntry = {
  id: string;
  name: string;
  subtitle: string;
  source: SourceId;
  sourceLabel: string;
  category: string;
  symbol: string;
  module?: string;
  gif?: string;
  image?: string;
  preview: PreviewKind;
  sourcePath?: string;
  sourceUrl: string;
  code: string;
  previewCode: string;
  platforms: string;
  tags: string[];
  note?: string;
  lottie?: string;
  author?: string;
  downloads?: number;
  featured?: boolean;
};

type WhimsySeed = {
  id: string;
  name: string;
  subtitle: string;
  category: string;
  symbol: string;
  module: string;
  gif: string;
  call: string;
  state?: string;
  preview?: PreviewKind;
  featured?: boolean;
};

const sourceLabels: Record<SourceId, string> = {
  whimsy: "Whimsy UI",
  vibekit: "VibeKit",
  motionkit: "HUD MotionKit",
  orion: "Orion",
  lottie: "Lottie Harvest",
  studio: "Studio recipe",
};

const whimsySource = "https://github.com/Ripnrip/whimsy-ui";
const vibekitSource = "https://github.com/Ripnrip/VibeKit";
const motionkitSource = "https://github.com/Ripnrip/andromida-companion/tree/main/swift-port/Sources/AndromedaHUDMotionKit";
const orionSource = "https://github.com/Ripnrip/Orion";
const whimsyFileNames: Record<string, string> = {
  AliveEyes: "AliveEyesView.swift",
  PopTherapy: "PopTherapyView.swift",
  ScatterRegroup: "ScatterRegroupGrid.swift",
  SolarFlareLike: "SolarFlareLikeButton.swift",
};

function previewFor(name: string, module: string, call: string, state?: string) {
  const body = `${state ? `${state}\n\n` : ""}${call}`
    .split("\n")
    .map((line) => `    ${line}`)
    .join("\n");
  return `import SwiftUI\nimport ${module}\n\n#Preview("${name}") {\n${body}\n}`;
}

function orionPreview(name: string, body: string) {
  const indented = body
    .split("\n")
    .map((line) => `    ${line}`)
    .join("\n");
  return `import SwiftUI\nimport OrionKit\n\n#Preview("${name}") {\n${indented}\n}`;
}

function makeWhimsy(seed: WhimsySeed): ComponentEntry {
  return {
    id: seed.id,
    name: seed.name,
    subtitle: seed.subtitle,
    source: "whimsy",
    sourceLabel: sourceLabels.whimsy,
    category: seed.category,
    symbol: seed.symbol,
    module: seed.module,
    gif: seed.gif,
    preview: seed.preview ?? "gif",
    sourcePath: `Sources/${seed.module}/${whimsyFileNames[seed.module] ?? `${seed.module}.swift`}`,
    sourceUrl: `${whimsySource}/tree/main/Sources/${seed.module}`,
    code: `import ${seed.module}\n\n${seed.call}`,
    previewCode: previewFor(seed.name, seed.module, seed.call, seed.state),
    platforms: "iOS 17+ · macOS 14+",
    tags: [seed.category, "SwiftUI", "Swift 6"],
    note:
      seed.preview && seed.preview !== "gif"
        ? "Interactive web study paired with the SwiftUI source. The catalog thumbnail is the repository's Canvas parity GIF."
        : "Recorded HTML5 Canvas parity preview, not an Apple-platform device recording.",
    featured: seed.featured,
  };
}

const whimsySeeds: WhimsySeed[] = [
  { id: "pop-therapy", name: "Pop Therapy", subtitle: "Bubble wrap with squish, haptics and a gift", category: "Gestures", symbol: "circle.grid.3x3.fill", module: "PopTherapy", gif: "poptherapy.gif", call: "PopTherapyView()", featured: true },
  { id: "magnetic-bead-slider", name: "Magnetic Bead Slider", subtitle: "Beads that trail the thumb like a chain", category: "Controls", symbol: "slider.horizontal.3", module: "MagneticBeadSlider", gif: "beads.gif", call: "MagneticBeadSlider(value: $value, steps: 10)", state: "@Previewable @State var value = 0.4" },
  { id: "eraser-delete", name: "Eraser Delete", subtitle: "Delete by rubbing it out", category: "Gestures", symbol: "eraser.fill", module: "EraserDelete", gif: "eraser.gif", call: "ErasableCard(isErasing: $isErasing, onErased: {}) {\n    Text(\"Rub this card away\").padding()\n}", state: "@Previewable @State var isErasing = false" },
  { id: "shutter-reveal", name: "Shutter Reveal", subtitle: "Camera-iris reveal with springy blades", category: "Transitions", symbol: "camera.aperture", module: "ShutterReveal", gif: "shutter.gif", call: "Color.indigo\n    .frame(width: 300, height: 380)\n    .shutterRevealOnTap(isOpen: $isOpen)", state: "@Previewable @State var isOpen = false" },
  { id: "alive-eyes", name: "Alive Eyes", subtitle: "Eyes with saccades, blinks and squints", category: "Gestures", symbol: "eyes", module: "AliveEyes", gif: "eyes.gif", call: "AliveEyesView(lidColor: .yellow, squintTrigger: 0)\n    .frame(height: 260)" },
  { id: "scatter-regroup", name: "Scatter & Regroup", subtitle: "Tiles fling out and ripple back home", category: "Transitions", symbol: "square.grid.3x3.square", module: "ScatterRegroup", gif: "scatter.gif", call: "ScatterRegroupGrid(isScattered: $isScattered)", state: "@Previewable @State var isScattered = false" },
  { id: "solar-flare-like", name: "Solar Flare Like", subtitle: "A like button that erupts", category: "Controls", symbol: "heart.fill", module: "SolarFlareLike", gif: "flare.gif", call: "SolarFlareLikeButton(isLiked: $isLiked, size: 72, seed: 7)", state: "@Previewable @State var isLiked = false", preview: "flare", featured: true },
  { id: "flying-button", name: "Flying Button", subtitle: "Press and hold for liftoff", category: "Controls", symbol: "airplane.departure", module: "FlyingButton", gif: "flying.gif", call: "FlyingButton(\"Launch\") { }" },
  { id: "grainy-ring-gallery", name: "Grainy Ring Gallery", subtitle: "Spin a 3D ring of photos under film grain", category: "Visual effects", symbol: "rotate.3d", module: "GrainyRingGallery", gif: "ring.gif", call: "GrainyRingGallery(cards: RingPhotoCard.samples)", featured: true },
  { id: "liquid-metal-compass", name: "Liquid Metal Compass", subtitle: "A chrome blob that leans toward a friend", category: "Visual effects", symbol: "location.north.circle.fill", module: "LiquidMetalCompass", gif: "liquidcompass.gif", call: "LiquidMetalCompass(friendName: \"Maya\", friendBearing: 62, distance: 1_240)" },
  { id: "sweater-rail", name: "Sweater Rail", subtitle: "A Dock-style clothes rail with a hero page", category: "Scenes", symbol: "tshirt.fill", module: "SweaterRail", gif: "sweater.gif", call: "SweaterRail()" },
  { id: "font-collection", name: "Font Collection", subtitle: "A flip-board font showcase with specimen cards", category: "Scenes", symbol: "textformat", module: "FontCollection", gif: "fontcollection.gif", call: "FontCollection()" },
  { id: "follow-blob-hero", name: "Follow Blob Hero", subtitle: "A neon blob that chases your finger", category: "Visual effects", symbol: "drop.fill", module: "FollowBlobHero", gif: "followblob.gif", call: "FollowBlobHero()" },
  { id: "moon-phase-scrubber", name: "Moon Phase Scrubber", subtitle: "Scrub a lunation; snaps to the eight phases", category: "Controls", symbol: "moonphase.first.quarter", module: "MoonPhaseScrubber", gif: "moonphase.gif", call: "MoonPhaseScrubber()" },
  { id: "cloth-poster", name: "Cloth Poster", subtitle: "Drag to send cloth ripples across a poster", category: "Visual effects", symbol: "water.waves", module: "ClothPoster", gif: "clothposter.gif", call: "ClothPoster()" },
  { id: "tilt-photo-grid", name: "Tilt Photo Grid", subtitle: "Kinetic type, then a tilting masonry grid", category: "Scenes", symbol: "square.grid.3x3.square", module: "TiltPhotoGrid", gif: "tiltgrid.gif", call: "TiltPhotoGrid(useDeviceMotion: false)" },
  { id: "scroll-spin-watch", name: "Scroll Spin Watch", subtitle: "A layered watch turned over by scrolling", category: "Scenes", symbol: "applewatch", module: "ScrollSpinWatch", gif: "spinwatch.gif", call: "ScrollSpinWatch()" },
  { id: "boutique-burst", name: "Boutique Burst", subtitle: "A serif word that bursts into a crowd of looks", category: "Scenes", symbol: "bag", module: "BoutiqueBurst", gif: "boutique.gif", call: "BoutiqueBurst()" },
  { id: "peelable-sticker", name: "Peelable Sticker", subtitle: "Peel an emoji sticker off a card", category: "Gestures", symbol: "seal", module: "PeelableSticker", gif: "peel.gif", call: "PeelableSticker()" },
  { id: "frost-card", name: "Frost Card", subtitle: "Hold to frost it over, let go to melt", category: "Gestures", symbol: "snowflake", module: "FrostCard", gif: "frost.gif", call: "FrostCard()" },
  { id: "holo-foil-card", name: "Holo Foil Card", subtitle: "Drag to tilt a holographic card", category: "Visual effects", symbol: "sparkles.rectangle.stack", module: "HoloFoilCard", gif: "holo.gif", call: "HoloFoilCard()", featured: true },
  { id: "oil-paint-restore", name: "Oil Paint Restore", subtitle: "Paint colour back into a faded photo", category: "Gestures", symbol: "paintbrush.pointed", module: "OilPaintRestore", gif: "paint.gif", call: "OilPaintRestore()" },
  { id: "wiggle-match-search", name: "Wiggle Match Search", subtitle: "Fuzzy search with wavy match underlines", category: "Controls", symbol: "magnifyingglass", module: "WiggleMatchSearch", gif: "wiggle.gif", call: "WiggleMatchSearch()" },
  { id: "pour-open-menu", name: "Pour Open Menu", subtitle: "A sort pill that melts into goo drops", category: "Controls", symbol: "chevron.down.circle", module: "PourOpenMenu", gif: "pour.gif", call: "PourOpenMenu()" },
  { id: "octo-done-checklist", name: "Octo Done Checklist", subtitle: "Done rows get eaten by halftone ink", category: "Scenes", symbol: "checklist", module: "OctoDoneChecklist", gif: "octo.gif", call: "OctoDoneChecklist()" },
  { id: "ascii-now-playing", name: "ASCII Now Playing", subtitle: "Album art made of breathing, scrambling text", category: "Visual effects", symbol: "music.note", module: "AsciiNowPlaying", gif: "ascii.gif", call: "AsciiNowPlaying()" },
  { id: "dog-ear-peel-card", name: "Dog-Ear Peel Card", subtitle: "Peel a card's corner to find the note under it", category: "Transitions", symbol: "doc.richtext", module: "DogEarPeelCard", gif: "dogear.gif", call: "DogEarPeelCard()" },
  { id: "color-figure-gumball", name: "Color Figure Gumball", subtitle: "A hand-inked gumball machine you can turn and open", category: "Visual effects", symbol: "circle.hexagongrid.fill", module: "ColorFigureGumball", gif: "gumball.gif", call: "ColorFigureGumball()" },
  { id: "channel-flip-card", name: "Channel Flip Card", subtitle: "A photo card that changes picture like a CRT TV", category: "Transitions", symbol: "tv", module: "ChannelFlipCard", gif: "channelflip.gif", call: "ChannelFlipCard()" },
  { id: "contour-ink-loader", name: "Contour Ink Loader", subtitle: "A loader that sketches a topographic map", category: "Loaders", symbol: "map", module: "ContourInkLoader", gif: "contourink.gif", call: "ContourInkLoader()" },
  { id: "shelf-pull", name: "Shelf Pull", subtitle: "Pull a book off the shelf and read its card", category: "Gestures", symbol: "books.vertical", module: "ShelfPull", gif: "shelfpull.gif", call: "ShelfPull()" },
  { id: "star-jar", name: "Star Jar", subtitle: "Tap a jar of sleeping stars to wake them", category: "Gestures", symbol: "sparkles", module: "StarJar", gif: "starjar.gif", call: "StarJarDemo()" },
  { id: "hold-to-fan-dock", name: "Hold-to-Fan Dock", subtitle: "Press and hold a FAB to fan tabs out", category: "Gestures", symbol: "plus.circle.fill", module: "HoldToFanDock", gif: "holdtofan.gif", call: "HoldToFanDockDemo()" },
  { id: "tilt-scatter-restore", name: "Tilt Scatter Restore", subtitle: "Completed letters tumble with the tilt", category: "Gestures", symbol: "gyroscope", module: "TiltScatterRestore", gif: "tiltscatter.gif", call: "TiltScatterRestoreDemo()" },
  { id: "neighbor-bounce-picker", name: "Neighbor Bounce Picker", subtitle: "A segmented control whose neighbours hop", category: "Controls", symbol: "circle.circle.fill", module: "NeighborBouncePicker", gif: "neighborbounce.gif", call: "NeighborBouncePickerDemo()" },
  { id: "rubber-band-card-hand", name: "Rubber Band Card Hand", subtitle: "Slide a fan of cards; drag one up and flip it", category: "Gestures", symbol: "rectangle.stack.fill", module: "RubberBandCardHand", gif: "rubberband.gif", call: "RubberBandCardHand()" },
  { id: "crumple-to-delete", name: "Crumple to Delete", subtitle: "Drag a card into the trash and watch it crumple", category: "Transitions", symbol: "trash", module: "CrumpleToDelete", gif: "crumple.gif", call: "CrumpleToDeleteDemo()" },
  { id: "ripple-to-hide", name: "Ripple to Hide", subtitle: "Tap a balance to hide it behind a ripple", category: "Controls", symbol: "eye.slash", module: "RippleToHide", gif: "ripple.gif", call: "RippleToHideDemo()" },
  { id: "velocity-glyph-scatter", name: "Velocity Glyph Scatter", subtitle: "A price whose glyphs scatter with thumb speed", category: "Controls", symbol: "dollarsign", module: "VelocityGlyphScatter", gif: "velocityglyph.gif", call: "VelocityGlyphScatterDemo()" },
  { id: "pinata-reward", name: "Piñata Reward", subtitle: "Tap a hanging piñata until it splits and pays out", category: "Scenes", symbol: "gift.fill", module: "PinataReward", gif: "pinata.gif", call: "PinataRewardDemo()" },
  { id: "card-to-pill", name: "Card to Pill", subtitle: "Pay, and the glass card springs into a pill", category: "Transitions", symbol: "creditcard", module: "CardToPillGlassMorph", gif: "glassmorph.gif", call: "CardToPillGlassMorphDemo()" },
  { id: "on-air-lamp", name: "On Air Lamp", subtitle: "A brushed-aluminium lamp that takes the room dark", category: "Controls", symbol: "record.circle", module: "OnAirLampToggle", gif: "onair.gif", call: "OnAirLampToggle(isOn: $isOn)", state: "@Previewable @State var isOn = false", preview: "onair", featured: true },
  { id: "reeded-glass-sync", name: "Reeded Glass Sync", subtitle: "An aurora grows through reeded glass", category: "Loaders", symbol: "arrow.triangle.2.circlepath", module: "ReededGlassSyncHero", gif: "slatsync.gif", call: "ReededGlassSyncHeroDemo()" },
  { id: "glass-drop-pour-menu", name: "Glass Drop Pour Menu", subtitle: "A glass drop that pours open into a menu", category: "Controls", symbol: "drop.circle.fill", module: "GlassDropPourMenu", gif: "glasspour.gif", call: "GlassDropPourMenuDemo()" },
  { id: "rotary-dial-passcode", name: "Rotary Dial Passcode", subtitle: "Dial a four-digit code, or fall back to keypad", category: "Controls", symbol: "lock.circle", module: "RotaryDialPasscode", gif: "rotarydial.gif", call: "RotaryDialPasscodeDemo()" },
  { id: "grain-bloom", name: "Grain Bloom", subtitle: "A grainy dither that wakes, then resolves", category: "Loaders", symbol: "sparkles", module: "GrainBloomPlaceholder", gif: "grainbloom.gif", call: "GrainBloomPlaceholderDemo()" },
  { id: "koi-nibble-pond", name: "Koi Nibble Pond", subtitle: "Hold the pond and the koi crowd in to nibble", category: "Gestures", symbol: "fish", module: "KoiNibblePond", gif: "koipond.gif", call: "KoiNibblePondDemo()" },
  { id: "goo-merge-drops", name: "Goo Merge Drops", subtitle: "Five file drops that melt into one document", category: "Transitions", symbol: "doc.on.doc.fill", module: "GooMergeDrops", gif: "goomerge.gif", call: "GooMergeDropsDemo()" },
  { id: "louvre-vent", name: "Louvre Vent", subtitle: "A steel vent that opens as the room gets hotter", category: "Controls", symbol: "thermometer.medium", module: "LouvreVentThermostat", gif: "louvrevent.gif", call: "LouvreVentThermostatDemo()" },
  { id: "bolt-streak", name: "Bolt Streak", subtitle: "Zinc bolts that burn along the week", category: "Controls", symbol: "bolt.fill", module: "BoltStreak", gif: "boltstreak.gif", call: "BoltStreakDemo()" },
  { id: "liquid-rep-dial", name: "Liquid Rep Dial", subtitle: "A navy glass dial that fills with lime", category: "Controls", symbol: "circle.circle", module: "LiquidRepDial", gif: "liquidrepdial.gif", call: "LiquidRepDialDemo()" },
  { id: "holo-depth-dissolve", name: "Holo Depth Dissolve", subtitle: "A collage that liquifies into holographic fluid", category: "Visual effects", symbol: "camera.filters", module: "HoloDepthDissolve", gif: "holodepthdissolve.gif", call: "HoloDepthDissolveDemo()" },
  { id: "comic-pow-button", name: "Comic Pow Button", subtitle: "A comic button that squashes, then bursts", category: "Controls", symbol: "exclamationmark.bubble.fill", module: "ComicPowButton", gif: "comicpow.gif", call: "ComicPowButtonDemo()" },
  { id: "bend-bracket-nav", name: "Bend Bracket Nav", subtitle: "A contents line that bends around the active section", category: "Transitions", symbol: "list.bullet.indent", module: "BendBracketNav", gif: "bendbracketnav.gif", call: "BendBracketNavDemo()" },
  { id: "gift-coin-capsule", name: "Gift Coin Capsule", subtitle: "A glass capsule that fills with coins, then seals", category: "Controls", symbol: "capsule", module: "GiftCoinCapsule", gif: "giftcoincapsule.gif", call: "GiftCoinCapsuleDemo()" },
];

const studioEntry: ComponentEntry = {
  id: "sf-symbol-lab",
  name: "SF Symbol Lab",
  subtitle: "Bounce, pulse, variable color and replace effects",
  source: "studio",
  sourceLabel: sourceLabels.studio,
  category: "Symbols",
  symbol: "sparkles",
  preview: "symbols",
  sourceUrl: "https://developer.apple.com/documentation/swiftui/symboleffect",
  code: `Image(systemName: "heart.fill")\n    .font(.system(size: 64, weight: .semibold))\n    .foregroundStyle(.pink)\n    .symbolEffect(.bounce, value: isActive)`,
  previewCode: `import SwiftUI\n\n#Preview("SF Symbol Lab") {\n    @Previewable @State var isActive = false\n\n    Image(systemName: "heart.fill")\n        .font(.system(size: 64, weight: .semibold))\n        .foregroundStyle(.pink)\n        .symbolEffect(.bounce, value: isActive)\n        .onTapGesture { isActive.toggle() }\n}`,
  platforms: "iOS 17+ · macOS 14+",
  tags: ["Symbols", "SF Symbols", "symbolEffect"],
  note: "A gallery recipe for exploring SF Symbol effects. Web icons are approximations; use the SwiftUI code in Xcode for native rendering.",
  featured: true,
};

const vibeEntries: ComponentEntry[] = [
  {
    id: "vibe-motion-springs",
    name: "Motion Springs",
    subtitle: "Hover, press and drag interactions with spring-back",
    source: "vibekit",
    sourceLabel: sourceLabels.vibekit,
    category: "Controls",
    symbol: "hand.tap",
    preview: "spring",
    sourcePath: "content/sources/vibekit/MotionTab.swift",
    sourceUrl: `${vibekitSource}/blob/main/VibeKit/MotionTab.swift`,
    code: `Image(systemName: "hand.tap")\n    .scaleEffect(pressed ? 0.9 : hover ? 1.08 : 1.0)\n    .animation(.spring(response: 0.3, dampingFraction: 0.55), value: hover)\n    .animation(.spring(response: 0.25, dampingFraction: 0.5), value: pressed)`,
    previewCode: `import SwiftUI\n\n#Preview("Motion") {\n    MotionTabView()\n}`,
    platforms: "iOS 18+ · Xcode project",
    tags: ["Controls", "Springs", "Gestures"],
    note: "Interactive web study. VibeKit is an Xcode app rather than a SwiftPM library; open the linked source in its project.",
  },
  {
    id: "vibe-typewriter",
    name: "Typewriter Text",
    subtitle: "Monospaced text with a cancellable typing task",
    source: "vibekit",
    sourceLabel: sourceLabels.vibekit,
    category: "Text",
    symbol: "text.cursor",
    preview: "typewriter",
    sourcePath: "content/sources/vibekit/ComponentsTab.swift",
    sourceUrl: `${vibekitSource}/blob/main/VibeKit/ComponentsTab.swift`,
    code: `TypewriterText(text: "Make something feel alive.")`,
    previewCode: `import SwiftUI\n\n#Preview("Typewriter") {\n    TypewriterText(text: "Make something feel alive.")\n}`,
    platforms: "iOS 18+ · Xcode project",
    tags: ["Text", "Async", "Motion"],
    note: "Interactive web study of the VibeKit TypewriterText source.",
  },
  {
    id: "vibe-animated-number",
    name: "Animated Number",
    subtitle: "Duration springs with locale-aware monospaced digits",
    source: "vibekit",
    sourceLabel: sourceLabels.vibekit,
    category: "Text",
    symbol: "number",
    preview: "counter",
    sourcePath: "content/sources/vibekit/AnimatedNumberTab.swift",
    sourceUrl: `${vibekitSource}/blob/main/VibeKit/AnimatedNumberTab.swift`,
    code: `AnimatedNumberTabView()\n\n// The source uses a bounce-0 duration spring and\n// NumberFormatter with tabular monospaced figures.`,
    previewCode: `import SwiftUI\n\n#Preview("AnimatedNumber") {\n    AnimatedNumberTabView()\n}`,
    platforms: "iOS 18+ · Xcode project",
    tags: ["Text", "Numbers", "Springs"],
    note: "Interactive web study. The native source includes ink, ember and ice palettes plus proof-capture controls.",
  },
  {
    id: "vibe-scroll-reveal",
    name: "Scroll Reveal + Symbol Bounce",
    subtitle: "Sticky feature panels with scrollTransition and SF Symbols",
    source: "vibekit",
    sourceLabel: sourceLabels.vibekit,
    category: "Symbols",
    symbol: "person.2.fill",
    preview: "scroll",
    sourcePath: "content/sources/vibekit/ScrollRevealTab.swift",
    sourceUrl: `${vibekitSource}/blob/main/VibeKit/ScrollRevealTab.swift`,
    code: `Image(systemName: active.symbol)\n    .font(.title.weight(.semibold))\n    .foregroundStyle(.white)\n    .symbolEffect(.bounce, value: activeID)`,
    previewCode: `import SwiftUI\n\n#Preview("Scroll Reveal") {\n    ScrollRevealStage()\n}`,
    platforms: "iOS 18+ · Xcode project",
    tags: ["Symbols", "scrollTransition", "SF Symbols"],
    note: "Interactive web study. The native stage pairs scrollTransition with a symbolEffect bounce on the active section.",
  },
];

const motionEntries: ComponentEntry[] = [
  {
    id: "hud-waveform",
    name: "HUD Waveform",
    subtitle: "Vertical bars breathing at staggered phases",
    source: "motionkit",
    sourceLabel: sourceLabels.motionkit,
    category: "HUD",
    symbol: "waveform",
    preview: "waveform",
    sourcePath: "content/sources/motionkit/AndromedaHUDMotion.swift",
    sourceUrl: `${motionkitSource}/AndromedaHUDMotion.swift`,
    code: `AndromedaWaveform(\n    bars: 4,\n    color: AndromedaTheme.primary,\n    height: 14\n)`,
    previewCode: `import SwiftUI\n\n#Preview("Waveform") {\n    AndromedaWaveform(bars: 4, height: 14)\n}`,
    platforms: "iOS 17+ · macOS 14+ · preview kit",
    tags: ["HUD", "TimelineView", "Reduce Motion"],
    note: "Interactive web study. MotionKit is a standalone preview package; its theme shim is replaced when landing in Andromeda.",
    featured: true,
  },
  {
    id: "hud-aura",
    name: "Andromeda Aura",
    subtitle: "A presence-driven field, halo and morphing sigil",
    source: "motionkit",
    sourceLabel: sourceLabels.motionkit,
    category: "HUD",
    symbol: "circle.hexagongrid",
    preview: "aura",
    sourcePath: "content/sources/motionkit/AndromedaHUDAura.swift",
    sourceUrl: `${motionkitSource}/AndromedaHUDAura.swift`,
    code: `AndromedaAuraHUDBar(presence: .thinking)\n\n// Presence drives energy, period, morph depth,\n// tint and an explicit mono status word.`,
    previewCode: `import SwiftUI\n\n#Preview("Aura") {\n    AndromedaAuraHUDBar(presence: .thinking)\n}`,
    platforms: "macOS 14+ · standalone preview",
    tags: ["HUD", "Presence", "Canvas"],
    note: "Interactive web study. The source deliberately keeps status words alongside color and honors Reduce Motion.",
  },
  {
    id: "hud-orbit-dots",
    name: "Orbit Dots",
    subtitle: "Satellites revolving around a still center",
    source: "motionkit",
    sourceLabel: sourceLabels.motionkit,
    category: "HUD",
    symbol: "circle.dotted",
    preview: "orbit",
    sourcePath: "content/sources/motionkit/AndromedaHUDMotion.swift",
    sourceUrl: `${motionkitSource}/AndromedaHUDMotion.swift`,
    code: `AndromedaOrbitDots(size: 32, dots: 3, color: AndromedaTheme.primary)`,
    previewCode: `import SwiftUI\n\n#Preview("Orbit Dots") {\n    AndromedaOrbitDots(size: 32, dots: 3)\n}`,
    platforms: "iOS 17+ · macOS 14+ · preview kit",
    tags: ["HUD", "TimelineView", "Motion"],
    note: "Interactive web study of the deterministic TimelineView primitive.",
  },
  {
    id: "hud-context-meter",
    name: "Context Meter",
    subtitle: "A labelled context window with a category breakdown",
    source: "motionkit",
    sourceLabel: sourceLabels.motionkit,
    category: "HUD",
    symbol: "chart.bar.fill",
    preview: "context",
    sourcePath: "content/sources/motionkit/AndromedaHUDBar.swift",
    sourceUrl: `${motionkitSource}/AndromedaHUDBar.swift`,
    code: `AndromedaContextMeter(\n    used: 39_000,\n    capacity: 64_000,\n    breakdown: .sampleBreakdown\n)`,
    previewCode: `import SwiftUI\n\n#Preview("Context Meter") {\n    AndromedaContextMeter(\n        used: 39_000,\n        capacity: 64_000,\n        breakdown: .sampleBreakdown\n    )\n}`,
    platforms: "macOS 14+ · standalone preview",
    tags: ["HUD", "Data", "Popover"],
    note: "Interactive web study. Sample breakdown rows are explicitly demo data in the Swift source.",
  },
  {
    id: "hud-dream-field",
    name: "Dream Field",
    subtitle: "A deterministic Dream + Memory scene from the Studio hive",
    source: "motionkit",
    sourceLabel: sourceLabels.motionkit,
    category: "HUD",
    symbol: "moon.stars",
    preview: "dream",
    sourcePath: "content/sources/motionkit/AndromedaDreamMemoryScenes.swift",
    sourceUrl: `${motionkitSource}/AndromedaDreamMemoryScenes.swift`,
    code: `AndromedaDreamField()\n\n// Fixed positions and phases keep previews and\n// snapshot captures reproducible.`,
    previewCode: `import SwiftUI\n\n#Preview("Dream Field") {\n    AndromedaDreamField()\n}`,
    platforms: "macOS 14+ · standalone preview",
    tags: ["HUD", "Dream", "Canvas"],
    note: "Interactive web study of the Dream + Memory scene family; not a device recording.",
  },
];

const orionEntries: ComponentEntry[] = [
  {
    id: "orion-palette",
    name: "Orion Palette",
    subtitle: "A ranked launcher with a serif oracle answer and agent-run states",
    source: "orion",
    sourceLabel: sourceLabels.orion,
    category: "macOS",
    symbol: "command",
    preview: "image",
    image: "/orion/palette-answer.png",
    sourcePath: "content/sources/orion/Views.swift",
    sourceUrl: `${orionSource}/blob/main/Sources/OrionKit/Views.swift`,
    code: `let store = Store(scale: 0)
store.runDemo(.answer)

PaletteView(
    store: store,
    vibrancy: false,
    stagger: false,
    plainField: true
)`,
    previewCode: orionPreview("Orion Palette", `let store = Store(scale: 0)
store.runDemo(.answer)
return PaletteView(store: store, vibrancy: false, stagger: false, plainField: true)`),
    platforms: "macOS 14+ · Swift 6 · OrionKit",
    tags: ["macOS", "Launcher", "SwiftUI", "Snapshot"],
    note: "Actual Orion ImageRenderer golden (`palette-answer`), rendered with vibrancy and stagger disabled. Native still frame, not a browser animation; the source repository is private.",
    featured: true,
  },
  {
    id: "orion-notch",
    name: "Orion Notch",
    subtitle: "A 320pt menu-bar pill with clock, glance and a run-state heartbeat",
    source: "orion",
    sourceLabel: sourceLabels.orion,
    category: "HUD",
    symbol: "menubar.rectangle",
    preview: "image",
    image: "/orion/notch-run.png",
    sourcePath: "content/sources/orion/Views.swift",
    sourceUrl: `${orionSource}/blob/main/Sources/OrionKit/Views.swift`,
    code: `let store = Store(scale: 0)
store.runDemo(.run)

NotchView(store: store, stagger: false)`,
    previewCode: orionPreview("Orion Notch", `let store = Store(scale: 0)
store.runDemo(.run)
return NotchView(store: store, stagger: false)`),
    platforms: "macOS 14+ · Swift 6 · OrionKit",
    tags: ["HUD", "Menu bar", "KeyframeAnimator", "Reduce Motion"],
    note: "Actual Orion ImageRenderer golden (`notch-run`) held at the heartbeat rest frame. The native implementation uses KeyframeAnimator and stops ambient loops at rest.",
  },
  {
    id: "orion-toast",
    name: "Orion Toast",
    subtitle: "A completion pill that drops from the notch and draws its checkmark",
    source: "orion",
    sourceLabel: sourceLabels.orion,
    category: "Transitions",
    symbol: "checkmark.circle.fill",
    preview: "image",
    image: "/orion/toast-pill.png",
    sourcePath: "content/sources/orion/Views.swift",
    sourceUrl: `${orionSource}/blob/main/Sources/OrionKit/Views.swift`,
    code: `let store = Store(scale: 0)
store.runDemo(.rest)

ToastView(store: store, stagger: false)`,
    previewCode: orionPreview("Orion Toast", `let store = Store(scale: 0)
store.runDemo(.rest)
return ToastView(store: store, stagger: false)`),
    platforms: "macOS 14+ · Swift 6 · OrionKit",
    tags: ["Toast", "Transitions", "Trim", "Springs"],
    note: "Actual Orion ImageRenderer golden (`toast-pill`). The native view choreographs offset, opacity, checkmark trim and a one-shot hairline; this is its settled still frame.",
  },
  {
    id: "orion-mark",
    name: "Orion Mark",
    subtitle: "Four parallax planes with pointer glints and a rupturing star",
    source: "orion",
    sourceLabel: sourceLabels.orion,
    category: "Visual effects",
    symbol: "sparkles",
    preview: "image",
    image: "/orion/mark-glint-mid.png",
    sourcePath: "content/sources/orion/Mark.swift",
    sourceUrl: `${orionSource}/blob/main/Sources/OrionKit/Mark.swift`,
    code: `OrionMarkView(size: 196, stagger: false)
    .frame(width: 196, height: 196)`,
    previewCode: orionPreview("Orion Mark", `return OrionMarkView(size: 196, stagger: false)
    .frame(width: 196, height: 196)`),
    platforms: "macOS 14+ · Swift 6 · OrionKit",
    tags: ["Parallax", "Canvas", "Glints", "Reduce Motion"],
    note: "Actual Orion golden (`mark-glint-mid`) pins the underlying MarkArt mid-glint. OrionMarkView is the public live wrapper with hover parallax and one-shot glints.",
  },
  {
    id: "orion-constellation",
    name: "Constellation Rank",
    subtitle: "Seeded app stars fly into a ranked column with a drawn trail",
    source: "orion",
    sourceLabel: sourceLabels.orion,
    category: "Transitions",
    symbol: "star.circle.fill",
    preview: "image",
    image: "/orion/constellation-flight.png",
    sourcePath: "content/sources/orion/Constellation.swift",
    sourceUrl: `${orionSource}/blob/main/Sources/OrionKit/Constellation.swift`,
    code: `let origin = Constellation.position(slot: 0, key: "com.apple.Safari")
let target = Constellation.columnPoint(rank: 0)
let point = Constellation.flight(
    from: origin,
    to: target,
    progress: 0.6,
    rank: 0
)`,
    previewCode: orionPreview("Constellation Rank", `let store = Store(scale: 0)
store.runDemo(.idle)
store.type("s")
return ConstellationRankView(store: store, phase: .ranking, stagger: false, frozenProgress: 0.6)
    .background(Color.orionPanel)`),
    platforms: "macOS 14+ · Swift 6 · OrionKit",
    tags: ["Constellation", "Seeded layout", "Ranking", "Springs"],
    note: "Actual Orion golden (`constellation-flight`) pinned at 60% flight. The preview snippet belongs inside OrionKit: ConstellationRankView and its snapshot costume are internal; the public Constellation math is shown in SwiftUI usage.",
  },
  {
    id: "orion-ripple",
    name: "Ripple Landing",
    subtitle: "A palette landing with ring-down water, shock rings and ember specks",
    source: "orion",
    sourceLabel: sourceLabels.orion,
    category: "Visual effects",
    symbol: "water.waves",
    preview: "image",
    image: "/orion/palette-ripple-mid.png",
    sourcePath: "content/sources/orion/Ripple.swift",
    sourceUrl: `${orionSource}/blob/main/Sources/OrionKit/Ripple.swift`,
    code: `let amplitude = RippleLanding.amplitude(at: 0.22)
let wobble = RippleLanding.wobble(at: 0.22)
let ring = RippleLanding.ring(0, at: 0.22)`,
    previewCode: orionPreview("Ripple Landing", `let store = Store(scale: 0)
store.runDemo(.typing)
return PaletteView(store: store, vibrancy: false, stagger: false, plainField: true)
    .rippleLanding(0.22)`),
    platforms: "macOS 14+ · Swift 6 · OrionKit",
    tags: ["Ripple", "Canvas", "Animatable", "One-shot"],
    note: "Actual Orion golden (`palette-ripple-mid`) pinned at 22% progress. The rippleLanding modifier is internal to OrionKit; the public RippleLanding functions expose its deterministic motion math.",
  },
];

const lottieCode = `import LottieHarvestCore\n\nlet searcher = GraphQLSearcher()\nlet animations = await searcher.search("loading", limit: 50)\n\nlet options = HarvesterOptions(\n    root: URL(fileURLWithPath: "./assets", isDirectory: true),\n    concurrency: 12,\n    pullFormat: .both\n)\nlet catalog = await Catalog(\n    fileURL: options.root.appendingPathComponent("catalog.jsonl")\n)\nlet report = try await Harvester.pull(\n    animations,\n    options: options,\n    into: catalog\n)`;

const lottieEntries: ComponentEntry[] = [
  {
    id: "lottie-loading-blue",
    name: "Loading Animation Blue",
    subtitle: "A harvested loading loop by Akshay",
    source: "lottie",
    sourceLabel: sourceLabels.lottie,
    category: "Lottie",
    symbol: "arrow.triangle.2.circlepath",
    preview: "lottie",
    lottie: "/lottie/loading-blue.json",
    sourcePath: "content/sources/lottie/GraphQLSearcher.swift",
    sourceUrl: "https://lottiefiles.com/animation/loading-animation-blue",
    code: lottieCode,
    previewCode: `// LottieHarvest is an asset pipeline, not a SwiftUI player.\n// Open the downloaded .lottie or .json file in your chosen player.\n\n${lottieCode}`,
    platforms: "macOS 14+ · iOS 17+ · asset pipeline",
    tags: ["Lottie", "Loading", "Open asset"],
    note: "Actual Lottie JSON from the open LottieFiles CDN, bundled locally for this gallery. Animation © Akshay.",
    author: "Akshay",
    downloads: 30439,
    featured: true,
  },
  {
    id: "lottie-material-wave",
    name: "Material Wave Loading",
    subtitle: "A harvested material wave by LottieFiles",
    source: "lottie",
    sourceLabel: sourceLabels.lottie,
    category: "Lottie",
    symbol: "water.waves",
    preview: "lottie",
    lottie: "/lottie/material-wave.json",
    sourcePath: "content/sources/lottie/GraphQLSearcher.swift",
    sourceUrl: "https://lottiefiles.com/animation/material-wave-loading",
    code: lottieCode,
    previewCode: `// Use the harvested asset with your Lottie player.\n// This gallery serves the original JSON locally.\n\n${lottieCode}`,
    platforms: "macOS 14+ · iOS 17+ · asset pipeline",
    tags: ["Lottie", "Loading", "Material"],
    note: "Actual Lottie JSON from the open LottieFiles CDN, bundled locally for this gallery. Animation © LottieFiles.",
    author: "LottieFiles",
    downloads: 26801,
  },
  {
    id: "lottie-paperplane",
    name: "Loading 40 · Paperplane",
    subtitle: "A harvested paperplane loop by Jeffrey Christopher",
    source: "lottie",
    sourceLabel: sourceLabels.lottie,
    category: "Lottie",
    symbol: "paperplane.fill",
    preview: "lottie",
    lottie: "/lottie/paperplane.json",
    sourcePath: "content/sources/lottie/GraphQLSearcher.swift",
    sourceUrl: "https://lottiefiles.com/animation/loading-40-paperplane",
    code: lottieCode,
    previewCode: `// Use the harvested asset with your Lottie player.\n// This gallery serves the original JSON locally.\n\n${lottieCode}`,
    platforms: "macOS 14+ · iOS 17+ · asset pipeline",
    tags: ["Lottie", "Loading", "Paperplane"],
    note: "Actual Lottie JSON from the open LottieFiles CDN, bundled locally for this gallery. Animation © Jeffrey Christopher.",
    author: "Jeffrey Christopher",
    downloads: 22446,
  },
];

export const catalog: ComponentEntry[] = [
  studioEntry,
  ...whimsySeeds.map(makeWhimsy),
  ...vibeEntries,
  ...motionEntries,
  ...orionEntries,
  ...lottieEntries,
];

export const categories = ["All", ...Array.from(new Set(catalog.map((entry) => entry.category)))];

export const sources: { id: "all" | SourceId; label: string }[] = [
  { id: "all", label: "All sources" },
  { id: "whimsy", label: "Whimsy UI" },
  { id: "vibekit", label: "VibeKit" },
  { id: "motionkit", label: "HUD MotionKit" },
  { id: "orion", label: "Orion" },
  { id: "lottie", label: "Lottie Harvest" },
  { id: "studio", label: "Studio recipes" },
];

export const accentOptions = [
  { id: "lime", label: "Lime", value: "#d8f878" },
  { id: "cyan", label: "Cyan", value: "#91e6d5" },
  { id: "coral", label: "Coral", value: "#ff9b83" },
  { id: "violet", label: "Violet", value: "#c4b5fd" },
  { id: "amber", label: "Amber", value: "#f5cf70" },
] as const;

export type AccentId = (typeof accentOptions)[number]["id"];

export function getEntry(id: string) {
  return catalog.find((entry) => entry.id === id) ?? studioEntry;
}

export function getSourceCount(source: SourceId) {
  return catalog.filter((entry) => entry.source === source).length;
}
