import Foundation

/// Shared numbers for the comic punch button. The SwiftUI view, the tests and
/// `webports/comicpow-core.mjs` all read these; the web port copies the values.
///
/// Spring neighbourhood, looked up from Justin Finkelman's Sakuga VFX button
/// (MIT) and then rewritten here: that button's squash spring is k = 520 with
/// damping coefficient 15, held at scaleY 0.72, and its lettering spring starts
/// near 0.2 with k = 520 and damping 17. A burst lives about half a second and
/// the chips fall under a few hundred points of gravity. The constants below
/// are original values in that range, on ``WhimsySpring``'s 1/240 s stepper.
public enum ComicPowTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let defaultTitle = "PUNCH!"
    public static let defaultWords = ["POW!", "BAM!", "ZAP!"]
    public static let defaultSeed: UInt64 = 0xC0FF_EE52

    public static let buttonX = 95.0
    public static let buttonY = 368.0
    public static let buttonWidth = 200.0
    public static let buttonHeight = 64.0
    public static let corner = 10.0
    public static let inkWidth = 5.0
    public static let shadowOffset = Vec2(8, 9)
    public static let labelSize = 26.0

    public static var buttonRect: ComicRect {
        ComicRect(x: buttonX, y: buttonY, width: buttonWidth, height: buttonHeight)
    }

    public static var buttonCenter: Vec2 {
        Vec2(buttonX + buttonWidth / 2, buttonY + buttonHeight / 2)
    }

    /// Squash spring. k is 22² so the damping coefficient is exact.
    /// ζ = 0.25 overshoots on the way back to rest.
    public static let squashStiffness = 484.0
    public static let squashDamping = 0.25
    /// Held scaleY. scaleX is `1 + (1 - scaleY) * wide`, so the button gets wider as it flattens.
    public static let squashY = 0.7
    public static let wide = 1.15
    public static let settleTolerance = 0.0015

    /// Word pop. k is 14². It starts small and runs past 1.
    public static let wordStiffness = 196.0
    public static let wordDamping = 0.25
    public static let wordStart = 0.22
    public static let wordLife = 0.72
    public static let wordAppear = 0.06
    public static let wordFade = 0.56
    public static let wordRestRotation = -0.16
    public static let wordOffset = Vec2(8, -114)

    /// Rotation spring. k is 16² and ζ = 0.5, so it settles without a second spin.
    public static let spinStiffness = 256.0
    public static let spinDamping = 0.5

    public static let burstLife = 0.58
    public static let burstGrow = 0.12
    public static let burstFade = 0.34
    public static let burstAppear = 0.04
    public static let burstOuter = 98.0
    public static let burstInnerRatio = 0.46
    public static let burstSpikes = 14
    public static let outerJitter = (low: 0.86, high: 1.12)
    public static let innerJitter = (low: 0.90, high: 1.08)

    public static let rayCount = 8
    public static let rayJitter = 0.18
    public static let rayInner = (low: 22.0, high: 40.0)
    public static let rayOuter = (low: 78.0, high: 128.0)
    public static let rayWidth = (low: 2.2, high: 4.4)

    public static let debrisCount = 7
    public static let debrisGravity = 860.0
    public static let debrisLife = 0.86
    public static let debrisLifeJitter = (low: 0.78, high: 1.0)
    public static let debrisSpeed = (low: 150.0, high: 290.0)
    public static let debrisRadius = (low: 3.2, high: 6.2)
    /// Opacity stays up until this fraction of a mote's life, then falls to 0.
    public static let debrisFade = 0.55

    public static let smokeLife = 0.8
    public static let smokeFade = 0.42
    public static let smokeAppear = 0.08
    public static let smokeGrow = 0.18
    public static let smokeDrift = Vec2(14, -46)
    public static let smokeOrigin = Vec2(46, -18)
    public static let smokeLobes = 5
    public static let smokeCenterRadius = 16.0

    public static let shakeDuration = 0.3
    public static let shakeAmplitude = 4.4
    public static let shakeOmega = 48.0
    public static let shakePhase = 0.8
    public static let shakeY = 0.38

    /// The whole cast is gone after this. It covers the longest mote life.
    public static let effectLife = 0.92

    /// Reduce Motion holds a still burst and word, then fades them.
    public static let reduceDuration = 0.36

    public static let halftoneSpacing = 6.5
    public static let halftoneDot = 1.65

    public static let wordmark = "COMIC"
    public static let caption = "INK"
    public static let wordmarkY = 132.0
    public static let captionY = 164.0

    public static let backgroundTop = ComicRGB(0.98, 0.94, 0.86)
    public static let backgroundBottom = ComicRGB(0.93, 0.84, 0.68)
    public static let buttonFill = ComicRGB(0.98, 0.78, 0.08)
    public static let halftoneInk = ComicRGB(0.72, 0.12, 0.08)
    public static let ink = ComicRGB(0.09, 0.07, 0.06)
    public static let burstFill = ComicRGB(0.92, 0.16, 0.13)
    public static let smokeFill = ComicRGB(0.78, 0.76, 0.72)
    public static let smokeInk = ComicRGB(0.28, 0.24, 0.22)
    public static let wordFill = ComicRGB(0.99, 0.98, 0.96)
    public static let wordInk = ComicRGB(0.08, 0.06, 0.05)
    public static let wordmarkColor = ComicRGB(0.12, 0.09, 0.08)
    public static let captionColor = ComicRGB(0.35, 0.24, 0.18)

    public static let accessibilityHint = "Punches the page."

    public static func cleanedTitle(_ title: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? defaultTitle : trimmed
    }

    public static func cleanedWords(_ words: [String]) -> [String] {
        let kept = words.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return kept.isEmpty ? defaultWords : kept
    }
}

/// One sRGB colour. Channels are 0…1. The canvas port copies the same triples.
public struct ComicRGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

/// A rectangle in scene points, y down. The core stays off CoreGraphics.
public struct ComicRect: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }
}
