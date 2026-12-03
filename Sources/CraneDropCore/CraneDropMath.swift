import Foundation

/// Pendulum trig, the word slot, and the crane lattice.
/// The sine and arctangent polynomials are the ones the web port copies, so a traced angle matches.
public enum CraneMath {
    public static let pi = Double.pi
    public static let twoPi = 2 * Double.pi
    public static let halfPi = Double.pi / 2
    static let invTwoPi = 1 / (2 * Double.pi)

    /// sin(x), reduced to [-π/2, π/2], then a Taylor polynomial to x¹⁷.
    public static func sin(_ x: Double) -> Double {
        if x == 0 { return 0 }
        guard x.isFinite else { return 0 }
        let k = (x * invTwoPi + 0.5).rounded(.down)
        var r = x - k * twoPi
        if r > halfPi { r = Double.pi - r } else if r < -halfPi { r = -Double.pi - r }
        let r2 = r * r
        var p = 1.0 / 355_687_428_096_000.0
        p = -1.0 / 1_307_674_368_000.0 + r2 * p
        p = 1.0 / 6_227_020_800.0 + r2 * p
        p = -1.0 / 39_916_800.0 + r2 * p
        p = 1.0 / 362_880.0 + r2 * p
        p = -1.0 / 5040.0 + r2 * p
        p = 1.0 / 120.0 + r2 * p
        p = -1.0 / 6.0 + r2 * p
        p = 1.0 + r2 * p
        return r * p
    }

    public static func cos(_ x: Double) -> Double {
        if x == 0 { return 1 }
        return sin(x + halfPi)
    }

    /// atan(x). Three half-angle reductions, then the odd Taylor series through x²³.
    /// Swift and the canvas port share this, so a dragged angle does not depend on libm.
    public static func atan(_ x: Double) -> Double {
        guard x.isFinite else {
            if x > 0 { return halfPi }
            if x < 0 { return -halfPi }
            return 0
        }
        let negative = x < 0
        var z = abs(x)
        var complement = false
        if z > 1 {
            z = 1 / z
            complement = true
        }
        for _ in 0..<3 {
            let denom = 1 + (1 + z * z).squareRoot()
            z /= denom
        }
        let z2 = z * z
        var p = -1.0 / 23.0
        p = 1.0 / 21.0 + z2 * p
        p = -1.0 / 19.0 + z2 * p
        p = 1.0 / 17.0 + z2 * p
        p = -1.0 / 15.0 + z2 * p
        p = 1.0 / 13.0 + z2 * p
        p = -1.0 / 11.0 + z2 * p
        p = 1.0 / 9.0 + z2 * p
        p = -1.0 / 7.0 + z2 * p
        p = 1.0 / 5.0 + z2 * p
        p = -1.0 / 3.0 + z2 * p
        p = 1 + z2 * p
        var angle = z * p * 8
        if complement { angle = halfPi - angle }
        return negative ? -angle : angle
    }

    public static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double { min(max(x, lo), hi) }

    public static func clamp01(_ x: Double) -> Double { clamp(x, 0, 1) }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    public static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let span = edge1 - edge0
        let t = span == 0 ? (x < edge0 ? 0 : 1) : clamp01((x - edge0) / span)
        return t * t * (3 - 2 * t)
    }

    /// 1 − (1 − t)³. Counters and the band use this.
    public static func easeOutCubic(_ t: Double) -> Double {
        let v = 1 - clamp01(t)
        return 1 - v * v * v
    }
}

/// Uppercase letters and digits, at most eight. Anything else becomes ONYX.
public enum CraneWord {
    public static func glyphs(of word: String) -> [String] {
        var out: [String] = []
        for scalar in word.uppercased().unicodeScalars {
            let value = scalar.value
            let letter = value >= 65 && value <= 90
            let digit = value >= 48 && value <= 57
            if letter || digit {
                out.append(String(scalar))
                if out.count == CraneTuning.maxGlyphs { break }
            }
        }
        return out.isEmpty ? CraneTuning.fallbackWord : out
    }

    /// The first O, otherwise the middle glyph.
    public static func stoneIndex(_ glyphs: [String]) -> Int {
        if let found = glyphs.firstIndex(of: "O") { return found }
        guard !glyphs.isEmpty else { return 0 }
        return glyphs.count / 2
    }

    /// Largest cell that keeps every glyph between the mast clearance and the right inset,
    /// with the stone centre at least 64 points clear of the mast. ONYX still uses the full cell.
    public static func fittedCell(count: Int, stoneIndex: Int) -> Double {
        let n = Double(max(count, 1))
        let right = CraneTuning.sceneWidth - 16
        let widthLimit = (right - CraneTuning.wordClear) / n
        let afterStone = n - Double(stoneIndex) - 0.5
        let stoneLimit = (right - (CraneTuning.mastX + 64)) / afterStone
        return min(CraneTuning.cellWidth, min(widthLimit, stoneLimit))
    }

    public static func layout(word: String) -> CraneLayout {
        let glyphs = glyphs(of: word)
        let count = glyphs.count
        let index = stoneIndex(glyphs)
        let cell = fittedCell(count: count, stoneIndex: index)
        let width = Double(count) * cell
        var origin = (CraneTuning.sceneWidth - width) / 2
        if origin < CraneTuning.wordClear { origin = CraneTuning.wordClear }
        if origin + width > CraneTuning.sceneWidth - 16 {
            origin = CraneTuning.sceneWidth - 16 - width
        }
        var stoneX = origin + (Double(index) + 0.5) * cell
        let minStone = CraneTuning.mastX + 64
        if stoneX < minStone {
            origin += minStone - stoneX
            stoneX = minStone
        }
        let stoneY = CraneTuning.wordTop + CraneTuning.cellHeight / 2
        var letters: [CraneLetter] = []
        for (offset, glyph) in glyphs.enumerated() {
            let rect = CraneRect(
                x: origin + Double(offset) * cell,
                y: CraneTuning.wordTop,
                width: cell,
                height: CraneTuning.cellHeight
            )
            letters.append(CraneLetter(glyph: glyph, rect: rect, isStone: offset == index))
        }
        let text = glyphs.joined()
        return CraneLayout(
            text: text,
            letters: letters,
            stoneIndex: index,
            slot: Vec2(stoneX, stoneY)
        )
    }

    public static func marqueeLine(_ items: [String]) -> String {
        let parts = items.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let used = parts.isEmpty ? CraneTuning.marquee : parts
        return used.joined(separator: " o ")
    }

    /// Width of one marquee glyph at 13-point semibold, plus a shared tracking of 0.4.
    /// A narrow I keeps its own advance, so a word does not open a gap after it.
    /// The separator `o` and the word space are the only wide pauses.
    public static func marqueeAdvance(_ character: Character) -> Double {
        switch character {
        case "A": return 9.85
        case "B": return 8.96
        case "C": return 9.98
        case "D": return 9.79
        case "E": return 8.28
        case "F": return 8.04
        case "G": return 10.13
        case "H": return 10.09
        case "I": return 3.99
        case "J": return 7.93
        case "K": return 9.54
        case "L": return 7.74
        case "M": return 12.38
        case "N": return 10.28
        case "O": return 10.38
        case "P": return 8.79
        case "Q": return 10.45
        case "R": return 8.88
        case "S": return 8.85
        case "T": return 8.98
        case "U": return 9.96
        case "V": return 9.85
        case "W": return 13.67
        case "X": return 9.76
        case "Y": return 9.68
        case "Z": return 8.88
        case " ": return 4.20
        case "o": return 8.00
        default: return 9.80
        }
    }

    public static func marqueeSpan(_ text: String) -> Double {
        text.reduce(0) { $0 + marqueeAdvance($1) }
    }
}

public struct CraneLetter: Equatable, Sendable {
    public var glyph: String
    public var rect: CraneRect
    public var isStone: Bool

    public init(glyph: String, rect: CraneRect, isStone: Bool) {
        self.glyph = glyph
        self.rect = rect
        self.isStone = isStone
    }
}

public struct CraneLayout: Equatable, Sendable {
    public var text: String
    public var letters: [CraneLetter]
    public var stoneIndex: Int
    public var slot: Vec2

    public init(text: String, letters: [CraneLetter], stoneIndex: Int, slot: Vec2) {
        self.text = text
        self.letters = letters
        self.stoneIndex = stoneIndex
        self.slot = slot
    }
}

/// A vein in block-local units, about −0.5…0.5, so it travels with the stone.
public struct CraneVein: Equatable, Sendable {
    public var x0: Double
    public var y0: Double
    public var x1: Double
    public var y1: Double

    public init(x0: Double, y0: Double, x1: Double, y1: Double) {
        self.x0 = x0
        self.y0 = y0
        self.x1 = x1
        self.y1 = y1
    }
}

public enum CraneRole: Int, Equatable, Sendable {
    case mast = 0
    case jib = 1
    case cable = 2
    case hook = 3
}

public struct CraneSegment: Equatable, Sendable {
    public var x1: Double
    public var y1: Double
    public var x2: Double
    public var y2: Double
    public var role: CraneRole

    public init(x1: Double, y1: Double, x2: Double, y2: Double, role: CraneRole) {
        self.x1 = x1
        self.y1 = y1
        self.x2 = x2
        self.y2 = y2
        self.role = role
    }
}

/// The tower, the jib and the cables, as line segments. No stored mesh: every frame is this function.
public enum CraneLattice {
    public static func segments(jibAngle: Double, trolley: Double, reach jibReach: Double, block: Vec2, scale: Double = 1) -> [CraneSegment] {
        var out: [CraneSegment] = []
        let top = CraneTuning.mastTopY
        let base = CraneTuning.mastBaseY
        let half = CraneTuning.mastHalf
        let mastX = CraneTuning.mastX
        let left = mastX - half
        let right = mastX + half
        out.append(CraneSegment(x1: left, y1: top, x2: left, y2: base, role: .mast))
        out.append(CraneSegment(x1: right, y1: top, x2: right, y2: base, role: .mast))
        let bays = CraneTuning.mastBays
        let bayH = (base - top) / Double(bays)
        for index in 0..<bays {
            let y0 = top + Double(index) * bayH
            let y1 = y0 + bayH
            out.append(CraneSegment(x1: left, y1: y1, x2: right, y2: y1, role: .mast))
            out.append(CraneSegment(x1: left, y1: y0, x2: right, y2: y1, role: .mast))
            out.append(CraneSegment(x1: right, y1: y0, x2: left, y2: y1, role: .mast))
        }
        let peakY = top - CraneTuning.peak
        out.append(CraneSegment(x1: mastX, y1: top, x2: mastX, y2: peakY, role: .mast))

        let angle = jibAngle
        let dir = Vec2(CraneMath.cos(angle), CraneMath.sin(angle))
        let normal = Vec2(-dir.y, dir.x)
        let root = Vec2(mastX, top)
        let reach = max(CraneTuning.jibLength, max(jibReach, trolley + 48))
        let tip = root + dir * reach
        let depth = CraneTuning.jibDepth
        let topRoot = root + normal * (-depth / 2)
        let botRoot = root + normal * (depth / 2)
        let topTip = tip + normal * (-depth / 2)
        let botTip = tip + normal * (depth / 2)
        out.append(CraneSegment(x1: topRoot.x, y1: topRoot.y, x2: topTip.x, y2: topTip.y, role: .jib))
        out.append(CraneSegment(x1: botRoot.x, y1: botRoot.y, x2: botTip.x, y2: botTip.y, role: .jib))
        out.append(CraneSegment(x1: mastX, y1: peakY, x2: topTip.x, y2: topTip.y, role: .jib))
        let jibBays = CraneTuning.jibBays
        for index in 0..<jibBays {
            let u0 = Double(index) / Double(jibBays)
            let u1 = Double(index + 1) / Double(jibBays)
            let a = topRoot + (topTip - topRoot) * u0
            let c = topRoot + (topTip - topRoot) * u1
            let d = botRoot + (botTip - botRoot) * u1
            out.append(CraneSegment(x1: c.x, y1: c.y, x2: d.x, y2: d.y, role: .jib))
            out.append(CraneSegment(x1: a.x, y1: a.y, x2: d.x, y2: d.y, role: .jib))
        }

        let back = root + dir * (-CraneTuning.counterLength)
        let backTop = back + normal * (-depth / 2)
        let backBot = back + normal * (depth / 2)
        out.append(CraneSegment(x1: topRoot.x, y1: topRoot.y, x2: backTop.x, y2: backTop.y, role: .jib))
        out.append(CraneSegment(x1: botRoot.x, y1: botRoot.y, x2: backBot.x, y2: backBot.y, role: .jib))
        for index in 0..<CraneTuning.counterBays {
            let u0 = Double(index) / Double(CraneTuning.counterBays)
            let u1 = Double(index + 1) / Double(CraneTuning.counterBays)
            let a = topRoot + (backTop - topRoot) * u0
            let d = botRoot + (backBot - botRoot) * u1
            let c = topRoot + (backTop - topRoot) * u1
            let e = botRoot + (backBot - botRoot) * u1
            out.append(CraneSegment(x1: c.x, y1: c.y, x2: e.x, y2: e.y, role: .jib))
            out.append(CraneSegment(x1: a.x, y1: a.y, x2: d.x, y2: d.y, role: .jib))
        }

        let cabLeft = mastX - 8
        let cabRight = mastX + 18
        let cabBottom = top + 24
        out.append(CraneSegment(x1: cabLeft, y1: top, x2: cabRight, y2: top, role: .mast))
        out.append(CraneSegment(x1: cabRight, y1: top, x2: cabRight, y2: cabBottom, role: .mast))
        out.append(CraneSegment(x1: cabRight, y1: cabBottom, x2: cabLeft, y2: cabBottom, role: .mast))
        out.append(CraneSegment(x1: cabLeft, y1: cabBottom, x2: cabLeft, y2: top, role: .mast))

        let pivot = root + dir * trolley
        let alongTop = topRoot + dir * trolley
        let alongBot = botRoot + dir * trolley
        out.append(CraneSegment(x1: alongTop.x, y1: alongTop.y, x2: alongBot.x, y2: alongBot.y, role: .jib))

        let hook = Vec2(block.x, block.y - CraneTuning.blockHeight / 2 * scale - 8 * scale)
        let fallA = pivot + dir * 4.5
        let fallB = pivot - dir * 4.5
        out.append(CraneSegment(x1: fallA.x, y1: fallA.y, x2: hook.x, y2: hook.y, role: .cable))
        out.append(CraneSegment(x1: fallB.x, y1: fallB.y, x2: hook.x, y2: hook.y, role: .cable))
        let hookBottom = hook.y + 10 * scale
        out.append(CraneSegment(x1: hook.x - 7 * scale, y1: hook.y + 2 * scale, x2: hook.x - 7 * scale, y2: hookBottom, role: .hook))
        out.append(CraneSegment(x1: hook.x - 7 * scale, y1: hookBottom, x2: hook.x + 7 * scale, y2: hookBottom, role: .hook))
        out.append(CraneSegment(x1: hook.x + 7 * scale, y1: hookBottom, x2: hook.x + 7 * scale, y2: hook.y + 2 * scale, role: .hook))
        return out
    }
}

/// A damped pendulum on a cable whose length eases toward a target.
/// θ = 0 hangs straight down. Mass is 1. The integrator is semi-implicit Euler at 1/240 s.
public struct CranePendulum: Equatable, Sendable {
    public private(set) var theta: Double
    public private(set) var omega: Double
    public private(set) var length: Double
    public private(set) var clock: Double
    public var damping: Double

    private var tweenFrom: Double
    private var tweenTo: Double
    private var tweenStart: Double
    private var tweenDuration: Double

    public init(theta: Double, omega: Double, length: Double, damping: Double = CraneTuning.damping) {
        let safe = max(length, CraneTuning.minLength)
        self.theta = theta
        self.omega = omega
        self.length = safe
        self.clock = 0
        self.damping = max(damping, 0)
        tweenFrom = safe
        tweenTo = safe
        tweenStart = 0
        tweenDuration = 1
    }

    /// Kinetic plus gravitational, with the bottom of the swing as zero.
    /// A fixed length and a positive damping make this fall.
    public var energy: Double {
        let cable = max(length, CraneTuning.minLength)
        let speed = cable * omega
        let kinetic = 0.5 * speed * speed
        let potential = CraneTuning.gravity * cable * (1 - CraneMath.cos(theta))
        return kinetic + potential
    }

    public func near(_ target: Double, slack: Double = CraneTuning.lengthSlack) -> Bool {
        abs(length - target) <= slack
    }

    /// Ease `length` from where it is now to `target` over `duration` seconds.
    public mutating func tweenLength(to target: Double, duration: Double) {
        tweenFrom = length
        tweenTo = max(target, CraneTuning.minLength)
        tweenStart = clock
        tweenDuration = max(duration, 1e-4)
    }

    public mutating func snap(theta: Double, omega: Double, length: Double) {
        let safe = max(length, CraneTuning.minLength)
        self.theta = theta
        self.omega = omega
        self.length = safe
        tweenFrom = safe
        tweenTo = safe
        tweenStart = clock
        tweenDuration = 1
    }

    /// Advances the clock only. Used once the block is seated, so the marquee can keep moving.
    public mutating func advance(_ h: Double) {
        guard h.isFinite, h > 0 else { return }
        clock += h
    }

    /// Advances by `dt` seconds. A stalled frame is clamped to ``CraneTuning/maxFrame``.
    /// `drive` holds the angle (a drag). Nil integrates the damped pendulum.
    public mutating func step(_ dt: Double, drive: Double? = nil) {
        guard dt.isFinite, dt > 0 else { return }
        var remaining = min(dt, CraneTuning.maxFrame)
        while remaining > 1e-12 {
            let h = min(remaining, CraneTuning.substep)
            substep(h, drive: drive)
            remaining -= h
        }
    }

    public mutating func substep(_ h: Double, drive: Double?) {
        guard h.isFinite, h > 0 else { return }
        clock += h
        let uRaw = (clock - tweenStart) / tweenDuration
        let u = CraneMath.clamp01(uRaw)
        let inside = uRaw > 0 && uRaw < 1
        let shaped = u * u * (3 - 2 * u)
        length = tweenFrom + (tweenTo - tweenFrom) * shaped
        let slope = 6 * u * (1 - u)
        let ldot = inside ? (tweenTo - tweenFrom) * slope / tweenDuration : 0

        if let drive {
            let next = CraneMath.clamp(drive, -CraneTuning.maxAngle, CraneTuning.maxAngle)
            let previous = theta
            theta = next
            omega = CraneMath.clamp((next - previous) / h, -CraneTuning.omegaCap, CraneTuning.omegaCap)
            return
        }

        let cable = max(length, CraneTuning.minLength)
        let accel = -2 * (ldot / cable) * omega - (CraneTuning.gravity / cable) * CraneMath.sin(theta) - damping * omega
        omega += accel * h
        omega = CraneMath.clamp(omega, -CraneTuning.omegaCap, CraneTuning.omegaCap)
        theta += omega * h
        if theta > CraneTuning.maxAngle {
            theta = CraneTuning.maxAngle
            if omega > 0 { omega = 0 }
        } else if theta < -CraneTuning.maxAngle {
            theta = -CraneTuning.maxAngle
            if omega < 0 { omega = 0 }
        }
    }
}
