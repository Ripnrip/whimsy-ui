import Foundation

/// Twinkle sampling for one bulb. Chase, random and breathe are periodic in time.
public enum YuletideLights {
    public static func intensity(
        bulb: Int,
        count: Int = YuletideTuning.bulbCount,
        time: Double,
        pattern: YuletideTwinklePattern,
        speed: Double,
        allOn: Double = 0,
        reduceMotion: Bool = false
    ) -> Double {
        let n = max(count, 1)
        let i = ((bulb % n) + n) % n
        let t = time.isFinite ? time : 0
        let spd = max(speed, 0.05)
        if allOn > 0.5 { return 1 }
        if reduceMotion {
            return 0.55 + 0.2 * YuletideMath.sin(t * 0.7)
        }
        switch pattern {
        case .chase:
            let phase = t * spd - Double(i) / Double(n)
            return 0.22 + 0.78 * pow(max(0, YuletideMath.sin(phase * YuletideMath.twoPi)), 2)
        case .random:
            let offset = YuletideMath.hash01(i, salt: 0xB01B_51A7)
            let phase = t * spd * (0.65 + offset * 0.7) + offset
            return 0.18 + 0.82 * (0.5 + 0.5 * YuletideMath.sin(phase * YuletideMath.twoPi))
        case .breathe:
            return 0.35 + 0.65 * (0.5 + 0.5 * YuletideMath.sin(t * spd * YuletideMath.twoPi))
        }
    }

    /// Period of the named pattern, in seconds, at `speed`.
    public static func period(pattern: YuletideTwinklePattern, speed: Double) -> Double {
        let spd = max(speed, 0.05)
        switch pattern {
        case .chase, .breathe: return 1 / spd
        case .random: return 1 / (spd * 0.65)
        }
    }

    public static func allOnAmount(elapsed: Double) -> Double {
        if elapsed < 0 { return 0 }
        if elapsed >= YuletideTuning.allOnDuration { return 0 }
        return 1 - elapsed / YuletideTuning.allOnDuration
    }
}
