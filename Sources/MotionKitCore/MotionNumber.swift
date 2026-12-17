import Foundation

public enum MotionNumberFormat: String, Equatable, Sendable, CaseIterable {
    case decimal, currency, percent

    public var spokenName: String {
        switch self {
        case .decimal: "Decimal"
        case .currency: "Currency"
        case .percent: "Percent"
        }
    }
}

public struct DigitColumn: Equatable, Sendable {
    public var from: String
    public var to: String
    /// True when either side is a digit, so the column rolls instead of crossfading.
    public var rolls: Bool

    public init(from: String, to: String, rolls: Bool) {
        self.from = from
        self.to = to
        self.rolls = rolls
    }
}

public struct DigitRollPlan: Equatable, Sendable {
    public var columns: [DigitColumn]
    /// Width-stable texts, padded on the left with spaces.
    public var fromText: String
    public var toText: String

    public init(columns: [DigitColumn], fromText: String, toText: String) {
        self.columns = columns
        self.fromText = fromText
        self.toText = toText
    }
}

public enum MotionNumber {
    public static func format(_ value: Double, style: MotionNumberFormat, fractionDigits: Int = 0) -> String {
        let parts = parts(of: value, style: style, fractionDigits: fractionDigits)
        return parts.prefix + (parts.negative ? "-" : "") + parts.body + parts.suffix
    }

    /// Per-place from/to columns. The body is right-aligned to the wider of the two
    /// so 99 → 100 keeps a stable width (a leading blank rolls into the new digit).
    public static func plan(
        from: Double,
        to: Double,
        style: MotionNumberFormat,
        fractionDigits: Int = 0
    ) -> DigitRollPlan {
        let start = parts(of: from, style: style, fractionDigits: fractionDigits)
        let end = parts(of: to, style: style, fractionDigits: fractionDigits)
        var columns: [DigitColumn] = []
        for glyph in MotionText.graphemes(start.prefix) {
            columns.append(DigitColumn(from: glyph, to: glyph, rolls: false))
        }
        if start.negative || end.negative {
            columns.append(DigitColumn(
                from: start.negative ? "-" : " ",
                to: end.negative ? "-" : " ",
                rolls: false
            ))
        }
        let fromBody = MotionText.graphemes(start.body)
        let toBody = MotionText.graphemes(end.body)
        let width = max(fromBody.count, toBody.count)
        let paddedFrom = Array(repeating: " ", count: width - fromBody.count) + fromBody
        let paddedTo = Array(repeating: " ", count: width - toBody.count) + toBody
        for index in 0..<width {
            let source = paddedFrom[index]
            let destination = paddedTo[index]
            columns.append(DigitColumn(from: source, to: destination, rolls: isDigit(source) || isDigit(destination)))
        }
        for glyph in MotionText.graphemes(start.suffix) {
            columns.append(DigitColumn(from: glyph, to: glyph, rolls: false))
        }
        let fromText = columns.map(\.from).joined()
        let toText = columns.map(\.to).joined()
        return DigitRollPlan(columns: columns, fromText: fromText, toText: toText)
    }

    private struct Parts {
        var prefix: String
        var negative: Bool
        var body: String
        var suffix: String
    }

    private static func parts(of value: Double, style: MotionNumberFormat, fractionDigits: Int) -> Parts {
        let safe = value.isFinite ? value : 0
        let negative = safe < 0
        let body = bodyString(abs(safe), fractionDigits: fractionDigits, grouped: style == .currency)
        switch style {
        case .decimal:
            return Parts(prefix: "", negative: negative, body: body, suffix: "")
        case .currency:
            return Parts(prefix: "$", negative: negative, body: body, suffix: "")
        case .percent:
            return Parts(prefix: "", negative: negative, body: body, suffix: "%")
        }
    }

    private static func bodyString(_ absolute: Double, fractionDigits: Int, grouped: Bool) -> String {
        let digits = min(max(fractionDigits, 0), 6)
        let capped = min(absolute, 999_999_999)
        if digits == 0 {
            return group(String(Int(capped.rounded())), enabled: grouped)
        }
        let scale = pow(10, Double(digits))
        let scaled = Int((capped * scale).rounded())
        let divisor = Int(scale)
        let whole = scaled / divisor
        let fraction = scaled % divisor
        let wholeText = group(String(whole), enabled: grouped)
        return "\(wholeText).\(String(format: "%0\(digits)d", fraction))"
    }

    /// Groups the integer digits from the right. 1299 becomes 1,299. Smaller numbers stay plain.
    private static func group(_ digits: String, enabled: Bool) -> String {
        guard enabled, digits.count > 3 else { return digits }
        var out = ""
        for (offset, character) in digits.reversed().enumerated() {
            if offset > 0, offset.isMultiple(of: 3) { out.append(",") }
            out.append(character)
        }
        return String(out.reversed())
    }

    private static func isDigit(_ glyph: String) -> Bool {
        guard glyph.count == 1, let scalar = glyph.unicodeScalars.first else { return false }
        return scalar.value >= 48 && scalar.value <= 57
    }
}
