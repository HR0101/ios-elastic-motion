// @elastic-layer: Layer 2 (Form Input Component)
// @platforms: iOS 17.0 - 27.x, iPadOS 17.0 - 27.x, macOS 14.0 - 27.x
// @keywords: text field, form input, secure field, focus ring, validation, error shake, clear button, haptics, accessibility

import ElasticMotionCore
import ElasticMotionFoundation
import SwiftUI

/// A tactile form input component with spring-animated focus ring, optional secure entry,
/// animated clear control, and damped error-shake feedback.
public struct ElasticTextField: View {
    @Environment(\.elasticTheme) private var elasticTheme
    @Environment(\.elasticMotionIntensity) private var motionIntensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.isEnabled) private var isEnabled

    @FocusState private var isFocused: Bool
    @State private var isTextRevealed: Bool = false

    private let title: String
    @Binding private var text: String
    private let prompt: String?
    private let systemImage: String?
    private let isSecure: Bool
    private let errorMessage: String?
    private let errorTrigger: Int
    private let showsClearButton: Bool
    private let onSubmit: (() -> Void)?

    public init(
        _ title: String,
        text: Binding<String>,
        prompt: String? = nil,
        systemImage: String? = nil,
        isSecure: Bool = false,
        errorMessage: String? = nil,
        errorTrigger: Int = 0,
        showsClearButton: Bool = true,
        onSubmit: (() -> Void)? = nil
    ) {
        self.title = title
        self._text = text
        self.prompt = prompt
        self.systemImage = systemImage
        self.isSecure = isSecure
        self.errorMessage = errorMessage
        self.errorTrigger = errorTrigger
        self.showsClearButton = showsClearButton
        self.onSubmit = onSubmit
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: elasticTheme.spacing.xs) {
            inputContainer
                .elasticShake(trigger: errorTrigger)

            if let resolvedErrorMessage {
                errorRow(message: resolvedErrorMessage)
            }
        }
        .animation(popAnimation, value: resolvedErrorMessage)
        .opacity(isEnabled ? 1.0 : 0.55)
        .onChange(of: isFocused) { _, focused in
            if focused && hapticsEnabled {
                ElasticHapticEngine.shared.detent()
            }
        }
    }

    // MARK: - Subviews

    private var inputContainer: some View {
        let shape = RoundedRectangle(cornerRadius: elasticTheme.radius.md, style: .continuous)

        return HStack(spacing: elasticTheme.spacing.sm) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(elasticTheme.typography.callout.font())
                    .foregroundStyle(leadingIconColor)
                    .accessibilityHidden(true)
            }

            textInputControl
                .font(elasticTheme.typography.body.font())
                .foregroundStyle(theme.ink)
                .tint(hasError ? theme.destructive : theme.accent)
                .textFieldStyle(.plain)
                .focusEffectDisabled()
                .focused($isFocused)
                .submitLabel(.done)
                .onSubmit {
                    onSubmit?()
                }
                .accessibilityLabel(title)
                .accessibilityHint(accessibilityHintText)

            if showsClearButton && !text.isEmpty && isEnabled {
                clearButton
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .scale(scale: 0.72).combined(with: .opacity)
                    )
            }

            if isSecure && isEnabled {
                secureVisibilityButton
            }
        }
        .padding(.horizontal, elasticTheme.spacing.md)
        .padding(.vertical, elasticTheme.spacing.xs)
        .frame(minHeight: 44)
        .background(shape.fill(surfaceColor))
        .overlay(
            shape.strokeBorder(borderColor, lineWidth: borderLineWidth)
        )
        .overlay(
            RoundedRectangle(cornerRadius: elasticTheme.radius.md + 2, style: .continuous)
                .stroke(focusHaloColor, lineWidth: isFocused ? 3.5 : 0)
                .padding(-2)
        )
        .contentShape(shape)
        .onTapGesture {
            if isEnabled {
                isFocused = true
            }
        }
        .animation(focusAnimation, value: isFocused)
        .animation(focusAnimation, value: hasError)
        .animation(popAnimation, value: text.isEmpty)
    }

    @ViewBuilder
    private var textInputControl: some View {
        let promptText = Text(prompt ?? title)
            .foregroundStyle(theme.ink.opacity(0.45))

        if isSecure && !isTextRevealed {
            SecureField(title, text: $text, prompt: promptText)
        } else {
            TextField(title, text: $text, prompt: promptText)
        }
    }

    private var clearButton: some View {
        Button {
            if hapticsEnabled {
                ElasticHapticEngine.shared.impact(intensity: 0.35, sharpness: 0.65)
            }
            withAnimation(popAnimation) {
                text = ""
            }
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(elasticTheme.typography.callout.font())
                .foregroundStyle(theme.ink.opacity(0.45))
                .frame(minWidth: 28, minHeight: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Clear \(title)")
    }

    private var secureVisibilityButton: some View {
        Button {
            if hapticsEnabled {
                ElasticHapticEngine.shared.detent()
            }
            let wasFocused = isFocused
            withAnimation(focusAnimation) {
                isTextRevealed.toggle()
            }
            if wasFocused {
                isFocused = true
            }
        } label: {
            Image(systemName: isTextRevealed ? "eye.slash.fill" : "eye.fill")
                .font(elasticTheme.typography.callout.font())
                .foregroundStyle(theme.ink.opacity(0.55))
                .frame(minWidth: 28, minHeight: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isTextRevealed ? "Hide \(title)" : "Show \(title)")
    }

    private func errorRow(message: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: elasticTheme.spacing.xxs) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(elasticTheme.typography.caption.font())
                .accessibilityHidden(true)

            Text(message)
                .font(elasticTheme.typography.caption.font())
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(theme.destructive)
        .padding(.horizontal, elasticTheme.spacing.xxs)
        .transition(
            reduceMotion
                ? .opacity
                : .move(edge: .top).combined(with: .opacity)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Error: \(message)")
    }

    // MARK: - Tokens & Computed Styling

    private var theme: ElasticMotionTheme {
        elasticTheme.colors
    }

    private var resolvedErrorMessage: String? {
        guard let errorMessage, !errorMessage.isEmpty else { return nil }
        return errorMessage
    }

    private var hasError: Bool {
        resolvedErrorMessage != nil
    }

    private var surfaceColor: Color {
        reduceTransparency ? theme.opaqueSurface : theme.softSurface
    }

    private var borderColor: Color {
        if hasError {
            return theme.destructive
        }
        if isFocused {
            return theme.accent
        }
        return theme.ink.opacity(reduceTransparency ? 0.28 : 0.16)
    }

    private var borderLineWidth: CGFloat {
        if isFocused {
            return 2.0
        }
        return hasError ? 1.5 : 1.0
    }

    private var focusHaloColor: Color {
        guard isFocused else { return .clear }
        let baseColor = hasError ? theme.destructive : theme.accent
        return baseColor.opacity(reduceTransparency ? 0.30 : 0.18)
    }

    private var leadingIconColor: Color {
        if hasError {
            return theme.destructive
        }
        if isFocused {
            return theme.accent
        }
        return theme.ink.opacity(0.6)
    }

    private var accessibilityHintText: String {
        if let resolvedErrorMessage {
            return "Error: \(resolvedErrorMessage)"
        }
        return ""
    }

    private var focusAnimation: Animation {
        ElasticMotion.animation(
            elasticTheme.motion.detent,
            intensity: motionIntensity,
            reduceMotion: reduceMotion
        )
    }

    private var popAnimation: Animation {
        ElasticMotion.animation(
            elasticTheme.motion.pop,
            intensity: motionIntensity,
            reduceMotion: reduceMotion
        )
    }
}
