import Foundation

/// Visual and behaviour knobs. `PopUpCardConfiguration` carries one of these.
public struct PopUpCardStyle: Equatable, Sendable, Codable {
    public var paperTint: PopUpRGB
    public var foilColor: PopUpRGB
    /// Lamp elevation, in radians from the desk. The light comes from the upper left.
    public var lampAngle: Double
    public var shadowStrength: Double
    public var snowAmount: Double
    public var windowFlicker: Bool
    public var inkSpeed: Double
    public var haptics: Bool
    public var reduceMotion: PopUpCardReduceMotion

    public init(
        paperTint: PopUpRGB = .cream,
        foilColor: PopUpRGB = .gold,
        lampAngle: Double = PopUpCardTuning.lampAngleDefault,
        shadowStrength: Double = PopUpCardTuning.shadowDefault,
        snowAmount: Double = PopUpCardTuning.snowDefault,
        windowFlicker: Bool = true,
        inkSpeed: Double = PopUpCardTuning.inkSpeedDefault,
        haptics: Bool = true,
        reduceMotion: PopUpCardReduceMotion = .followSystem
    ) {
        self.paperTint = paperTint
        self.foilColor = foilColor
        self.lampAngle = lampAngle
        self.shadowStrength = shadowStrength
        self.snowAmount = snowAmount
        self.windowFlicker = windowFlicker
        self.inkSpeed = inkSpeed
        self.haptics = haptics
        self.reduceMotion = reduceMotion
        clamp()
    }

    public static let standard = PopUpCardStyle()

    public mutating func clamp() {
        paperTint = PopUpRGB(paperTint.red, paperTint.green, paperTint.blue)
        foilColor = PopUpRGB(foilColor.red, foilColor.green, foilColor.blue)
        lampAngle = PopUpCardTuning.clampLamp(lampAngle)
        shadowStrength = PopUpCardTuning.clampShadow(shadowStrength)
        snowAmount = PopUpCardTuning.clampSnow(snowAmount)
        inkSpeed = PopUpCardTuning.clampInkSpeed(inkSpeed)
    }

    public func clamped() -> PopUpCardStyle {
        var copy = self
        copy.clamp()
        return copy
    }

    enum CodingKeys: String, CodingKey {
        case paperTint, foilColor, lampAngle, shadowStrength, snowAmount
        case windowFlicker, inkSpeed, haptics, reduceMotion
    }

    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            paperTint: try box.decodeIfPresent(PopUpRGB.self, forKey: .paperTint) ?? .cream,
            foilColor: try box.decodeIfPresent(PopUpRGB.self, forKey: .foilColor) ?? .gold,
            lampAngle: try box.decodeIfPresent(Double.self, forKey: .lampAngle) ?? PopUpCardTuning.lampAngleDefault,
            shadowStrength: try box.decodeIfPresent(Double.self, forKey: .shadowStrength) ?? PopUpCardTuning.shadowDefault,
            snowAmount: try box.decodeIfPresent(Double.self, forKey: .snowAmount) ?? PopUpCardTuning.snowDefault,
            windowFlicker: try box.decodeIfPresent(Bool.self, forKey: .windowFlicker) ?? true,
            inkSpeed: try box.decodeIfPresent(Double.self, forKey: .inkSpeed) ?? PopUpCardTuning.inkSpeedDefault,
            haptics: try box.decodeIfPresent(Bool.self, forKey: .haptics) ?? true,
            reduceMotion: try box.decodeIfPresent(PopUpCardReduceMotion.self, forKey: .reduceMotion) ?? .followSystem
        )
    }
}

/// Recipient, message, scene and style. Decoding clamps every field.
public struct PopUpCardConfiguration: Equatable, Sendable, Codable {
    public var recipient: String
    public var message: String
    public var preset: PopUpCardPreset
    public var style: PopUpCardStyle
    public var seed: UInt64

    public init(
        recipient: String = PopUpCardTuning.recipientDefault,
        message: String = PopUpCardTuning.christmasMessage,
        preset: PopUpCardPreset = .villageNight,
        style: PopUpCardStyle = .standard,
        seed: UInt64 = PopUpCardTuning.defaultSeed
    ) {
        self.recipient = recipient
        self.message = message
        self.preset = preset
        self.style = style
        self.seed = seed
        clamp()
    }

    public static let standard = PopUpCardConfiguration()

    public static func preset(_ preset: PopUpCardPreset, recipient: String = PopUpCardTuning.recipientDefault) -> PopUpCardConfiguration {
        PopUpCardConfiguration(
            recipient: recipient,
            message: preset.defaultMessage.replacingOccurrences(of: PopUpCardTuning.recipientDefault, with: recipient),
            preset: preset
        )
    }

    public var coverTitle: String { preset.coverTitle }

    /// The line written on the inner left page. A custom message wins; otherwise the preset line uses the recipient.
    public var writtenMessage: String {
        let custom = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = custom.isEmpty ? preset.defaultMessage : custom
        if base.contains(PopUpCardTuning.recipientDefault) && recipient != PopUpCardTuning.recipientDefault {
            return base.replacingOccurrences(of: PopUpCardTuning.recipientDefault, with: recipient)
        }
        return base
    }

    public mutating func clamp() {
        recipient = PopUpCardTuning.clampName(recipient)
        preset = PopUpCardPreset(rawValue: preset.rawValue) ?? .villageNight
        message = PopUpCardTuning.clampMessage(message, preset: preset)
        style.clamp()
    }

    public func clamped() -> PopUpCardConfiguration {
        var copy = self
        copy.clamp()
        return copy
    }

    enum CodingKeys: String, CodingKey {
        case recipient, message, preset, style, seed
    }

    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        let preset = try box.decodeIfPresent(PopUpCardPreset.self, forKey: .preset) ?? .villageNight
        self.init(
            recipient: try box.decodeIfPresent(String.self, forKey: .recipient) ?? PopUpCardTuning.recipientDefault,
            message: try box.decodeIfPresent(String.self, forKey: .message) ?? preset.defaultMessage,
            preset: preset,
            style: try box.decodeIfPresent(PopUpCardStyle.self, forKey: .style) ?? .standard,
            seed: try box.decodeIfPresent(UInt64.self, forKey: .seed) ?? PopUpCardTuning.defaultSeed
        )
    }
}
