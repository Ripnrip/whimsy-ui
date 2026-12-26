import Foundation

/// The look of every halo. `HaloStyle` is this type.
///
/// Values are stored as given. `clamped()` pulls them into the legal ranges, and
/// `HaloStroke.pose` clamps before it builds arcs. A Codable round trip keeps the
/// stored numbers; call `clamped()` after a decode if the payload is untrusted.
public struct HaloConfiguration: Sendable, Equatable, Codable {
    public var palette: HaloPalette
    public var customColors: [HaloRGB]
    public var startHue: Double
    public var hueShiftPerSecond: Double
    public var lineWidth: Double
    public var bloomRadius: Double
    public var bloomOpacity: Double
    public var haloLength: Double
    public var lightCount: Int
    public var rotationSpeed: Double
    public var direction: HaloDirection
    public var curve: HaloCurve
    public var idleIntensity: Double
    public var activeIntensity: Double
    public var saturation: Double
    public var background: HaloBackground
    public var cornerStyle: HaloCornerStyle
    public var tiltReactive: Bool
    public var reducedMotionPeriod: Double

    public init(
        palette: HaloPalette = .spectrum,
        customColors: [HaloRGB] = HaloTuning.customFallback,
        startHue: Double = 0,
        hueShiftPerSecond: Double = HaloTuning.defaultHueShift,
        lineWidth: Double = HaloTuning.defaultLineWidth,
        bloomRadius: Double = HaloTuning.defaultBloomRadius,
        bloomOpacity: Double = HaloTuning.defaultBloomOpacity,
        haloLength: Double = HaloTuning.defaultHaloLength,
        lightCount: Int = HaloTuning.defaultLights,
        rotationSpeed: Double = HaloTuning.defaultSpeed,
        direction: HaloDirection = .clockwise,
        curve: HaloCurve = .linear,
        idleIntensity: Double = HaloTuning.defaultIdle,
        activeIntensity: Double = HaloTuning.defaultActive,
        saturation: Double = HaloTuning.defaultSaturation,
        background: HaloBackground = .oled,
        cornerStyle: HaloCornerStyle = .continuous,
        tiltReactive: Bool = true,
        reducedMotionPeriod: Double = HaloTuning.pulsePeriod
    ) {
        self.palette = palette
        self.customColors = customColors
        self.startHue = startHue
        self.hueShiftPerSecond = hueShiftPerSecond
        self.lineWidth = lineWidth
        self.bloomRadius = bloomRadius
        self.bloomOpacity = bloomOpacity
        self.haloLength = haloLength
        self.lightCount = lightCount
        self.rotationSpeed = rotationSpeed
        self.direction = direction
        self.curve = curve
        self.idleIntensity = idleIntensity
        self.activeIntensity = activeIntensity
        self.saturation = saturation
        self.background = background
        self.cornerStyle = cornerStyle
        self.tiltReactive = tiltReactive
        self.reducedMotionPeriod = reducedMotionPeriod
    }

    public static var standard: HaloConfiguration { HaloPreset.spectrum.configuration }

    /// Pulls every field into its legal range. Clamping twice is the identity.
    public func clamped() -> HaloConfiguration {
        var copy = self
        copy.startHue = HaloMath.fract(finite(startHue, 0))
        copy.hueShiftPerSecond = HaloMath.clamp(
            finite(hueShiftPerSecond, 0),
            HaloTuning.minHueShift,
            HaloTuning.maxHueShift
        )
        copy.lineWidth = HaloMath.clamp(finite(lineWidth, HaloTuning.defaultLineWidth), HaloTuning.minLineWidth, HaloTuning.maxLineWidth)
        copy.bloomRadius = HaloMath.clamp(finite(bloomRadius, HaloTuning.defaultBloomRadius), HaloTuning.minBloomRadius, HaloTuning.maxBloomRadius)
        copy.bloomOpacity = HaloMath.clamp(finite(bloomOpacity, HaloTuning.defaultBloomOpacity), HaloTuning.minBloomOpacity, HaloTuning.maxBloomOpacity)
        copy.haloLength = HaloMath.clamp(finite(haloLength, HaloTuning.defaultHaloLength), HaloTuning.minHaloLength, HaloTuning.maxHaloLength)
        let lights = lightCount
        if lights < HaloTuning.minLights {
            copy.lightCount = HaloTuning.minLights
        } else if lights > HaloTuning.maxLights {
            copy.lightCount = HaloTuning.maxLights
        }
        copy.rotationSpeed = HaloMath.clamp(finite(rotationSpeed, HaloTuning.defaultSpeed), HaloTuning.minSpeed, HaloTuning.maxSpeed)
        copy.idleIntensity = HaloMath.clamp(finite(idleIntensity, HaloTuning.defaultIdle), HaloTuning.minIntensity, HaloTuning.maxIntensity)
        copy.activeIntensity = HaloMath.clamp(finite(activeIntensity, HaloTuning.defaultActive), HaloTuning.minIntensity, HaloTuning.maxIntensity)
        copy.saturation = HaloMath.clamp(finite(saturation, HaloTuning.defaultSaturation), HaloTuning.minSaturation, HaloTuning.maxSaturation)
        copy.reducedMotionPeriod = HaloMath.clamp(
            finite(reducedMotionPeriod, HaloTuning.pulsePeriod),
            HaloTuning.minPulsePeriod,
            HaloTuning.maxPulsePeriod
        )
        copy.customColors = HaloConfiguration.sanitized(customColors, palette: palette)
        return copy
    }

    /// A deterministic mix of the presets and the sliders. The same seed replays.
    public static func randomized(seed: UInt64) -> HaloConfiguration {
        var rng = SeededRandom(seed: seed)
        let presets = HaloPreset.allCases
        var config = presets[Int(rng.next() % UInt64(presets.count))].configuration
        config.lineWidth = rng.uniform(HaloTuning.minLineWidth...HaloTuning.maxLineWidth)
        config.bloomRadius = rng.uniform(HaloTuning.minBloomRadius...HaloTuning.maxBloomRadius)
        config.bloomOpacity = rng.uniform(HaloTuning.minBloomOpacity...HaloTuning.maxBloomOpacity)
        config.haloLength = rng.uniform(HaloTuning.minHaloLength...HaloTuning.maxHaloLength)
        config.lightCount = HaloTuning.minLights + Int(rng.next() % UInt64(HaloTuning.maxLights))
        config.rotationSpeed = rng.uniform(HaloTuning.minSpeed...HaloTuning.maxSpeed)
        config.direction = (rng.next() & 1) == 0 ? .clockwise : .counterClockwise
        let curves = HaloCurve.allCases
        config.curve = curves[Int(rng.next() % UInt64(curves.count))]
        config.idleIntensity = rng.uniform(0...1)
        config.activeIntensity = rng.uniform(0...1)
        config.saturation = rng.uniform(0...1)
        config.startHue = rng.uniform(0...1)
        config.hueShiftPerSecond = rng.uniform(HaloTuning.minHueShift...HaloTuning.maxHueShift)
        config.tiltReactive = (rng.next() & 1) == 0
        let grounds = HaloBackground.allCases
        config.background = grounds[Int(rng.next() % UInt64(grounds.count))]
        let corners = HaloCornerStyle.allCases
        config.cornerStyle = corners[Int(rng.next() % UInt64(corners.count))]
        config.reducedMotionPeriod = rng.uniform(HaloTuning.minPulsePeriod...HaloTuning.maxPulsePeriod)
        if (rng.next() & 3) == 0 {
            config.palette = .custom
            let count = 2 + Int(rng.next() % 7)
            config.customColors = (0..<count).map { _ in
                HaloRGB(r: rng.uniform(0...1), g: rng.uniform(0...1), b: rng.uniform(0...1))
            }
        }
        return config.clamped()
    }

    public static func sanitized(_ colors: [HaloRGB], palette: HaloPalette) -> [HaloRGB] {
        var cleaned = colors.filter { $0.r.isFinite && $0.g.isFinite && $0.b.isFinite }.map {
            HaloRGB(r: HaloMath.clamp01($0.r), g: HaloMath.clamp01($0.g), b: HaloMath.clamp01($0.b))
        }
        if palette == .custom {
            if cleaned.count > 8 { cleaned = Array(cleaned.prefix(8)) }
            var index = 0
            while cleaned.count < 2 {
                cleaned.append(HaloTuning.customFallback[index % HaloTuning.customFallback.count])
                index += 1
            }
        } else if cleaned.count > 8 {
            cleaned = Array(cleaned.prefix(8))
        }
        if cleaned.isEmpty { cleaned = HaloTuning.customFallback }
        return cleaned
    }

    private func finite(_ value: Double, _ fallback: Double) -> Double {
        value.isFinite ? value : fallback
    }
}

public typealias HaloStyle = HaloConfiguration

public enum HaloPreset: String, CaseIterable, Sendable, Equatable, Codable {
    case spectrum
    case aurora
    case sunset
    case ocean
    case monoWhite
    case candy
    case ember

    public var spokenName: String { palette.spokenName }

    public var palette: HaloPalette {
        switch self {
        case .spectrum: .spectrum
        case .aurora: .aurora
        case .sunset: .sunset
        case .ocean: .ocean
        case .monoWhite: .monoWhite
        case .candy: .candy
        case .ember: .ember
        }
    }

    public var configuration: HaloConfiguration {
        switch self {
        case .spectrum:
            return HaloConfiguration(
                palette: .spectrum,
                customColors: HaloTuning.customFallback,
                haloLength: 0.34,
                lightCount: 1,
                rotationSpeed: 0.25,
                curve: .linear,
                background: .oled,
                cornerStyle: .continuous
            )
        case .aurora:
            return HaloConfiguration(
                palette: .aurora,
                customColors: HaloTuning.stops(for: .aurora),
                hueShiftPerSecond: 0.02,
                bloomRadius: 16,
                bloomOpacity: 0.7,
                haloLength: 0.48,
                lightCount: 2,
                rotationSpeed: 0.18,
                curve: .easeInOut,
                cornerStyle: .continuous
            )
        case .sunset:
            return HaloConfiguration(
                palette: .sunset,
                customColors: HaloTuning.stops(for: .sunset),
                startHue: 0.02,
                bloomRadius: 14,
                haloLength: 0.3,
                lightCount: 1,
                rotationSpeed: 0.22,
                curve: .easeInOut,
                cornerStyle: .rounded
            )
        case .ocean:
            return HaloConfiguration(
                palette: .ocean,
                customColors: HaloTuning.stops(for: .ocean),
                bloomRadius: 18,
                bloomOpacity: 0.66,
                haloLength: 0.55,
                lightCount: 2,
                rotationSpeed: 0.2,
                curve: .pulse,
                background: .midnight,
                cornerStyle: .continuous
            )
        case .monoWhite:
            return HaloConfiguration(
                palette: .monoWhite,
                customColors: HaloTuning.stops(for: .monoWhite),
                lineWidth: 1.25,
                bloomRadius: 8,
                bloomOpacity: 0.4,
                haloLength: 0.42,
                lightCount: 1,
                rotationSpeed: 0.16,
                curve: .linear,
                saturation: 0,
                background: .oled,
                cornerStyle: .rounded
            )
        case .candy:
            return HaloConfiguration(
                palette: .candy,
                customColors: HaloTuning.stops(for: .candy),
                bloomRadius: 12,
                haloLength: 0.22,
                lightCount: 3,
                rotationSpeed: 0.4,
                curve: .spring,
                cornerStyle: .capsule
            )
        case .ember:
            return HaloConfiguration(
                palette: .ember,
                customColors: HaloTuning.stops(for: .ember),
                lineWidth: 2,
                bloomRadius: 20,
                bloomOpacity: 0.78,
                haloLength: 0.36,
                lightCount: 1,
                rotationSpeed: 0.15,
                curve: .pulse,
                background: .graphite,
                cornerStyle: .rounded
            )
        }
    }
}

public enum HaloColor {
    /// Colour at position `p` along a closed ring. `p` of 0 and `p` of 1 are the same sample.
    /// `hueShift` is in turns and is added after the palette is read.
    public static func sample(
        palette: HaloPalette,
        position: Double,
        hueShift: Double,
        saturation: Double,
        custom: [HaloRGB]
    ) -> HaloRGB {
        let p = HaloMath.fract(position)
        let shift = HaloMath.fract(hueShift)
        let satScale = HaloMath.clamp(saturation.isFinite ? saturation : 0, 0, 1)
        if palette == .spectrum {
            return hsvToRGB(fractHue(p + shift), satScale, 1)
        }
        let stops = palette == .custom
            ? HaloConfiguration.sanitized(custom, palette: .custom)
            : HaloTuning.stops(for: palette)
        let mixed = gradient(stops, p)
        var hsv = rgbToHSV(mixed)
        hsv.h = fractHue(hsv.h + shift)
        hsv.s = HaloMath.clamp01(hsv.s * satScale)
        return hsvToRGB(hsv.h, hsv.s, hsv.v)
    }

    public static func gradient(_ stops: [HaloRGB], _ position: Double) -> HaloRGB {
        let colors = stops.isEmpty ? HaloTuning.customFallback : stops
        let count = colors.count
        let scaled = HaloMath.fract(position) * Double(count)
        let index = Int(scaled.rounded(.down)) % count
        let next = (index + 1) % count
        let local = scaled - Double(index)
        return HaloRGB.lerp(colors[index], colors[next], local)
    }

    public static func rgbToHSV(_ color: HaloRGB) -> (h: Double, s: Double, v: Double) {
        let r = HaloMath.clamp01(color.r)
        let g = HaloMath.clamp01(color.g)
        let b = HaloMath.clamp01(color.b)
        let maxC = max(r, max(g, b))
        let minC = min(r, min(g, b))
        let d = maxC - minC
        let v = maxC
        let s = maxC == 0 ? 0 : d / maxC
        let h: Double
        if d == 0 {
            h = 0
        } else if maxC == r {
            h = fractHue(((g - b) / d) / 6)
        } else if maxC == g {
            h = fractHue((((b - r) / d) + 2) / 6)
        } else {
            h = fractHue((((r - g) / d) + 4) / 6)
        }
        return (h, s, v)
    }

    public static func hsvToRGB(_ h: Double, _ s: Double, _ v: Double) -> HaloRGB {
        let hue = fractHue(h)
        let sat = HaloMath.clamp01(s)
        let val = HaloMath.clamp01(v)
        let scaled = hue * 6
        let sector = Int(scaled.rounded(.down)) % 6
        let f = scaled - Double(Int(scaled.rounded(.down)))
        let p = val * (1 - sat)
        let q = val * (1 - f * sat)
        let t = val * (1 - (1 - f) * sat)
        switch sector {
        case 0: return HaloRGB(r: val, g: t, b: p)
        case 1: return HaloRGB(r: q, g: val, b: p)
        case 2: return HaloRGB(r: p, g: val, b: t)
        case 3: return HaloRGB(r: p, g: q, b: val)
        case 4: return HaloRGB(r: t, g: p, b: val)
        default: return HaloRGB(r: val, g: p, b: q)
        }
    }

    private static func fractHue(_ h: Double) -> Double { HaloMath.fract(h) }
}
