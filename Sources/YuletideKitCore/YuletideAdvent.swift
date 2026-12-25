import Foundation

public enum YuletideDoorState: String, Equatable, Sendable {
    case locked
    case available
    case today
    case opened
}

/// 24 doors. A door after the injected date stays locked. Today pulses.
public struct YuletideAdvent: Equatable, Sendable {
    public private(set) var opened: Set<Int>
    public private(set) var flipping: Int?
    public private(set) var flip: Double
    public private(set) var shakeDoor: Int?
    public private(set) var shake: Double
    public var now: Date
    public var reduceMotion: Bool

    public init(now: Date = Date(timeIntervalSince1970: 1_798_156_800), reduceMotion: Bool = false) {
        opened = []
        flipping = nil
        flip = 0
        shakeDoor = nil
        shake = 0
        self.now = now
        self.reduceMotion = reduceMotion
    }

    public func dayOfMonth() -> Int {
        YuletideTuning.utc.component(.day, from: now)
    }

    public func month() -> Int {
        YuletideTuning.utc.component(.month, from: now)
    }

    /// Unlocked through this day, inclusive. Before December, 0. After the 24th, 24.
    public func unlockedThrough() -> Int {
        let m = month()
        let d = dayOfMonth()
        if m < 12 { return 0 }
        if m > 12 { return YuletideTuning.adventDays }
        return min(max(d, 0), YuletideTuning.adventDays)
    }

    public func isLocked(_ day: Int) -> Bool {
        guard day >= 1, day <= YuletideTuning.adventDays else { return true }
        return day > unlockedThrough()
    }

    public func isToday(_ day: Int) -> Bool {
        month() == 12 && dayOfMonth() == day && day >= 1 && day <= YuletideTuning.adventDays
    }

    public func state(of day: Int) -> YuletideDoorState {
        if opened.contains(day) { return .opened }
        if isLocked(day) { return .locked }
        if isToday(day) { return .today }
        return .available
    }

    public func accessibilityValue(day: Int) -> String {
        switch state(of: day) {
        case .locked: "Day \(day), locked"
        case .opened: "Day \(day), opened"
        case .today: "Day \(day), today"
        case .available: "Day \(day), closed"
        }
    }

    @discardableResult
    public mutating func tap(_ day: Int) -> Bool {
        guard day >= 1, day <= YuletideTuning.adventDays else { return false }
        if isLocked(day) {
            shakeDoor = day
            shake = 1
            return false
        }
        if opened.contains(day) { return true }
        opened.insert(day)
        flipping = day
        flip = reduceMotion ? 1 : 0
        return true
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        if let _ = flipping {
            if reduceMotion {
                flip = 1
                flipping = nil
            } else {
                flip = min(1, flip + dt / YuletideTuning.doorFlipDuration)
                if flip >= 1 { flipping = nil }
            }
        }
        if shake > 0 {
            shake = max(0, shake - dt / YuletideTuning.lockShakeDuration)
            if shake == 0 { shakeDoor = nil }
        }
    }

    public func pulse(time: Double) -> Double {
        0.55 + 0.45 * (0.5 + 0.5 * YuletideMath.sin(time * YuletideMath.twoPi * 0.8))
    }
}
