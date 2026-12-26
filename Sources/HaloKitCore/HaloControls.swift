import Foundation

public enum HaloControlID: Int, CaseIterable, Sendable, Equatable {
    case glowSwitch = 1
    case glowSearch = 2
    case glowUpload = 3
    case glowSlider = 4
    case holoPass = 5
    case glowStepper = 6
    case glowRating = 7
    case glowSegmented = 8
    case glowFocus = 9

    public var caption: String {
        switch self {
        case .glowSwitch: "01 Glow Switch"
        case .glowSearch: "02 Glow Search"
        case .glowUpload: "03 Glow Upload"
        case .glowSlider: "04 Glow Slider"
        case .holoPass: "05 Holo Pass"
        case .glowStepper: "06 Glow Stepper"
        case .glowRating: "07 Glow Rating"
        case .glowSegmented: "08 Glow Segmented"
        case .glowFocus: "09 Glow Focus"
        }
    }

    public var column: Int { (rawValue - 1) % HaloTuning.columns }
    public var row: Int { (rawValue - 1) / HaloTuning.columns }
}

public struct HaloCellFrame: Equatable, Sendable {
    public var id: HaloControlID
    public var caption: String
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var captionY: Double

    public static func grid() -> [HaloCellFrame] {
        HaloControlID.allCases.map { id in
            let x = HaloTuning.marginX + Double(id.column) * (HaloTuning.cellWidth + HaloTuning.gapX)
            let y = HaloTuning.gridTop + Double(id.row) * (HaloTuning.cellHeight + HaloTuning.gapY)
            return HaloCellFrame(
                id: id,
                caption: id.caption,
                x: x,
                y: y,
                width: HaloTuning.cellWidth,
                height: HaloTuning.controlHeight,
                captionY: y + HaloTuning.controlHeight + HaloTuning.captionGap
            )
        }
    }
}

public struct HaloSwitchState: Equatable, Sendable {
    public var isOn: Bool
    public var title: String

    public init(isOn: Bool = false, title: String = HaloTuning.switchTitle) {
        self.isOn = isOn
        self.title = title
    }

    public mutating func toggle() { isOn.toggle() }

    public var knobFraction: Double { isOn ? 1 : 0 }
    public var spokenValue: String { isOn ? "On" : "Off" }
    public var isActive: Bool { isOn }
}

public struct HaloSearchState: Equatable, Sendable {
    public var text: String
    public var focused: Bool
    public var prompt: String

    public init(text: String = "", focused: Bool = false, prompt: String = HaloTuning.searchPrompt) {
        self.text = text
        self.focused = focused
        self.prompt = prompt
    }

    public var isActive: Bool { focused || !text.isEmpty }

    public var spokenValue: String {
        if text.isEmpty { return focused ? "Editing" : "Empty" }
        return text
    }
}

public struct HaloUploadState: Equatable, Sendable {
    public var progress: Double
    public var filename: String

    public init(progress: Double, filename: String = HaloTuning.uploadFilename) {
        self.progress = progress
        self.filename = filename
    }

    public var clamped: Double { HaloMath.clamp01(progress.isFinite ? progress : 0) }

    public var percent: Int {
        Int((clamped * 100).rounded(.toNearestOrAwayFromZero))
    }

    public var percentLabel: String { "\(percent)%" }

    public var spokenValue: String { "\(filename), \(percent) percent" }

    /// Point on the top edge of the bar. `progress` 0 is the left end of the straight top.
    public func head(width: Double, height: Double, radius: Double) -> HaloPoint {
        HaloStroke.topPoint(fraction: clamped, width: width, height: height, radius: radius)
    }
}

public struct HaloSliderState: Equatable, Sendable {
    public var value: Double

    public init(value: Double) {
        self.value = value
    }

    public var clamped: Double { HaloMath.clamp(value.isFinite ? value : 0, 0, HaloTuning.sliderMax) }
    public var fraction: Double { clamped / HaloTuning.sliderMax }

    public var readout: String {
        String(Int(clamped.rounded(.toNearestOrAwayFromZero)))
    }

    public var spokenValue: String { readout }

    /// Trail length along the track, as a fraction. It stops at the left end.
    public func trail(haloLength: Double) -> Double {
        let length = HaloMath.clamp(haloLength, HaloTuning.minHaloLength, HaloTuning.maxHaloLength)
        return max(0, fraction - length)
    }
}

public struct HaloCardState: Equatable, Sendable {
    public var title: String
    public var chip: String
    public var tiltX: Double
    public var tiltY: Double
    public var tiltReactive: Bool

    public init(
        title: String = HaloTuning.cardTitle,
        chip: String = HaloTuning.cardChip,
        tiltX: Double = 0,
        tiltY: Double = 0,
        tiltReactive: Bool = true
    ) {
        self.title = title
        self.chip = chip
        self.tiltX = tiltX
        self.tiltY = tiltY
        self.tiltReactive = tiltReactive
    }

    public var clampedTiltX: Double { HaloMath.clamp(tiltX.isFinite ? tiltX : 0, -1, 1) }
    public var clampedTiltY: Double { HaloMath.clamp(tiltY.isFinite ? tiltY : 0, -1, 1) }

    /// Hue in turns. Off when tilt is ignored, so the orb stays on the palette's first hue.
    public var orbHue: Double {
        guard tiltReactive else { return 0 }
        return HaloMath.fract(0.62 + 0.22 * clampedTiltX + 0.08 * clampedTiltY)
    }

    public var spokenLabel: String { "\(title), \(chip)" }
}

public struct HaloStepperState: Equatable, Sendable {
    public var value: Int
    public var minimum: Int
    public var maximum: Int

    public init(value: Int, minimum: Int = 0, maximum: Int = 12) {
        let lo = min(minimum, maximum)
        let hi = max(minimum, maximum)
        self.minimum = lo
        self.maximum = hi
        self.value = min(max(value, lo), hi)
    }

    public var canDecrement: Bool { value > minimum }
    public var canIncrement: Bool { value < maximum }
    public var readout: String { String(value) }
    public var spokenValue: String { readout }

    @discardableResult
    public mutating func decrement() -> Bool {
        guard canDecrement else { return false }
        value -= 1
        return true
    }

    @discardableResult
    public mutating func increment() -> Bool {
        guard canIncrement else { return false }
        value += 1
        return true
    }
}

public enum HaloStepperMotion {
    /// 1 at the instant of a change, 0 once `age` passes the flip, 0 for a bad clock.
    public static func pulse(age: Double, duration: Double = HaloTuning.stepperFlip) -> Double {
        guard age.isFinite, duration.isFinite, duration > 0, age >= 0, age < duration else { return 0 }
        return HaloMath.sin(HaloMath.pi * age / duration)
    }

    /// `direction` is +1 when the value grew. Offsets are in cell heights: the old digit leaves, the new one arrives.
    public static func offsets(age: Double, direction: Int, duration: Double = HaloTuning.stepperFlip) -> (outgoing: Double, incoming: Double) {
        let span = duration.isFinite && duration > 0 ? duration : HaloTuning.stepperFlip
        let t = HaloMath.clamp01(age.isFinite ? age / span : 1)
        let eased = HaloMath.unit(.easeInOut, t)
        let sign: Double = direction < 0 ? -1 : 1
        return (outgoing: -sign * eased, incoming: sign * (1 - eased))
    }
}

public struct HaloRatingState: Equatable, Sendable {
    public var value: Int

    public init(value: Int) {
        self.value = min(max(value, 0), HaloTuning.starCount)
    }

    public var clamped: Int { min(max(value, 0), HaloTuning.starCount) }

    public func isFilled(_ index: Int) -> Bool {
        index >= 0 && index < clamped
    }

    public var sweepFraction: Double { Double(clamped) / Double(HaloTuning.starCount) }

    public func starHue(_ index: Int) -> Double {
        let i = min(max(index, 0), HaloTuning.starCount - 1)
        return Double(i) / Double(HaloTuning.starCount)
    }

    public func starColor(_ index: Int, saturation: Double = 1) -> HaloRGB {
        HaloColor.sample(
            palette: .spectrum,
            position: starHue(index),
            hueShift: 0,
            saturation: saturation,
            custom: []
        )
    }

    public var spokenValue: String { "\(clamped) of \(HaloTuning.starCount) stars" }

    @discardableResult
    public mutating func select(_ star: Int) -> Int {
        value = min(max(star, 0), HaloTuning.starCount)
        return value
    }
}

public struct HaloSegmentState: Equatable, Sendable {
    public var selection: Int
    public var titles: [String]

    public init(selection: Int = 0, titles: [String] = HaloTuning.defaultSegments) {
        self.titles = titles.isEmpty ? HaloTuning.defaultSegments : titles
        let count = self.titles.count
        self.selection = min(max(selection, 0), count - 1)
    }

    public var count: Int { titles.count }

    public var clampedSelection: Int { min(max(selection, 0), count - 1) }

    public var title: String { titles[clampedSelection] }

    /// Centre of the selected segment, 0 at the left edge and 1 at the right.
    public var center: Double { (Double(clampedSelection) + 0.5) / Double(count) }

    public var window: (start: Double, end: Double) {
        let start = Double(clampedSelection) / Double(count)
        return (start, start + 1 / Double(count))
    }

    public var spokenValue: String { "\(title), \(clampedSelection + 1) of \(count)" }

    @discardableResult
    public mutating func select(_ index: Int) -> Int {
        selection = min(max(index, 0), count - 1)
        return selection
    }

    public static func slideCenter(from: Int, to: Int, count: Int, t: Double) -> Double {
        let n = max(count, 1)
        let a = min(max(from, 0), n - 1)
        let b = min(max(to, 0), n - 1)
        let eased = HaloMath.unit(.easeInOut, HaloMath.clamp01(t))
        let start = (Double(a) + 0.5) / Double(n)
        let end = (Double(b) + 0.5) / Double(n)
        return HaloMath.lerp(start, end, eased)
    }
}

public struct HaloTimerState: Equatable, Sendable {
    public var duration: Double
    public var elapsed: Double

    public init(elapsed: Double, duration: Double = HaloTuning.timerDuration) {
        self.duration = duration
        self.elapsed = elapsed
    }

    public var safeDuration: Double {
        duration.isFinite && duration > 0 ? duration : HaloTuning.timerDuration
    }

    public var remaining: Double {
        let e = elapsed.isFinite ? max(0, elapsed) : 0
        return max(0, safeDuration - e)
    }

    public var completed: Bool { remaining <= 1e-9 }

    public var displaySeconds: Int {
        if completed { return 0 }
        let up = (remaining - 1e-10).rounded(.up)
        return max(0, Int(up))
    }

    public var label: String { HaloTimerState.clock(displaySeconds) }

    public var showsCheck: Bool { completed }

    public var ringFraction: Double {
        completed ? 0 : remaining / safeDuration
    }

    public var ringSweep: Double { ringFraction * HaloMath.twoPi }

    public var spokenValue: String {
        completed ? "Complete" : "\(displaySeconds) seconds remaining"
    }

    public static func clock(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let minutes = s / 60
        let remain = s % 60
        return "\(minutes):" + (remain < 10 ? "0\(remain)" : "\(remain)")
    }
}

public enum HaloBarcode {
    public static func bits(_ text: String = HaloTuning.cardBarcode, count: Int = 32) -> [Int] {
        var hash: UInt64 = 0x6F4E_4520
        for byte in text.utf8 {
            hash = hash &* 0x1000_0000_01B3 ^ UInt64(byte)
        }
        var x = hash
        let n = max(1, count)
        var out: [Int] = []
        out.reserveCapacity(n)
        for _ in 0..<n {
            x = x &* 6_364_136_223_846_793_005 &+ 1
            out.append(Int((x >> 33) & 1))
        }
        return out
    }
}
