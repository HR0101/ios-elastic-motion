import Foundation
import Testing
@testable import ElasticMotionCore

@Suite("TextTokenDetector Tests")
struct TextTokenDetectorTests {
    private let detector = TextTokenDetector()

    @Test("Detects Japanese time expression")
    func detectsJapaneseTime() throws {
        let text = "16時に歯医者"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(token.matchedText == "16時")
        #expect(!token.displayLabel.isEmpty)
        #expect(token.utf16Range.location != NSNotFound)
        #expect(token.utf16Range.location >= 0)
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == token.matchedText)
    }

    @Test("Detects colon-separated time expression")
    func detectsColonTime() throws {
        let text = "Meeting at 14:30"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(token.matchedText == "14:30")
        #expect(!token.displayLabel.isEmpty)
        #expect(token.utf16Range == NSRange(location: 11, length: 5))
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == "14:30")
    }

    @Test("Detects custom target token when configured")
    func detectsCustomTargetToken() throws {
        let customDetector = TextTokenDetector(targetToken: "16時")
        let text = "明日の16時に集合"
        let token = try #require(customDetector.detect(in: text))
        let nsText = text as NSString

        #expect(token.matchedText == "16時")
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == "16時")
    }

    @Test("Returns nil for non-matching text and empty string")
    func returnsNilForUnmatchedAndEmptyText() {
        #expect(detector.detect(in: "") == nil)
        #expect(detector.detect(in: "   \n\t  ") == nil)
        #expect(detector.detect(in: "明日は晴れるかな") == nil)
        #expect(detector.detect(in: "No schedule mentioned here") == nil)
    }

    @Test("Returns nil whenever IME composition is active")
    func guardsAgainstIMEComposition() {
        #expect(detector.detect(in: "16時に歯医者", isComposing: true) == nil)
        #expect(detector.detect(in: "Meeting at 14:30", isComposing: true) == nil)

        let customDetector = TextTokenDetector(targetToken: "16時")
        #expect(customDetector.detect(in: "16時に歯医者", isComposing: true) == nil)

        // Resumes detection once composition finishes.
        #expect(detector.detect(in: "16時に歯医者", isComposing: false) != nil)
    }

    @Test("Computes accurate UTF-16 range after surrogate-pair emoji")
    func utf16RangeAfterSurrogatePairEmoji() throws {
        // U+1F389 occupies 2 UTF-16 code units; space occupies 1 -> token starts at 3.
        let text = "\u{1F389} 16時に歯医者"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(token.utf16Range.location == 3)
        #expect(token.utf16Range.length == ("16時" as NSString).length)
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == token.matchedText)
    }

    @Test("Computes accurate UTF-16 range after multiple surrogate-pair emojis and flags")
    func utf16RangeAfterMultipleEmojisAndFlags() throws {
        // U+1F680 (2) + U+1F1EF U+1F1F5 (4) + U+1F389 (2) = 8 UTF-16 code units.
        let prefix = "\u{1F680}\u{1F1EF}\u{1F1F5}\u{1F389}"
        let text = "\(prefix)14:30開始"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(token.utf16Range.location == (prefix as NSString).length)
        #expect(token.utf16Range.location == 8)
        #expect(token.utf16Range.length == 5)
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == "14:30")
    }

    @Test("Computes accurate UTF-16 range after ZWJ combined emoji sequence")
    func utf16RangeAfterZWJSequence() throws {
        // Family ZWJ sequence: 2 + 1 + 2 + 1 + 2 = 8 UTF-16 code units, plus 1 space = 9.
        let zwjFamily = "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}"
        let text = "\(zwjFamily) 14:30"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect((zwjFamily as NSString).length == 8)
        #expect(token.utf16Range == NSRange(location: 9, length: 5))
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == "14:30")
    }

    @Test("Computes accurate UTF-16 range after skin-tone modifier and variation selector")
    func utf16RangeAfterModifierAndVariationSelector() throws {
        // U+1F44D (2) + U+1F3FD (2) + U+200D (1) + U+2764 (1) + U+FE0F (1) + space (1) = 8.
        let prefix = "\u{1F44D}\u{1F3FD}\u{200D}\u{2764}\u{FE0F} "
        let text = "\(prefix)16時に歯医者"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(token.utf16Range.location == (prefix as NSString).length)
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == token.matchedText)
    }

    @Test("Computes accurate UTF-16 range after NFD decomposed dakuten and handakuten")
    func utf16RangeAfterNFDDecomposedKana() throws {
        // NFD: "が" = U+304B U+3099 (2 UTF-16 units), "ぱ" = U+306F U+309A (2 UTF-16 units).
        // Swift grapheme count is 3 ("が", "ぱ", " "), while UTF-16 length is 5.
        let nfdPrefix = "\u{304B}\u{3099}\u{306F}\u{309A} "
        let text = "\(nfdPrefix)16時に歯医者"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(nfdPrefix.count == 3)
        #expect((nfdPrefix as NSString).length == 5)
        #expect(token.utf16Range.location == 5)
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == token.matchedText)
    }

    @Test("Does not produce out-of-bounds range when emojis and NFD text surround token")
    func rangeStaysInBoundsWithSurroundingComplexUnicode() throws {
        let text = "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}\u{304B}\u{3099}14:30\u{1F389}\u{306F}\u{309A}"
        let token = try #require(detector.detect(in: text))
        let nsText = text as NSString

        #expect(token.utf16Range.location >= 0)
        #expect(token.utf16Range.length > 0)
        #expect(NSMaxRange(token.utf16Range) <= nsText.length)
        #expect(nsText.substring(with: token.utf16Range) == "14:30")
    }
}
