import Foundation
import WhimsyCore

public enum MotionTextUnit: String, Equatable, Sendable {
    case character, word
}

public enum MotionText {
    /// Extended grapheme clusters. Emoji sequences and combining accents stay whole.
    public static func graphemes(_ text: String) -> [String] {
        text.map { String($0) }
    }

    /// Words split on whitespace. A grapheme is never divided.
    public static func words(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        for glyph in graphemes(text) {
            if glyph.unicodeScalars.allSatisfy({ CharacterSet.whitespacesAndNewlines.contains($0) }) {
                if !current.isEmpty {
                    result.append(current)
                    current = ""
                }
            } else {
                current.append(glyph)
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    public static func segments(_ text: String, unit: MotionTextUnit) -> [String] {
        switch unit {
        case .character: graphemes(text)
        case .word: words(text)
        }
    }
}

public enum MotionStagger {
    /// Start delays, index 0 first. A negative amount is treated as 0.
    public static func delays(count: Int, amount: Double) -> [Double] {
        guard count > 0 else { return [] }
        let step = amount.isFinite ? max(amount, 0) : 0
        return (0..<count).map { Double($0) * step }
    }

    /// 0 before the unit's delay, 1 after `duration` seconds of reveal.
    public static func progress(index: Int, time: Double, amount: Double, duration: Double) -> Double {
        let start = Double(max(index, 0)) * (amount.isFinite ? max(amount, 0) : 0)
        let span = max(duration.isFinite ? duration : 0, 0.000_1)
        let t = time.isFinite ? time : 0
        return motionClamp((t - start) / span, 0, 1)
    }
}

public enum MotionRevealPreset: String, Equatable, Sendable, CaseIterable {
    case fade, blur, slide, scale, fadeInBlur

    public var spokenName: String {
        switch self {
        case .fade: "Fade"
        case .blur: "Blur"
        case .slide: "Slide"
        case .scale: "Scale"
        case .fadeInBlur: "Fade in blur"
        }
    }
}

public struct RevealPose: Equatable, Sendable {
    public var opacity: Double
    public var blur: Double
    public var offsetY: Double
    public var scale: Double

    public init(opacity: Double, blur: Double, offsetY: Double, scale: Double) {
        self.opacity = opacity
        self.blur = blur
        self.offsetY = offsetY
        self.scale = scale
    }

    public static let shown = RevealPose(opacity: 1, blur: 0, offsetY: 0, scale: 1)
}

public enum MotionReveal {
    public static func pose(_ preset: MotionRevealPreset, progress: Double) -> RevealPose {
        let p = motionClamp(progress.isFinite ? progress : 1, 0, 1)
        switch preset {
        case .fade:
            return RevealPose(opacity: p, blur: 0, offsetY: 0, scale: 1)
        case .blur:
            return RevealPose(opacity: 1, blur: (1 - p) * 14, offsetY: 0, scale: 1)
        case .slide:
            return RevealPose(opacity: p, blur: 0, offsetY: (1 - p) * 14, scale: 1)
        case .scale:
            return RevealPose(opacity: p, blur: 0, offsetY: 0, scale: 0.82 + 0.18 * p)
        case .fadeInBlur:
            return RevealPose(opacity: p, blur: (1 - p) * 10, offsetY: (1 - p) * 6, scale: 1)
        }
    }
}

public enum MotionScramble {
    public static func resolvedCount(count: Int, step: Int, steps: Int) -> Int {
        if count <= 0 { return 0 }
        if steps <= 0 || step >= steps { return count }
        if step <= 0 { return 0 }
        return min(count, (step * count) / steps)
    }

    /// Fisher–Yates order driven by `SeededRandom`, so a seed replays.
    public static func resolveOrder(count: Int, seed: UInt64) -> [Int] {
        guard count > 0 else { return [] }
        var order = Array(0..<count)
        if count == 1 { return order }
        var rng = SeededRandom(seed: seed)
        var i = count - 1
        while i > 0 {
            let j = Int(rng.next() % UInt64(i + 1))
            order.swapAt(i, j)
            i -= 1
        }
        return order
    }

    public static func glyph(seed: UInt64, step: Int, index: Int) -> String {
        let alphabet = Array(MotionKitTuning.scrambleAlphabet)
        guard !alphabet.isEmpty else { return "" }
        let safeStep = UInt64(max(step, 0))
        let safeIndex = UInt64(max(index, 0))
        let mixed = seed
            &+ safeStep &* 0x9E37_79B9_7F4A_7C15
            &+ safeIndex &* 0xBF58_476D_1CE4_E5B9
        var rng = SeededRandom(seed: mixed)
        let pick = Int(rng.next() % UInt64(alphabet.count))
        return String(alphabet[pick])
    }

    public static func frame(target: String, step: Int, steps: Int, seed: UInt64) -> String {
        let glyphs = MotionText.graphemes(target)
        if glyphs.isEmpty { return "" }
        let order = resolveOrder(count: glyphs.count, seed: seed)
        let lockedCount = resolvedCount(count: glyphs.count, step: step, steps: steps)
        let locked = Set(order.prefix(lockedCount))
        var out = ""
        for (index, character) in glyphs.enumerated() {
            if locked.contains(index) || isSpace(character) {
                out.append(character)
            } else {
                out.append(Self.glyph(seed: seed, step: max(step, 0), index: index))
            }
        }
        return out
    }

    /// Frames from step 0 through `steps`. The last frame is `target`.
    public static func sequence(target: String, steps: Int, seed: UInt64) -> [String] {
        let count = max(steps, 0)
        return (0...count).map { frame(target: target, step: $0, steps: count, seed: seed) }
    }

    private static func isSpace(_ glyph: String) -> Bool {
        !glyph.isEmpty && glyph.unicodeScalars.allSatisfy { CharacterSet.whitespacesAndNewlines.contains($0) }
    }
}

public struct MorphSpan: Equatable, Sendable {
    public enum Kind: String, Equatable, Sendable {
        case persist, enter, exit
    }

    public var kind: Kind
    public var glyph: String
    /// Source grapheme index, or -1 when the glyph is entering.
    public var source: Int
    /// Destination grapheme index, or -1 when the glyph is leaving.
    public var destination: Int

    public init(kind: Kind, glyph: String, source: Int, destination: Int) {
        self.kind = kind
        self.glyph = glyph
        self.source = source
        self.destination = destination
    }
}

public enum MotionMorph {
    /// Greedy left-to-right match. Shared graphemes persist, leftovers exit, new ones enter.
    /// Order is persists (source order), exits (source order), enters (destination order).
    public static func diff(from source: String, to destination: String) -> [MorphSpan] {
        let fromGlyphs = MotionText.graphemes(source)
        let toGlyphs = MotionText.graphemes(destination)
        var used = Array(repeating: false, count: toGlyphs.count)
        var persists: [MorphSpan] = []
        var exits: [MorphSpan] = []
        for (index, glyph) in fromGlyphs.enumerated() {
            if let match = toGlyphs.enumerated().first(where: { !used[$0.offset] && $0.element == glyph })?.offset {
                used[match] = true
                persists.append(MorphSpan(kind: .persist, glyph: glyph, source: index, destination: match))
            } else {
                exits.append(MorphSpan(kind: .exit, glyph: glyph, source: index, destination: -1))
            }
        }
        var enters: [MorphSpan] = []
        for (index, glyph) in toGlyphs.enumerated() where !used[index] {
            enters.append(MorphSpan(kind: .enter, glyph: glyph, source: -1, destination: index))
        }
        return persists + exits + enters
    }
}
