import Foundation

/// A flat shape in the collage, in card units (0…1, y down).
/// A rect's origin is its top-left. An ellipse's origin is its centre, and `w`/`h` are radii.
public struct HoloTile: Equatable, Sendable {
    public var kind: HoloTileKind
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double
    public var color: HoloRGB

    public init(kind: HoloTileKind, x: Double, y: Double, w: Double, h: Double, color: HoloRGB) {
        self.kind = kind
        self.x = x
        self.y = y
        self.w = w
        self.h = h
        self.color = color
    }
}

public enum HoloTileKind: Int, Equatable, Sendable {
    case rect = 0
    case ellipse = 1
}

/// Two collages drawn from geometry, plus a handful of seeded specks.
/// Slot 0 is the warm sheet. Any other slot is the cool sheet.
public enum HoloCollage {
    public static func tiles(slot: Int) -> [HoloTile] {
        let seed = slot == 0 ? HoloDepthTuning.collageASeed : HoloDepthTuning.collageBSeed
        return base(slot: slot) + specks(seed: seed)
    }

    public static func base(slot: Int) -> [HoloTile] {
        if slot == 0 { return warm }
        return cool
    }

    /// Small ellipses from ``SeededRandom``. The same seed is the same dust.
    public static func specks(seed: UInt64) -> [HoloTile] {
        var rng = SeededRandom(seed: seed)
        var tiles: [HoloTile] = []
        tiles.reserveCapacity(HoloDepthTuning.speckCount)
        for _ in 0..<HoloDepthTuning.speckCount {
            let x = rng.uniform(0.10...0.90)
            let y = rng.uniform(0.10...0.90)
            let radius = rng.uniform(0.012...0.034)
            let shade = rng.uniform(0.55...0.98)
            tiles.append(HoloTile(
                kind: .ellipse,
                x: x,
                y: y,
                w: radius,
                h: radius * 0.85,
                color: HoloRGB(shade, shade * 0.96, shade * 0.90)
            ))
        }
        return tiles
    }

    private static let warm: [HoloTile] = [
        HoloTile(kind: .rect, x: 0.05, y: 0.05, w: 0.56, h: 0.42, color: HoloRGB(0.77, 0.36, 0.24)),
        HoloTile(kind: .ellipse, x: 0.72, y: 0.20, w: 0.16, h: 0.16, color: HoloRGB(0.94, 0.89, 0.78)),
        HoloTile(kind: .rect, x: 0.62, y: 0.28, w: 0.32, h: 0.34, color: HoloRGB(0.11, 0.42, 0.42)),
        HoloTile(kind: .rect, x: 0.05, y: 0.52, w: 0.90, h: 0.42, color: HoloRGB(0.16, 0.18, 0.24)),
        HoloTile(kind: .rect, x: 0.10, y: 0.60, w: 0.30, h: 0.24, color: HoloRGB(0.86, 0.68, 0.32)),
        HoloTile(kind: .ellipse, x: 0.62, y: 0.74, w: 0.13, h: 0.13, color: HoloRGB(0.89, 0.45, 0.42)),
    ]

    private static let cool: [HoloTile] = [
        HoloTile(kind: .rect, x: 0.06, y: 0.06, w: 0.88, h: 0.32, color: HoloRGB(0.18, 0.22, 0.48)),
        HoloTile(kind: .rect, x: 0.06, y: 0.42, w: 0.40, h: 0.50, color: HoloRGB(0.62, 0.22, 0.42)),
        HoloTile(kind: .rect, x: 0.50, y: 0.42, w: 0.44, h: 0.26, color: HoloRGB(0.20, 0.55, 0.52)),
        HoloTile(kind: .ellipse, x: 0.74, y: 0.72, w: 0.16, h: 0.16, color: HoloRGB(0.93, 0.84, 0.62)),
        HoloTile(kind: .rect, x: 0.06, y: 0.34, w: 0.88, h: 0.07, color: HoloRGB(0.93, 0.94, 0.95)),
        HoloTile(kind: .rect, x: 0.52, y: 0.72, w: 0.18, h: 0.16, color: HoloRGB(0.36, 0.18, 0.38)),
    ]
}
