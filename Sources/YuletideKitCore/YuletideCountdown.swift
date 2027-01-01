import Foundation

public struct YuletideCountdownSnapshot: Equatable, Sendable {
    public var days: Int
    public var hours: Int
    public var minutes: Int
    public var seconds: Int
    public var isChristmasDay: Bool
    public var targetYear: Int
    public var remaining: Double

    public init(
        days: Int,
        hours: Int,
        minutes: Int,
        seconds: Int,
        isChristmasDay: Bool,
        targetYear: Int,
        remaining: Double
    ) {
        self.days = days
        self.hours = hours
        self.minutes = minutes
        self.seconds = seconds
        self.isChristmasDay = isChristmasDay
        self.targetYear = targetYear
        self.remaining = remaining
    }

    public var accessibilityValue: String {
        if isChristmasDay { return "Merry Christmas" }
        return "\(days) days, \(hours) hours, \(minutes) minutes, \(seconds) seconds until Christmas"
    }
}

/// Days, hours, minutes and seconds until 25 December. On that day the snapshot is Christmas.
/// After the day, the target rolls to the next year. Dates are Gregorian UTC.
public enum YuletideCountdown {
    public static func snapshot(now: Date) -> YuletideCountdownSnapshot {
        let calendar = YuletideTuning.utc
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        let day = calendar.component(.day, from: now)

        if month == 12 && day == 25 {
            return YuletideCountdownSnapshot(
                days: 0, hours: 0, minutes: 0, seconds: 0,
                isChristmasDay: true, targetYear: year, remaining: 0
            )
        }

        let targetYear = (month == 12 && day > 25) ? year + 1 : year
        var parts = DateComponents()
        parts.year = targetYear
        parts.month = 12
        parts.day = 25
        parts.hour = 0
        parts.minute = 0
        parts.second = 0
        let target = calendar.date(from: parts) ?? now
        let remaining = max(0, target.timeIntervalSince(now))
        let whole = Int(remaining.rounded(.down))
        let days = whole / 86_400
        let hours = (whole % 86_400) / 3_600
        let minutes = (whole % 3_600) / 60
        let seconds = whole % 60
        return YuletideCountdownSnapshot(
            days: days,
            hours: hours,
            minutes: minutes,
            seconds: seconds,
            isChristmasDay: false,
            targetYear: targetYear,
            remaining: remaining
        )
    }

    public static func date(year: Int, month: Int, day: Int, hour: Int = 0, minute: Int = 0, second: Int = 0) -> Date {
        var parts = DateComponents()
        parts.year = year
        parts.month = month
        parts.day = day
        parts.hour = hour
        parts.minute = minute
        parts.second = second
        return YuletideTuning.utc.date(from: parts) ?? Date(timeIntervalSince1970: 0)
    }
}
