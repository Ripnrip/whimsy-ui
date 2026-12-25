import Foundation

public struct YuletideRipple: Equatable, Sendable {
    public var x: Double
    public var born: Double
    public var amplitude: Double
}

/// Seven vertical pill windows over one shared molten field. A drag ripple crosses the gaps.
public struct YuletidePillars: Equatable, Sendable {
    public var palette: YuletidePillarPalette
    public private(set) var time: Double
    public private(set) var ripples: [YuletideRipple]
    public var reduceMotion: Bool

    public init(palette: YuletidePillarPalette = .cranberryGold, reduceMotion: Bool = false) {
        self.palette = palette
        time = 0
        ripples = []
        self.reduceMotion = reduceMotion
    }

    public static var fieldWidth: Double {
        Double(YuletideTuning.pillarCount) * YuletideTuning.pillarWidth
            + Double(YuletideTuning.pillarCount - 1) * YuletideTuning.pillarGap
    }

    public static func pillarOrigin(index: Int) -> Double {
        Double(index) * (YuletideTuning.pillarWidth + YuletideTuning.pillarGap)
    }

    /// Shared field sample in 0…1. `x` and `y` are field points, y down.
    public func sample(x: Double, y: Double) -> Double {
        let t = reduceMotion ? 0 : time * YuletideTuning.liquidSpeed
        let a = YuletideMath.sin(x * 0.045 + t * 1.4)
        let b = YuletideMath.sin(y * 0.038 - t * 1.1)
        let c = YuletideMath.sin((x + y) * 0.03 + t * 0.7)
        var value = 0.5 + 0.22 * a + 0.18 * b + 0.12 * c
        for ripple in ripples {
            let age = max(0, time - ripple.born)
            let radius = age * YuletideTuning.rippleSpeed
            let dist = abs(x - ripple.x)
            let band = exp(-pow((dist - radius) / 18, 2))
            let fade = max(0, 1 - age / YuletideTuning.rippleLife)
            value += ripple.amplitude * band * fade
        }
        return YuletideMath.clamp01(value)
    }

    public func color(x: Double, y: Double) -> YuletideRGB {
        let s = sample(x: x, y: y)
        if s < 0.5 {
            return palette.deep.mixed(with: palette.mid, t: s * 2)
        }
        return palette.mid.mixed(with: palette.bright, t: (s - 0.5) * 2)
    }

    public mutating func drag(x: Double) {
        ripples.append(YuletideRipple(x: x, born: time, amplitude: 0.35))
        if ripples.count > 6 { ripples.removeFirst() }
    }

    public mutating func step(_ dt: Double) {
        guard dt > 0, dt.isFinite else { return }
        time += dt
        ripples.removeAll { time - $0.born > YuletideTuning.rippleLife }
    }
}
