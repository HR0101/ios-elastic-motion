import Foundation

/// A verified text match with a UTF-16 `NSRange` guaranteed to align with valid Swift string indices.
public struct DetectedToken: Sendable, Equatable {
    public let matchedText: String
    public let utf16Range: NSRange
    public let displayLabel: String

    public init(matchedText: String, utf16Range: NSRange, displayLabel: String) {
        self.matchedText = matchedText
        self.utf16Range = utf16Range
        self.displayLabel = displayLabel
    }
}

/// Pure-Swift token detector for Japanese/English time expressions or custom tokens/regex patterns.
/// Safely guards against IME composing state (`isComposing`) and UTF-16/grapheme boundary mismatches.
public struct TextTokenDetector: Sendable, Equatable {
    /// Default regular expression matching English AM/PM times, Japanese time expressions, and 24-hour colon times.
    public static let defaultTimePattern: String =
        #"(?<![0-9])(?:1[0-2]|0?[1-9])(?::[0-5][0-9])?\s*(?:[AaPp][Mm])\b|(?:(?:午前|午後)\s*)?(?:2[0-3]|1?[0-9])時(?:[0-5]?[0-9]分|半)?|(?<![0-9])(?:2[0-3]|[01]?[0-9]):[0-5][0-9](?![0-9])"#

    /// Optional literal token to match with highest priority when non-empty.
    public let targetToken: String?

    /// Optional custom regular expression pattern. When `nil`, `defaultTimePattern` is used.
    public let pattern: String?

    public init(targetToken: String? = nil, pattern: String? = nil) {
        self.targetToken = targetToken
        self.pattern = pattern
    }

    /// Detects the first matching token in `text`.
    /// Returns `nil` immediately when `isComposing` is `true` (active IME marked text) or when no valid match exists.
    public func detect(in text: String, isComposing: Bool = false) -> DetectedToken? {
        guard !isComposing, !text.isEmpty else {
            return nil
        }

        if let targetToken, !targetToken.isEmpty {
            guard let swiftRange = text.range(of: targetToken) else {
                return nil
            }
            let nsRange = NSRange(swiftRange, in: text)
            return makeValidatedToken(nsRange: nsRange, in: text)
        }

        let activePattern = pattern ?? Self.defaultTimePattern
        guard !activePattern.isEmpty,
              let regex = try? NSRegularExpression(pattern: activePattern, options: []) else {
            return nil
        }

        let fullUTF16Range = NSRange(location: 0, length: text.utf16.count)
        guard let match = regex.firstMatch(in: text, options: [], range: fullUTF16Range) else {
            return nil
        }

        return makeValidatedToken(nsRange: match.range, in: text)
    }

    private func makeValidatedToken(nsRange: NSRange, in text: String) -> DetectedToken? {
        let utf16Count = text.utf16.count
        guard nsRange.location != NSNotFound,
              nsRange.location >= 0,
              nsRange.length > 0,
              nsRange.location <= utf16Count,
              nsRange.length <= utf16Count - nsRange.location else {
            return nil
        }

        guard let swiftRange = Range(nsRange, in: text),
              !swiftRange.isEmpty else {
            return nil
        }

        let matched = String(text[swiftRange])
        guard matched.utf16.count == nsRange.length else {
            return nil
        }

        return DetectedToken(
            matchedText: matched,
            utf16Range: nsRange,
            displayLabel: matched
        )
    }
}
