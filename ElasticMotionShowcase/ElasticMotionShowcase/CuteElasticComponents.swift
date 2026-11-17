import SwiftUI

// MARK: - Pattern 5: Squishy Volume-Preserving Button Style

/// 押下時に体積を保ったまま横へむにゅっと潰れ、離すとぷるんと跳ねるボタンスタイル。
struct SquishyPillButtonStyle: ButtonStyle {
    var pressScaleX: CGFloat = 1.07
    var pressScaleY: CGFloat = 0.90

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                x: configuration.isPressed && !reduceMotion ? pressScaleX : 1.0,
                y: configuration.isPressed && !reduceMotion ? pressScaleY : 1.0,
                anchor: .center
            )
            .brightness(configuration.isPressed ? -0.03 : 0)
            .animation(
                configuration.isPressed ? ElasticMotion.squishPress : ElasticMotion.squishRelease,
                value: configuration.isPressed
            )
    }
}

// MARK: - Pattern 6: Elastic Jelly Segmented Pill Bar

/// タブ移動時に進行方向の端が先行し、逆端が追従して伸び縮みするゼリー風セグメントバー。
struct ElasticSegmentedBar: View {
    let items: [String]
    @Binding var selection: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tabFrames: [Int: CGRect] = [:]
    @State private var pillMinX: CGFloat = 0
    @State private var pillMaxX: CGFloat = 0
    @State private var pillHeight: CGFloat = 34
    @State private var initialized = false

    var body: some View {
        ZStack(alignment: .leading) {
            if initialized && pillMaxX > pillMinX {
                Capsule()
                    .fill(.white.opacity(0.92))
                    .shadow(color: ElasticMotion.accentPurple.opacity(0.10), radius: 8, y: 3)
                    .frame(width: max(20, pillMaxX - pillMinX), height: pillHeight)
                    .offset(x: pillMinX)
            }

            HStack(spacing: 4) {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, title in
                    Button {
                        select(idx)
                    } label: {
                        Text(title)
                            .font(.subheadline.weight(selection == idx ? .semibold : .medium))
                            .foregroundStyle(selection == idx ? ElasticMotion.sendEnabled : Color.primary.opacity(0.55))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(SquishyPillButtonStyle(pressScaleX: 1.05, pressScaleY: 0.92))
                    .accessibilityIdentifier("seg_tab_\(idx)")
                    .onGeometryChange(for: CGRect.self) { proxy in
                        proxy.frame(in: .named("elasticSegSpace"))
                    } action: { rect in
                        let previous = tabFrames[idx]
                        tabFrames[idx] = rect
                        if idx == selection && !initialized {
                            pillMinX = rect.minX
                            pillMaxX = rect.maxX
                            pillHeight = rect.height
                            initialized = true
                        } else if idx == selection, let previous, abs(previous.width - rect.width) > 1.5 {
                            pillMinX = rect.minX
                            pillMaxX = rect.maxX
                            pillHeight = rect.height
                        }
                    }
                }
            }
        }
        .padding(4)
        .background(ElasticMotion.softLavender.opacity(0.55), in: Capsule())
        .coordinateSpace(name: "elasticSegSpace")
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func select(_ newIndex: Int) {
        guard newIndex != selection, let target = tabFrames[newIndex] else {
            selection = newIndex
            return
        }
        let movingRight = newIndex > selection
        selection = newIndex

        if reduceMotion {
            withAnimation(.easeOut(duration: 0.16)) {
                pillMinX = target.minX
                pillMaxX = target.maxX
                pillHeight = target.height
            }
            return
        }

        // 先行端は速く、追従端は少し遅れるため移動中にカプセルが横に伸びる
        let fast = Animation.spring(response: 0.28, dampingFraction: 0.56)
        let slow = Animation.spring(response: 0.44, dampingFraction: 0.64)

        withAnimation(movingRight ? slow : fast) {
            pillMinX = target.minX
        }
        withAnimation(movingRight ? fast : slow) {
            pillMaxX = target.maxX
            pillHeight = target.height
        }
    }
}

// MARK: - Pattern 7: Jelly Entrance + Rubber-Band Pull Card

/// 出現時の時差スカッシュ＆ストレッチと、ドラッグ時のラバーバンド弾性反発を持つカードコンテナ。
struct JellyRubberCard<Content: View>: View {
    var appearIndex: Int = 0
    var useHighPriorityDrag: Bool = false
    @ViewBuilder var content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var dragOffset: CGSize = .zero
    @State private var settleTilt: CGFloat = 0

    private var rubberDrag: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !reduceMotion else { return }
                dragOffset = CGSize(
                    width: rubberBand(value.translation.width, limit: 42),
                    height: rubberBand(value.translation.height, limit: 34)
                )
            }
            .onEnded { _ in
                withAnimation(ElasticMotion.rubberSnap) {
                    dragOffset = .zero
                    settleTilt = 0
                }
            }
    }

    var body: some View {
        let stretchX = 1.0 - min(abs(dragOffset.height) / 360, 0.06) + min(abs(dragOffset.width) / 260, 0.07)
        let stretchY = 1.0 + min(abs(dragOffset.height) / 260, 0.07) - min(abs(dragOffset.width) / 360, 0.05)

        let base = content()
            .scaleEffect(
                x: appeared ? (reduceMotion ? 1.0 : stretchX) : 0.90,
                y: appeared ? (reduceMotion ? 1.0 : stretchY) : 1.08,
                anchor: .center
            )
            .opacity(appeared ? 1 : 0)
            .offset(dragOffset)
            .rotationEffect(.degrees(Double(dragOffset.width) * 0.03 + settleTilt))
            .task {
                guard !appeared else { return }
                if !reduceMotion && appearIndex > 0 {
                    try? await Task.sleep(for: .milliseconds(appearIndex * 55))
                }
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : ElasticMotion.jellyPop) {
                    appeared = true
                }
            }

        if useHighPriorityDrag {
            base.highPriorityGesture(rubberDrag)
        } else {
            base.gesture(rubberDrag)
        }
    }

    private func rubberBand(_ value: CGFloat, limit: CGFloat) -> CGFloat {
        let sign: CGFloat = value >= 0 ? 1 : -1
        let absVal = abs(value)
        return sign * (limit * absVal) / (absVal + limit)
    }
}

// MARK: - Pattern 8: Sparkle Pop Toggle & Rolling Counter

/// タップでむにゅっと縮んで跳ね上がり、周囲にパステル粒が弾けるトグルボタン。
struct SparklePopToggle: View {
    @Binding var isOn: Bool
    @Binding var count: Int
    var symbolName: String = "heart.fill"
    var activeColor: Color = ElasticMotion.pillPurple

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var burstProgress: CGFloat = 0
    @State private var burstOpacity: CGFloat = 0
    @State private var iconScale: CGFloat = 1.0
    @State private var animTask: Task<Void, Never>?

    var body: some View {
        Button {
            toggle()
        } label: {
            HStack(spacing: 6) {
                ZStack {
                    ForEach(0..<6, id: \.self) { idx in
                        let angle = Double(idx) * (Double.pi * 2 / 6) - Double.pi / 6
                        let radius = 18 * burstProgress
                        Circle()
                            .fill(idx.isMultiple(of: 2) ? activeColor : Color.pink.opacity(0.85))
                            .frame(width: 5 * (1 - burstProgress * 0.65), height: 5 * (1 - burstProgress * 0.65))
                            .offset(
                                x: cos(angle) * radius,
                                y: sin(angle) * radius
                            )
                            .opacity(burstOpacity)
                    }

                    Image(systemName: isOn ? symbolName : symbolName.replacingOccurrences(of: ".fill", with: ""))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(isOn ? activeColor : Color.secondary)
                        .scaleEffect(iconScale)
                }
                .frame(width: 24, height: 24)

                Text("\(count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(isOn ? activeColor : Color.secondary)
                    .contentTransition(.numericText(countsDown: !isOn))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(isOn ? activeColor.opacity(0.14) : Color.white.opacity(0.85))
            )
            .overlay(
                Capsule()
                    .strokeBorder(isOn ? activeColor.opacity(0.28) : Color.black.opacity(0.06), lineWidth: 1)
            )
        }
        .buttonStyle(SquishyPillButtonStyle(pressScaleX: 1.09, pressScaleY: 0.88))
        .sensoryFeedback(.impact(flexibility: .soft), trigger: isOn)
    }

    private func toggle() {
        animTask?.cancel()
        withAnimation(ElasticMotion.microFade) {
            isOn.toggle()
            count += isOn ? 1 : -1
        }
        guard !reduceMotion else { return }

        if isOn {
            burstProgress = 0
            burstOpacity = 1
            iconScale = 0.72
            withAnimation(ElasticMotion.sparkleBurst) {
                iconScale = 1.24
                burstProgress = 1
            }
            animTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(160))
                guard !Task.isCancelled else { return }
                withAnimation(ElasticMotion.squishRelease) {
                    iconScale = 1.0
                }
                withAnimation(.easeOut(duration: 0.22)) {
                    burstOpacity = 0
                }
            }
        } else {
            withAnimation(ElasticMotion.liquidClose) {
                iconScale = 1.0
                burstOpacity = 0
            }
        }
    }
}

// MARK: - Pattern 9: Floating Jelly Toast Pill

/// アイコンの点からぷるんと横展開し、用が済むとオーバーシュートなしで収納されるトースト。
struct JellyToastPill: View {
    let message: String?
    var icon: String = "checkmark.circle.fill"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false
    @State private var visible = false
    @State private var toastTask: Task<Void, Never>?

    var body: some View {
        Group {
            if visible, let text = message {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    if expanded {
                        Text(text)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .transition(.opacity.combined(with: .move(edge: .leading)))
                    }
                }
                .padding(.horizontal, expanded ? 16 : 10)
                .frame(height: 38)
                .background(ElasticMotion.pillPurple, in: Capsule())
                .clipShape(Capsule())
                .shadow(color: ElasticMotion.pillPurple.opacity(0.28), radius: 12, y: 5)
                .scaleEffect(expanded ? 1.0 : 0.78)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
                .accessibilityIdentifier("jelly_toast")
            }
        }
        .onChange(of: message) { _, newValue in
            toastTask?.cancel()
            guard newValue != nil else {
                withAnimation(ElasticMotion.toastClose) {
                    expanded = false
                    visible = false
                }
                return
            }
            withAnimation(reduceMotion ? .easeOut(duration: 0.15) : ElasticMotion.toastOpen) {
                visible = true
            }
            toastTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(70))
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? .easeOut(duration: 0.15) : ElasticMotion.toastOpen) {
                    expanded = true
                }
            }
        }
    }
}
