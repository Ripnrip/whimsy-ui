import Foundation

/// Maps an external 0...1 progress onto the card-to-pill pose.
///
/// The self-timed model is unchanged. A view that is given a progress binding
/// asks this type for the pose and does not step `GlassMorphModel`.
public enum GlassMorphDrive {
    /// Clamps `progress` into 0...1. Non-finite input becomes 0.
    public static func clamped(_ progress: Double) -> Double {
        guard progress.isFinite else { return 0 }
        return min(1, max(0, progress))
    }

    /// One frame of an externally driven morph.
    public struct Pose: Equatable, Sendable {
        /// Clamped 0...1 progress.
        public var progress: Double
        /// Glass frame at `progress`. Reduce Motion still reports it; the view crossfades the endpoints.
        public var frame: GlassMorphFrame
        /// 0...1 blend of the resting card and the resting pill. 0 when the pose travels.
        public var crossfade: Double
        public var textOpacity: Double
        public var dotOpacity: Double
        public var glowOpacity: Double
        public var edgeGlow: Double
        /// True when the view should travel one pose. False under Reduce Motion.
        public var travels: Bool
        public var accessibilityValue: String

        public init(progress: Double, frame: GlassMorphFrame, crossfade: Double, textOpacity: Double,
                    dotOpacity: Double, glowOpacity: Double, edgeGlow: Double, travels: Bool,
                    accessibilityValue: String) {
            self.progress = progress
            self.frame = frame
            self.crossfade = crossfade
            self.textOpacity = textOpacity
            self.dotOpacity = dotOpacity
            self.glowOpacity = glowOpacity
            self.edgeGlow = edgeGlow
            self.travels = travels
            self.accessibilityValue = accessibilityValue
        }
    }

    /// Pose for an external progress. 0 is the resting card and 1 is the resting pill.
    /// Values between use the morphing-phase opacities. Reduce Motion crossfades the
    /// two endpoints and does not travel.
    public static func pose(_ progress: Double, reduceMotion: Bool) -> Pose {
        let p = clamped(progress)
        let frame = GlassMorphLayout.frame(progress: p)
        let value = accessibilityValue(progress: p)
        if reduceMotion {
            return Pose(
                progress: p, frame: frame, crossfade: p,
                textOpacity: GlassMorphLayout.cardContentOpacity(phase: .morphing, progress: p, flip: 0, reduceMotion: true),
                dotOpacity: GlassMorphLayout.dotOpacity(phase: .morphing, progress: p, flip: 0, reduceMotion: true),
                glowOpacity: GlassMorphLayout.glowOpacity(phase: .morphing, progress: p, flip: 0, reduceMotion: true),
                edgeGlow: 0,
                travels: false,
                accessibilityValue: value
            )
        }
        let phase: GlassMorphPhase = p >= 1 ? .pill : (p <= 0 ? .card : .morphing)
        return Pose(
            progress: p,
            frame: frame,
            crossfade: 0,
            textOpacity: GlassMorphLayout.cardContentOpacity(phase: phase, progress: p, flip: 0, reduceMotion: false),
            dotOpacity: GlassMorphLayout.dotOpacity(phase: phase, progress: p, flip: 0, reduceMotion: false),
            glowOpacity: GlassMorphLayout.glowOpacity(phase: phase, progress: p, flip: 0, reduceMotion: false),
            edgeGlow: GlassMorphLayout.edgeGlow(phase: phase, flip: 0, reduceMotion: false),
            travels: true,
            accessibilityValue: value
        )
    }

    public static func accessibilityValue(progress: Double) -> String {
        let p = clamped(progress)
        if p >= 1 { return GlassMorphTuning.paidValue }
        if p <= 0 { return GlassMorphTuning.readyValue }
        return GlassMorphTuning.payingValue
    }
}
