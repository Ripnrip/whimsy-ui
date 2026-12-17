import Foundation

public enum DialogPhase: String, Equatable, Sendable {
    case collapsed, expanding, expanded, dismissing
}

/// Collapsed → expanding → expanded, then dismissing → collapsed.
/// A downward drag past the distance or the velocity threshold dismisses; a shorter
/// drag springs back and stays expanded.
public struct DialogMachine: Equatable, Sendable {
    public private(set) var phase: DialogPhase
    public private(set) var drag: Double

    public init() {
        phase = .collapsed
        drag = 0
    }

    public mutating func open() {
        guard phase == .collapsed else { return }
        phase = .expanding
        drag = 0
    }

    public mutating func finishExpand() {
        guard phase == .expanding else { return }
        phase = .expanded
        drag = 0
    }

    public mutating func dragChanged(_ translation: Double) {
        guard phase == .expanded else { return }
        let y = translation.isFinite ? translation : 0
        drag = max(0, y)
    }

    public mutating func dragEnded(translation: Double, velocity: Double) {
        guard phase == .expanded else { return }
        let travel = max(0, translation.isFinite ? translation : 0)
        let speed = velocity.isFinite ? velocity : 0
        if Self.shouldDismiss(translation: travel, velocity: speed) {
            phase = .dismissing
            drag = travel
        } else {
            phase = .expanded
            drag = 0
        }
    }

    public mutating func close() {
        guard phase == .expanded || phase == .expanding else { return }
        phase = .dismissing
    }

    public mutating func finishDismiss() {
        guard phase == .dismissing else { return }
        phase = .collapsed
        drag = 0
    }

    public static func shouldDismiss(
        translation: Double,
        velocity: Double,
        distance: Double = MotionKitTuning.dismissDistance,
        velocityThreshold: Double = MotionKitTuning.dismissVelocity
    ) -> Bool {
        let travel = translation.isFinite ? translation : 0
        let speed = velocity.isFinite ? velocity : 0
        return travel >= distance || speed >= velocityThreshold
    }
}
