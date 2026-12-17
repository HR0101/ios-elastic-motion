// @elastic-layer: Layer 2 (Detection Component)
// @platforms: iOS 17+ (UITextView), macOS 14+ (NSTextView / TextKit)
// @keywords: textView, tokenTracking, IME, markedTextRange, UTF16, macOS, AppKit, UIKit

import ElasticMotionFoundation
import ElasticUI
import ElasticMotionCore
import SwiftUI

#if canImport(UIKit)
import UIKit

public struct TokenTrackingTextView: UIViewRepresentable {
    @Binding public var text: String
    @Binding public var isComposing: Bool
    public var detector: TextTokenDetector
    @Binding public var detectedToken: DetectedToken?
    @Binding public var localTokenRect: CGRect
    public var font: UIFont
    public var textColor: UIColor
    public var tintColor: UIColor
    public var accessibilityIdentifier: String

    public init(
        text: Binding<String>,
        isComposing: Binding<Bool>,
        detector: TextTokenDetector,
        detectedToken: Binding<DetectedToken?>,
        localTokenRect: Binding<CGRect>,
        font: UIFont = .preferredFont(forTextStyle: .body),
        textColor: UIColor = .label,
        tintColor: UIColor = .tintColor,
        accessibilityIdentifier: String = "composer_text_view"
    ) {
        self._text = text
        self._isComposing = isComposing
        self.detector = detector
        self._detectedToken = detectedToken
        self._localTokenRect = localTokenRect
        self.font = font
        self.textColor = textColor
        self.tintColor = tintColor
        self.accessibilityIdentifier = accessibilityIdentifier
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public func makeUIView(context: Context) -> UITextView {
        let textView = LayoutAwareTextView()
        textView.backgroundColor = .clear
        textView.font = font
        textView.textColor = textColor
        textView.tintColor = tintColor
        textView.adjustsFontForContentSizeCategory = true
        textView.accessibilityIdentifier = accessibilityIdentifier
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 4, bottom: 8, right: 4)
        textView.delegate = context.coordinator
        textView.text = text

        let coordinator = context.coordinator
        textView.onLayoutDidChange = { [weak coordinator, weak textView] in
            guard let coordinator, let textView else { return }
            coordinator.handleLayoutChange(in: textView)
        }

        coordinator.scheduleEvaluation(for: textView)
        return textView
    }

    public func updateUIView(_ uiView: UITextView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self

        if uiView.font != font {
            uiView.font = font
        }
        if uiView.textColor != textColor {
            uiView.textColor = textColor
        }
        if uiView.tintColor != tintColor {
            uiView.tintColor = tintColor
        }
        if uiView.accessibilityIdentifier != accessibilityIdentifier {
            uiView.accessibilityIdentifier = accessibilityIdentifier
        }
        if !uiView.adjustsFontForContentSizeCategory {
            uiView.adjustsFontForContentSizeCategory = true
        }

        if uiView.markedTextRange != nil {
            coordinator.syncComposingStateIfNeeded(true)
            return
        }

        if uiView.text != text {
            coordinator.applyExternalText(text, to: uiView)
        } else {
            coordinator.scheduleEvaluation(for: uiView)
        }
    }

    @MainActor
    public final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TokenTrackingTextView
        private var isApplyingExternalText = false
        private var evaluationTask: Task<Void, Never>?

        public init(parent: TokenTrackingTextView) {
            self.parent = parent
            super.init()
        }

        deinit {
            evaluationTask?.cancel()
        }

        public func textViewDidChange(_ textView: UITextView) {
            guard !isApplyingExternalText else { return }

            if textView.markedTextRange != nil {
                if !parent.isComposing {
                    parent.isComposing = true
                }
                return
            }

            if parent.isComposing {
                parent.isComposing = false
            }

            let content = textView.text ?? ""
            if parent.text != content {
                parent.text = content
            }

            evaluateAndPublish(for: textView, content: content)
        }

        public func textViewDidChangeSelection(_ textView: UITextView) {
            guard !isApplyingExternalText else { return }
            if textView.markedTextRange != nil {
                syncComposingStateIfNeeded(true)
            }
        }

        public func scrollViewDidScroll(_ scrollView: UIScrollView) {
            guard let textView = scrollView as? UITextView else { return }
            guard textView.markedTextRange == nil else { return }
            scheduleEvaluation(for: textView)
        }

        func applyExternalText(_ newText: String, to textView: UITextView) {
            isApplyingExternalText = true
            let previousSelection = textView.selectedRange
            textView.text = newText
            let maxUTF16Length = (newText as NSString).length
            let clampedLocation = min(max(previousSelection.location, 0), maxUTF16Length)
            let clampedLength = min(max(previousSelection.length, 0), maxUTF16Length - clampedLocation)
            textView.selectedRange = NSRange(location: clampedLocation, length: clampedLength)
            isApplyingExternalText = false

            scheduleEvaluation(for: textView)
        }

        func handleLayoutChange(in textView: UITextView) {
            guard textView.markedTextRange == nil else { return }
            scheduleEvaluation(for: textView)
        }

        func syncComposingStateIfNeeded(_ composing: Bool) {
            guard parent.isComposing != composing else { return }
            evaluationTask?.cancel()
            evaluationTask = Task { @MainActor [weak self] in
                guard let self, !Task.isCancelled else { return }
                if self.parent.isComposing != composing {
                    self.parent.isComposing = composing
                }
            }
        }

        func scheduleEvaluation(for textView: UITextView) {
            evaluationTask?.cancel()
            evaluationTask = Task { @MainActor [weak self, weak textView] in
                guard let self, let textView, !Task.isCancelled else { return }
                if textView.markedTextRange != nil {
                    if !self.parent.isComposing {
                        self.parent.isComposing = true
                    }
                    return
                }

                if self.parent.isComposing {
                    self.parent.isComposing = false
                }

                let content = textView.text ?? ""
                self.evaluateAndPublish(for: textView, content: content)
            }
        }

        private func evaluateAndPublish(for textView: UITextView, content: String) {
            guard textView.markedTextRange == nil else { return }

            let token = parent.detector.detect(in: content, isComposing: false)
            let resolvedRect: CGRect
            if let token {
                resolvedRect = resolveLocalTokenRect(for: token, in: textView, content: content)
            } else {
                resolvedRect = .zero
            }

            if !tokensEqual(parent.detectedToken, token) {
                parent.detectedToken = token
            }
            if !rectsApproximatelyEqual(parent.localTokenRect, resolvedRect) {
                parent.localTokenRect = resolvedRect
            }
        }

        private func resolveLocalTokenRect(
            for token: DetectedToken,
            in textView: UITextView,
            content: String
        ) -> CGRect {
            let utf16Range = token.utf16Range
            let utf16Length = (content as NSString).length

            guard utf16Range.location != NSNotFound,
                  utf16Range.location >= 0,
                  utf16Range.length > 0,
                  NSMaxRange(utf16Range) <= utf16Length else {
                return .zero
            }

            guard textView.bounds.width > 0, textView.bounds.height > 0 else {
                return .zero
            }

            textView.layoutIfNeeded()

            guard let start = textView.position(
                from: textView.beginningOfDocument,
                offset: utf16Range.location
            ),
            let end = textView.position(
                from: start,
                offset: utf16Range.length
            ),
            let textRange = textView.textRange(from: start, to: end) else {
                return .zero
            }

            let rawRect = textView.firstRect(for: textRange)
            guard !rawRect.isNull, !rawRect.isInfinite, !rawRect.isEmpty else {
                return .zero
            }

            let convertedRect = textView.convert(rawRect, from: textView.textInputView)
            guard let sanitized = ElasticMath.sanitizedRect(convertedRect) else {
                return .zero
            }

            return sanitized
        }

        private func tokensEqual(_ lhs: DetectedToken?, _ rhs: DetectedToken?) -> Bool {
            switch (lhs, rhs) {
            case (nil, nil):
                return true
            case let (l?, r?):
                return l.matchedText == r.matchedText
                    && l.utf16Range == r.utf16Range
                    && l.displayLabel == r.displayLabel
            default:
                return false
            }
        }

        private func rectsApproximatelyEqual(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
            let epsilon: CGFloat = 0.25
            return abs(lhs.origin.x - rhs.origin.x) <= epsilon
                && abs(lhs.origin.y - rhs.origin.y) <= epsilon
                && abs(lhs.size.width - rhs.size.width) <= epsilon
                && abs(lhs.size.height - rhs.size.height) <= epsilon
        }
    }
}

@MainActor
private final class LayoutAwareTextView: UITextView {
    var onLayoutDidChange: (@MainActor () -> Void)?
    private var lastBoundsSize: CGSize = .zero

    override func layoutSubviews() {
        super.layoutSubviews()
        if bounds.size != lastBoundsSize {
            lastBoundsSize = bounds.size
            onLayoutDidChange?()
        }
    }
}

#elseif canImport(AppKit)
import AppKit

/// macOS AppKit counterpart of `TokenTrackingTextView` using `NSTextView` with IME guard
/// and coordinate mapping into SwiftUI flipped local space.
public struct TokenTrackingTextView: NSViewRepresentable {
    @Binding public var text: String
    @Binding public var isComposing: Bool
    public var detector: TextTokenDetector
    @Binding public var detectedToken: DetectedToken?
    @Binding public var localTokenRect: CGRect
    public var font: NSFont
    public var textColor: NSColor
    public var tintColor: NSColor
    public var accessibilityIdentifier: String

    public init(
        text: Binding<String>,
        isComposing: Binding<Bool>,
        detector: TextTokenDetector,
        detectedToken: Binding<DetectedToken?>,
        localTokenRect: Binding<CGRect>,
        font: NSFont = .preferredFont(forTextStyle: .body),
        textColor: NSColor = .labelColor,
        tintColor: NSColor = .controlAccentColor,
        accessibilityIdentifier: String = "composer_text_view"
    ) {
        self._text = text
        self._isComposing = isComposing
        self.detector = detector
        self._detectedToken = detectedToken
        self._localTokenRect = localTokenRect
        self.font = font
        self.textColor = textColor
        self.tintColor = tintColor
        self.accessibilityIdentifier = accessibilityIdentifier
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    public func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder

        let textView = NSTextView()
        textView.drawsBackground = false
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.font = font
        textView.textColor = textColor
        textView.insertionPointColor = tintColor
        textView.textContainerInset = NSSize(width: 4, height: 8)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.setAccessibilityIdentifier(accessibilityIdentifier)
        textView.delegate = context.coordinator
        textView.string = text

        scrollView.documentView = textView
        context.coordinator.scheduleEvaluation(for: textView)
        return scrollView
    }

    public func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView else { return }
        let coordinator = context.coordinator
        coordinator.parent = self

        if textView.font != font {
            textView.font = font
        }
        if textView.textColor != textColor {
            textView.textColor = textColor
        }
        if textView.insertionPointColor != tintColor {
            textView.insertionPointColor = tintColor
        }
        textView.setAccessibilityIdentifier(accessibilityIdentifier)

        if textView.hasMarkedText() {
            coordinator.syncComposingStateIfNeeded(true)
            return
        }

        if textView.string != text {
            coordinator.applyExternalText(text, to: textView)
        } else {
            coordinator.scheduleEvaluation(for: textView)
        }
    }

    @MainActor
    public final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: TokenTrackingTextView
        private var isApplyingExternalText = false
        private var evaluationTask: Task<Void, Never>?

        public init(parent: TokenTrackingTextView) {
            self.parent = parent
            super.init()
        }

        deinit {
            evaluationTask?.cancel()
        }

        public func textDidChange(_ notification: Notification) {
            guard !isApplyingExternalText,
                  let textView = notification.object as? NSTextView else { return }

            if textView.hasMarkedText() {
                if !parent.isComposing {
                    parent.isComposing = true
                }
                return
            }

            if parent.isComposing {
                parent.isComposing = false
            }

            let content = textView.string
            if parent.text != content {
                parent.text = content
            }

            evaluateAndPublish(for: textView, content: content)
        }

        func applyExternalText(_ newText: String, to textView: NSTextView) {
            isApplyingExternalText = true
            let previousSelection = textView.selectedRange()
            textView.string = newText
            let maxUTF16Length = (newText as NSString).length
            let clampedLocation = min(max(previousSelection.location, 0), maxUTF16Length)
            let clampedLength = min(max(previousSelection.length, 0), maxUTF16Length - clampedLocation)
            textView.setSelectedRange(NSRange(location: clampedLocation, length: clampedLength))
            isApplyingExternalText = false

            scheduleEvaluation(for: textView)
        }

        func syncComposingStateIfNeeded(_ composing: Bool) {
            guard parent.isComposing != composing else { return }
            evaluationTask?.cancel()
            evaluationTask = Task { @MainActor [weak self] in
                guard let self, !Task.isCancelled else { return }
                if self.parent.isComposing != composing {
                    self.parent.isComposing = composing
                }
            }
        }

        func scheduleEvaluation(for textView: NSTextView) {
            evaluationTask?.cancel()
            evaluationTask = Task { @MainActor [weak self, weak textView] in
                guard let self, let textView, !Task.isCancelled else { return }
                if textView.hasMarkedText() {
                    if !self.parent.isComposing {
                        self.parent.isComposing = true
                    }
                    return
                }
                if self.parent.isComposing {
                    self.parent.isComposing = false
                }
                self.evaluateAndPublish(for: textView, content: textView.string)
            }
        }

        private func evaluateAndPublish(for textView: NSTextView, content: String) {
            guard !textView.hasMarkedText() else { return }

            let token = parent.detector.detect(in: content, isComposing: false)
            let resolvedRect: CGRect
            if let token {
                resolvedRect = resolveLocalTokenRect(for: token, in: textView, content: content)
            } else {
                resolvedRect = .zero
            }

            if !tokensEqual(parent.detectedToken, token) {
                parent.detectedToken = token
            }
            if !rectsApproximatelyEqual(parent.localTokenRect, resolvedRect) {
                parent.localTokenRect = resolvedRect
            }
        }

        private func resolveLocalTokenRect(
            for token: DetectedToken,
            in textView: NSTextView,
            content: String
        ) -> CGRect {
            let utf16Range = token.utf16Range
            let utf16Length = (content as NSString).length
            guard utf16Range.location != NSNotFound,
                  utf16Range.location >= 0,
                  utf16Range.length > 0,
                  NSMaxRange(utf16Range) <= utf16Length else {
                return .zero
            }

            guard let layoutManager = textView.layoutManager,
                  let textContainer = textView.textContainer else {
                return .zero
            }

            layoutManager.ensureLayout(for: textContainer)
            let glyphRange = layoutManager.glyphRange(forCharacterRange: utf16Range, actualCharacterRange: nil)
            var rect = layoutManager.boundingRect(forGlyphRange: glyphRange, in: textContainer)
            let origin = textView.textContainerOrigin
            rect.origin.x += origin.x
            rect.origin.y += origin.y

            if let scrollView = textView.enclosingScrollView {
                let visibleOrigin = scrollView.contentView.bounds.origin
                rect.origin.x -= visibleOrigin.x
                rect.origin.y -= visibleOrigin.y
            }

            return ElasticMath.sanitizedRect(rect) ?? .zero
        }

        private func tokensEqual(_ lhs: DetectedToken?, _ rhs: DetectedToken?) -> Bool {
            switch (lhs, rhs) {
            case (nil, nil):
                return true
            case let (l?, r?):
                return l.matchedText == r.matchedText
                    && l.utf16Range == r.utf16Range
                    && l.displayLabel == r.displayLabel
            default:
                return false
            }
        }

        private func rectsApproximatelyEqual(_ lhs: CGRect, _ rhs: CGRect) -> Bool {
            let epsilon: CGFloat = 0.25
            return abs(lhs.origin.x - rhs.origin.x) <= epsilon
                && abs(lhs.origin.y - rhs.origin.y) <= epsilon
                && abs(lhs.size.width - rhs.size.width) <= epsilon
                && abs(lhs.size.height - rhs.size.height) <= epsilon
        }
    }
}
#endif
