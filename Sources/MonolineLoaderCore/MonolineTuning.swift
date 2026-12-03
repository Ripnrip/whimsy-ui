import Foundation

/// Shared numbers for the monoline loaders. The SwiftUI view, the tests and
/// `webports/loaderkit-core.mjs` all read these; the web port copies the values.
public enum MonolineTuning {
    public static let sceneWidth = 390.0
    public static let sceneHeight = 844.0

    public static let columns = 6
    public static let rows = 9
    public static let cell = 46.0
    public static let gap = 12.0

    public static var gridWidth: Double { Double(columns) * cell + Double(columns - 1) * gap }
    public static var gridHeight: Double { Double(rows) * cell + Double(rows - 1) * gap }
    public static var gridOriginX: Double { (sceneWidth - gridWidth) / 2 }
    public static var gridOriginY: Double { (sceneHeight - gridHeight) / 2 }

    /// Hairline used by both ports. The unit geometry stays inside the cell so this width does not clip.
    public static let stroke = 1.5

    /// One trip of the diagonal glow. Every style period divides this, so a 4 s loop is seamless.
    public static let wavePeriod = 4.0
    /// How wide the crest is, as a fraction of the wrapped diagonal. Narrow, so only a band is coral.
    public static let waveWidth = 0.10
    /// Reduce Motion breathes the opacity on this period and does not move the strokes.
    public static let pulsePeriod = 2.0

    /// SplitMix64 seed for the per-cell phase offsets. A caller can pass another.
    public static let defaultSeed: UInt64 = 0x4D0A_0E11

    public static let loadingLabel = "Loading"
    public static let gridValue = "6 by 9"

    /// #0B0B0C
    public static let paper = MonolineRGB(r: 11.0 / 255.0, g: 11.0 / 255.0, b: 12.0 / 255.0)
    /// #F6F1E8 warm white.
    public static let warm = MonolineRGB(r: 246.0 / 255.0, g: 241.0 / 255.0, b: 232.0 / 255.0)
    /// #FF6A3D
    public static let coral = MonolineRGB(r: 1, g: 106.0 / 255.0, b: 61.0 / 255.0)
    /// #F4B9A0
    public static let peach = MonolineRGB(r: 244.0 / 255.0, g: 185.0 / 255.0, b: 160.0 / 255.0)

    public static let wordmark = "MONOLINE"
    public static let wordmarkY = 112.0

    /// Loop length in seconds. Each one divides `wavePeriod`.
    public static func period(of style: MonolineStyle) -> Double {
        switch style {
        case .cradle: 2
        case .orbit: 2
        case .polygon: 4
        case .equalizer: 1
        case .pendulum: 2
        case .star: 2
        case .cube: 4
        case .chase: 1
        case .helix: 2
        case .radar: 2
        case .comet: 1
        case .bounce: 1
        case .hourglass: 2
        case .breath: 2
        case .figure: 2
        case .spiral: 4
        }
    }
}
