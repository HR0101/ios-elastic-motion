import ElasticMotion
import SwiftUI

struct MemoComposerView: View {
    @Binding var isPresented: Bool
    let onCommit: (MemoItem) -> Void
    let onSaveDraft: (String) -> Void
    let onShowToast: (String, String) -> Void

    @Environment(\.elasticMotionTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.elasticMotionIntensity) private var intensity

    @State private var text: String = ""
    @State private var isComposing: Bool = false
    @State private var detectedToken: DetectedToken?
    @State private var localTokenRect: CGRect = .zero
    @State private var textViewFrame: CGRect = .zero
    @State private var targetPoint: CGPoint = .zero

    @State private var isCancelExpanded: Bool = false
    @State private var stateMachine = DetectionStateMachine()
    @State private var underlineTrimStart: CGFloat = 0
    @State private var underlineTrimEnd: CGFloat = 0
    @State private var flightProgress: CGFloat = 0
    @State private var flightTask: Task<Void, Never>?

    private let detector = TextTokenDetector()
    private let coordinateSpaceName = "composerOverlaySpace"

    private var globalTokenRect: CGRect {
        guard ElasticMath.isValidRect(localTokenRect),
              ElasticMath.isValidRect(textViewFrame) else {
            return .zero
        }
        return localTokenRect.offsetBy(dx: textViewFrame.minX, dy: textViewFrame.minY)
    }

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 14) {
                LiquidCancelHeaderView(
                    isExpanded: $isCancelExpanded,
                    useNativeLiquidGlass: true,
                    labels: .japanese,
                    onDiscard: {
                        flightTask?.cancel()
                        isPresented = false
                    },
                    onSaveDraft: {
                        flightTask?.cancel()
                        onSaveDraft(text)
                        isPresented = false
                    }
                )

                TokenTrackingTextView(
                    text: $text,
                    isComposing: $isComposing,
                    detector: detector,
                    detectedToken: $detectedToken,
                    localTokenRect: $localTokenRect
                )
                .frame(minHeight: 150, maxHeight: 220)
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(theme.softSurface.opacity(0.65))
                )
                .background {
                    GeometryReader { proxy in
                        Color.clear
                            .onAppear {
                                textViewFrame = proxy.frame(in: .named(coordinateSpaceName))
                            }
                            .onChange(of: proxy.frame(in: .named(coordinateSpaceName))) { _, newFrame in
                                textViewFrame = newFrame
                            }
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        text = "明日の16時にデザインレビュー"
                    } label: {
                        Label("Demo Fill", systemImage: "wand.and.stars")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(theme.ink)
                            .background(Capsule().fill(theme.softSurface))
                    }
                    .buttonStyle(.elasticPill)
                    .accessibilityIdentifier("demo_fill_btn")

                    Button {
                        onShowToast(
                            detectedToken.map { "Reminder: \($0.displayLabel)" } ?? "Reminder target ready",
                            "bell.badge.fill"
                        )
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "bell.badge.fill")
                                .font(.caption.weight(.semibold))
                            if stateMachine.phase == .pillActive, let token = detectedToken {
                                Text(token.displayLabel)
                                    .font(.caption.weight(.semibold))
                                    .transition(.opacity)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(stateMachine.phase == .pillActive ? theme.onAccent : theme.accent)
                        .background(
                            Capsule()
                                .fill(stateMachine.phase == .pillActive ? theme.accent : theme.softSurface)
                        )
                    }
                    .buttonStyle(.elasticPill)
                    .background {
                        GeometryReader { proxy in
                            let frame = proxy.frame(in: .named(coordinateSpaceName))
                            let center = CGPoint(x: frame.midX, y: frame.midY)
                            Color.clear
                                .onAppear {
                                    targetPoint = center
                                }
                                .onChange(of: frame) { _, newFrame in
                                    targetPoint = CGPoint(x: newFrame.midX, y: newFrame.midY)
                                }
                        }
                    }
                    .accessibilityIdentifier("reminder_pill_btn")

                    Spacer()

                    Button {
                        commitMemo()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(theme.onAccent)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                          ? theme.disabledControl
                                          : theme.accent)
                            )
                    }
                    .buttonStyle(.elasticPill)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Send memo")
                    .accessibilityIdentifier("composer_send_btn")
                }
            }
            .padding(20)

            DetectionFlightLayer(
                phase: stateMachine.phase,
                tokenRect: globalTokenRect,
                targetPoint: targetPoint,
                underlineTrimStart: underlineTrimStart,
                underlineTrimEnd: underlineTrimEnd,
                flightProgress: flightProgress
            )
        }
        .coordinateSpace(name: coordinateSpaceName)
        .onChange(of: detectedToken) { _, newToken in
            handleTokenChange(newToken)
        }
        .onDisappear {
            flightTask?.cancel()
            flightTask = nil
        }
    }

    private func handleTokenChange(_ token: DetectedToken?) {
        flightTask?.cancel()
        flightTask = nil

        guard token != nil, !isComposing else {
            stateMachine.reset()
            underlineTrimStart = 0
            underlineTrimEnd = 0
            flightProgress = 0
            return
        }

        if reduceMotion {
            stateMachine.activatePillImmediately()
            return
        }

        stateMachine.reset()
        underlineTrimStart = 0
        underlineTrimEnd = 0
        flightProgress = 0

        flightTask = Task {
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled, !isComposing else { return }

            stateMachine.beginUnderline()
            withAnimation(.easeOut(duration: 0.22)) {
                underlineTrimEnd = 1.0
            }

            try? await Task.sleep(for: .milliseconds(220))
            guard !Task.isCancelled else { return }

            stateMachine.beginCondensing()
            withAnimation(.easeIn(duration: 0.16)) {
                underlineTrimStart = 1.0
            }

            try? await Task.sleep(for: .milliseconds(160))
            guard !Task.isCancelled else { return }

            stateMachine.beginFlight()
            withAnimation(ElasticMotion.animation(.pillExpand, intensity: intensity, reduceMotion: reduceMotion)) {
                flightProgress = 1.0
            }

            try? await Task.sleep(for: .milliseconds(320))
            guard !Task.isCancelled else { return }

            withAnimation(ElasticMotion.animation(.pillExpand, intensity: intensity, reduceMotion: reduceMotion)) {
                _ = stateMachine.activatePill()
            }
        }
    }

    private func commitMemo() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let item = MemoItem(
            title: String(trimmed.prefix(36)),
            body: trimmed,
            category: .design,
            tag: "New Note",
            updatedAtLabel: "Just now",
            reminderLabel: detectedToken?.displayLabel
        )
        flightTask?.cancel()
        onCommit(item)
        isPresented = false
    }
}
