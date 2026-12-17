// @elastic-layer: Layer 2 (Practical Component)
// @platforms: iOS 17+, macOS 14+
// @keywords: asyncButton, loading, morph, success, failure, submit, CTA

import ElasticMotionFoundation
import ElasticMotionCore
import SwiftUI

/// Lifecycle state for `ElasticAsyncButton`.
public enum ElasticAsyncState: Sendable, Equatable {
    case idle
    case loading
    case success
    case failure
}

/// Morphing async action button transitioning elastically across `.idle`, `.loading`,
/// `.success`, and `.failure` states with synchronized haptics and error shake.
public struct ElasticAsyncButton: View {
    private let title: String
    private let state: ElasticAsyncState
    private let successTitle: String
    private let failureTitle: String
    private let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity
    @Environment(\.elasticHapticsEnabled) private var hapticsEnabled
    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    @State private var failureShakeTrigger: Int = 0

    public init(
        title: String,
        state: ElasticAsyncState,
        successTitle: String = "Done",
        failureTitle: String = "Retry",
        action: @escaping () -> Void
    ) {
        self.title = title
        self.state = state
        self.successTitle = successTitle
        self.failureTitle = failureTitle
        self.action = action
    }

    public var body: some View {
        let morphAnimation = ElasticMotion.animation(
            .snappyElastic,
            intensity: intensity,
            initialVelocity: 0,
            reduceMotion: reduceMotion
        )
        let cornerRadius: CGFloat = state == .loading ? 24 : 14

        Button {
            guard state != .loading else { return }
            action()
        } label: {
            ZStack {
                switch state {
                case .idle:
                    Text(title)
                        .font(.headline)
                        .lineLimit(1)
                        .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1.0 : 0.92)))

                case .loading:
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(theme.onAccent)
                        .controlSize(.regular)
                        .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1.0 : 0.75)))

                case .success:
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark")
                            .font(.headline.weight(.bold))
                            .symbolEffect(.bounce, value: state == .success && !reduceMotion)
                        Text(successTitle)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1.0 : 0.88)))

                case .failure:
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.semibold))
                        Text(failureTitle)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1.0 : 0.92)))
                }
            }
            .foregroundStyle(theme.onAccent)
            .frame(
                minWidth: state == .loading ? 56 : nil,
                maxWidth: state == .loading ? 56 : .infinity,
                minHeight: 48,
                maxHeight: 48
            )
            .padding(.horizontal, state == .loading ? 0 : 20)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(backgroundColor)
            }
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
        .buttonStyle(.elastic(intensity: intensity, haptics: hapticsEnabled))
        .disabled(state == .loading || !isEnabled)
        .opacity(isEnabled ? 1.0 : 0.55)
        .elasticErrorShake(
            trigger: failureShakeTrigger,
            highlightColor: theme.destructive,
            amplitude: 9,
            cornerRadius: cornerRadius
        )
        .animation(morphAnimation, value: state)
        .frame(maxWidth: .infinity, alignment: .center)
        .accessibilityLabel(accessibilityLabelText)
        .onChange(of: state) { oldValue, newValue in
            guard oldValue != newValue else { return }
            handleStateTransition(to: newValue)
        }
    }

    private var backgroundColor: Color {
        switch state {
        case .idle, .loading:
            return theme.accent
        case .success:
            return Color.green
        case .failure:
            return theme.destructive
        }
    }

    private var accessibilityLabelText: String {
        switch state {
        case .idle:
            return title
        case .loading:
            return "\(title), loading"
        case .success:
            return successTitle
        case .failure:
            return failureTitle
        }
    }

    private func handleStateTransition(to newState: ElasticAsyncState) {
        switch newState {
        case .idle, .loading:
            break
        case .success:
            if hapticsEnabled {
                ElasticHapticEngine.shared.playTransient(intensity: 0.72, sharpness: 0.45)
            }
        case .failure:
            failureShakeTrigger &+= 1
        }
    }
}
