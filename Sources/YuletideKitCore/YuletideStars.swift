import Foundation

/// Five tree-topper stars. Rating clamps to 0…5. The last filled star twinkles.
public struct YuletideStars: Equatable, Sendable {
    public private(set) var rating: Int
    public private(set) var twinkle: Double
    public var reduceMotion: Bool

    public init(rating: Int = 0, reduceMotion: Bool = false) {
        self.rating = Self.clamp(rating)
        twinkle = 0
        self.reduceMotion = reduceMotion
    }

    public static func clamp(_ value: Int) -> Int {
        min(max(value, 0), YuletideTuning.starCount)
    }

    public func isFilled(_ index: Int) -> Bool {
        index >= 1 && index <= rating
    }

    public var accessibilityValue: String {
        "\(rating) of \(YuletideTuning.starCount) stars"
    }

    public mutating func setRating(_ value: Int) {
        let next = Self.clamp(value)
        if next != rating {
            rating = next
            twinkle = reduceMotion ? 0 : 1
        }
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        if twinkle > 0 {
            twinkle = max(0, twinkle - dt / YuletideTuning.starTwinkleDuration)
        }
    }

    public func glow(index: Int, time: Double) -> Double {
        guard isFilled(index) else { return 0.12 }
        var amount = 0.72
        if index == rating {
            amount += 0.28 * twinkle
            if !reduceMotion {
                amount += 0.08 * YuletideMath.sin(time * 9)
            }
        }
        return YuletideMath.clamp01(amount)
    }
}
