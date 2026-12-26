import Foundation

/// One frame of the 3×3 showcase. The canvas port draws this and nothing else.
public struct HaloDemoFrame: Equatable, Sendable {
    public var time: Double
    public var configuration: HaloConfiguration
    public var reduceMotion: Bool
    public var switchState: HaloSwitchState
    public var search: HaloSearchState
    public var upload: HaloUploadState
    public var slider: HaloSliderState
    public var card: HaloCardState
    public var stepper: HaloStepperState
    public var rating: HaloRatingState
    public var segment: HaloSegmentState
    public var timer: HaloTimerState
    public var poses: [HaloPose]
    public var cells: [HaloCellFrame]

    public init(
        time: Double,
        configuration: HaloConfiguration,
        reduceMotion: Bool,
        switchState: HaloSwitchState,
        search: HaloSearchState,
        upload: HaloUploadState,
        slider: HaloSliderState,
        card: HaloCardState,
        stepper: HaloStepperState,
        rating: HaloRatingState,
        segment: HaloSegmentState,
        timer: HaloTimerState,
        poses: [HaloPose],
        cells: [HaloCellFrame]
    ) {
        self.time = time
        self.configuration = configuration
        self.reduceMotion = reduceMotion
        self.switchState = switchState
        self.search = search
        self.upload = upload
        self.slider = slider
        self.card = card
        self.stepper = stepper
        self.rating = rating
        self.segment = segment
        self.timer = timer
        self.poses = poses
        self.cells = cells
    }
}

public enum HaloDemo {
    public static let duration = 4.0

    public static func frame(
        time: Double,
        configuration: HaloConfiguration = .standard,
        reduceMotion: Bool = false
    ) -> HaloDemoFrame {
        let config = configuration.clamped()
        let t = time.isFinite ? time : 0
        let phase = reduceMotion ? 0 : HaloMath.fract(t / duration)
        let turn = HaloMath.twoPi * phase
        let uploadProgress = 0.22 + 0.56 * (0.5 - 0.5 * HaloMath.cos(turn))
        let tiltX = HaloMath.sin(turn) * 0.85
        let tiltY = HaloMath.cos(turn) * 0.35

        let switchState = HaloSwitchState(isOn: true)
        let search = HaloSearchState(text: "light", focused: true)
        let upload = HaloUploadState(progress: uploadProgress)
        let slider = HaloSliderState(value: 72)
        let card = HaloCardState(tiltX: tiltX, tiltY: tiltY, tiltReactive: config.tiltReactive)
        let stepper = HaloStepperState(value: 4, minimum: 0, maximum: 12)
        let rating = HaloRatingState(value: 4)
        let segment = HaloSegmentState(selection: 1)
        let timer = HaloTimerState(elapsed: min(max(t, 0), HaloTuning.timerDuration))

        let poses = HaloControlID.allCases.map { id in
            pose(id, configuration: config, time: t, reduceMotion: reduceMotion, upload: upload, slider: slider, rating: rating, segment: segment)
        }
        return HaloDemoFrame(
            time: t,
            configuration: config,
            reduceMotion: reduceMotion,
            switchState: switchState,
            search: search,
            upload: upload,
            slider: slider,
            card: card,
            stepper: stepper,
            rating: rating,
            segment: segment,
            timer: timer,
            poses: poses,
            cells: HaloCellFrame.grid()
        )
    }

    public static func pose(
        _ id: HaloControlID,
        configuration: HaloConfiguration,
        time: Double,
        reduceMotion: Bool,
        upload: HaloUploadState,
        slider: HaloSliderState,
        rating: HaloRatingState,
        segment: HaloSegmentState
    ) -> HaloPose {
        let config = configuration.clamped()
        let box = HaloTuning.box(id)
        switch id {
        case .glowSwitch, .glowSearch, .holoPass, .glowStepper:
            return HaloStroke.pose(
                configuration: config,
                time: time,
                width: box.width,
                height: box.height,
                active: true,
                reduceMotion: reduceMotion,
                requestedRadius: box.radius
            )
        case .glowUpload:
            return HaloStroke.trackPose(
                configuration: config,
                time: time,
                width: box.width,
                height: box.height,
                headFraction: upload.clamped,
                active: true,
                reduceMotion: reduceMotion,
                requestedRadius: box.radius
            )
        case .glowSlider:
            return HaloStroke.trackPose(
                configuration: config,
                time: time,
                width: box.width,
                height: box.height,
                headFraction: slider.fraction,
                active: true,
                reduceMotion: reduceMotion,
                requestedRadius: box.radius
            )
        case .glowRating:
            if rating.clamped == 0 {
                return HaloStroke.pose(
                    configuration: config,
                    time: time,
                    width: box.width,
                    height: box.height,
                    active: false,
                    reduceMotion: reduceMotion,
                    requestedRadius: box.radius
                )
            }
            return HaloStroke.trackPose(
                configuration: config,
                time: time,
                width: box.width,
                height: box.height,
                headFraction: rating.sweepFraction,
                active: true,
                reduceMotion: reduceMotion,
                profile: .sweep,
                requestedRadius: box.radius
            )
        case .glowSegmented:
            let window = segment.window
            let span = (window.end - window.start) * config.haloLength
            return HaloStroke.trackPose(
                configuration: config,
                time: time,
                width: box.width,
                height: box.height,
                headFraction: window.end,
                tailFraction: window.end - span,
                active: true,
                reduceMotion: reduceMotion,
                profile: .sweep,
                requestedRadius: box.radius
            )
        case .glowFocus:
            var ring = config
            ring.cornerStyle = .capsule
            return HaloStroke.pose(
                configuration: ring,
                time: time,
                width: box.width,
                height: box.height,
                active: true,
                reduceMotion: reduceMotion,
                requestedRadius: box.radius
            )
        }
    }
}
