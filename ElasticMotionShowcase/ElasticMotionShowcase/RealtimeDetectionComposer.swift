import SwiftUI
import UIKit

// MARK: - Pattern 3: Detection Flight Overlay

enum DetectionPhase: Equatable {
    case idle
    case drawingUnderline
    case condensingOrb
    case flyingOrb
    case pillActive
}

func quadBezierPoint(t: CGFloat, p0: CGPoint, control: CGPoint, p1: CGPoint) -> CGPoint {
    let u = 1 - t
    return CGPoint(
        x: u * u * p0.x + 2 * u * t * control.x + t * t * p1.x,
        y: u * u * p0.y + 2 * u * t * control.y + t * t * p1.y
    )
}

struct DetectionFlightLayer: View, @MainActor Animatable {
    var phase: DetectionPhase
    var tokenRect: CGRect
    var bellCenter: CGPoint
    var underlineTrimStart: CGFloat
    var underlineTrimEnd: CGFloat
    var flightProgress: CGFloat

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(underlineTrimStart, AnimatablePair(underlineTrimEnd, flightProgress)) }
        set {
            underlineTrimStart = newValue.first
            underlineTrimEnd = newValue.second.first
            flightProgress = newValue.second.second
        }
    }

    var body: some View {
        ZStack {
            if (phase == .drawingUnderline || phase == .condensingOrb), !tokenRect.isEmpty {
                Path { path in
                    let y = tokenRect.maxY + 1.5
                    path.move(to: CGPoint(x: tokenRect.minX, y: y))
                    path.addLine(to: CGPoint(x: tokenRect.maxX, y: y))
                }
                .trim(from: underlineTrimStart, to: underlineTrimEnd)
                .stroke(ElasticMotion.accentPurple, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            }

            if (phase == .condensingOrb || phase == .flyingOrb), !tokenRect.isEmpty, bellCenter != .zero {
                let p0 = CGPoint(x: tokenRect.maxX, y: tokenRect.maxY + 1.5)
                let control = CGPoint(
                    x: p0.x + (bellCenter.x - p0.x) * 0.35,
                    y: p0.y - 7
                )
                let pos = phase == .condensingOrb
                    ? p0
                    : quadBezierPoint(t: flightProgress, p0: p0, control: control, p1: bellCenter)
                let diameter: CGFloat = phase == .condensingOrb ? 9.5 : (9.5 - 4.8 * flightProgress)

                Circle()
                    .fill(ElasticMotion.accentPurple)
                    .frame(width: diameter, height: diameter)
                    .shadow(color: ElasticMotion.accentPurple.opacity(0.35), radius: 3)
                    .position(pos)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - UITextView Wrapper for Exact Token Bounds

struct TokenTrackingTextView: UIViewRepresentable {
    @Binding var text: String
    var targetToken: String
    @Binding var localTokenRect: CGRect

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextView {
        let tv = UITextView()
        tv.delegate = context.coordinator
        tv.backgroundColor = .clear
        tv.font = .systemFont(ofSize: 18, weight: .regular)
        tv.textColor = UIColor(ElasticMotion.sendEnabled)
        tv.tintColor = UIColor(ElasticMotion.accentPurple)
        tv.textContainerInset = UIEdgeInsets(top: 6, left: 0, bottom: 6, right: 0)
        tv.textContainer.lineFragmentPadding = 0
        tv.isScrollEnabled = false
        tv.accessibilityIdentifier = "composer_text_view"
        return tv
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
        context.coordinator.updateTokenRect(in: uiView)
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: TokenTrackingTextView

        init(_ parent: TokenTrackingTextView) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.text = textView.text
            updateTokenRect(in: textView)
        }

        func updateTokenRect(in textView: UITextView) {
            let content = textView.text ?? ""
            guard let nsRange = findTimeTokenRange(in: content),
                  let start = textView.position(from: textView.beginningOfDocument, offset: nsRange.location),
                  let end = textView.position(from: start, offset: nsRange.length),
                  let range = textView.textRange(from: start, to: end) else {
                Task { @MainActor in
                    if self.parent.localTokenRect != .zero {
                        self.parent.localTokenRect = .zero
                    }
                }
                return
            }

            textView.layoutIfNeeded()
            let rect = textView.firstRect(for: range)
            if !rect.isNull && !rect.isInfinite {
                Task { @MainActor in
                    if self.parent.localTokenRect != rect {
                        self.parent.localTokenRect = rect
                    }
                }
            }
        }

        private func findTimeTokenRange(in string: String) -> NSRange? {
            if !parent.targetToken.isEmpty, let r = string.range(of: parent.targetToken) {
                return NSRange(r, in: string)
            }
            let pattern = #"\d{1,2}[:時]\d{0,2}"#
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: string, range: NSRange(string.startIndex..., in: string)) {
                return match.range
            }
            return nil
        }
    }
}

// MARK: - Pattern 4: Liquid Cancel Header (iOS 26 Glass + iOS 17 Canvas)

struct LiquidCancelHeaderView: View {
    @Binding var isExpanded: Bool
    var useNativeLiquidGlass: Bool
    var title: String = "メモを追加"
    var onDiscard: () -> Void
    var onSaveDraft: () -> Void

    var body: some View {
        if useNativeLiquidGlass, #available(iOS 26.0, *) {
            LiquidGlassCancelHeader(
                isExpanded: $isExpanded,
                title: title,
                onDiscard: onDiscard,
                onSaveDraft: onSaveDraft
            )
        } else {
            LiquidMetaballCancelHeader(
                isExpanded: $isExpanded,
                title: title,
                onDiscard: onDiscard,
                onSaveDraft: onSaveDraft
            )
        }
    }
}

@available(iOS 26.0, *)
struct LiquidGlassCancelHeader: View {
    @Binding var isExpanded: Bool
    var title: String
    var onDiscard: () -> Void
    var onSaveDraft: () -> Void

    @Namespace private var glassNS
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage1 = false
    @State private var stage2 = false
    @State private var showTitle = true
    @State private var iconRotation: Angle = .zero
    @State private var cascadeTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Text(title)
                .font(.headline)
                .foregroundStyle(ElasticMotion.sendEnabled)
                .opacity(showTitle ? 1 : 0)
                .blur(radius: showTitle ? 0 : 4)

            HStack {
                GlassEffectContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        Button { isExpanded.toggle() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(ElasticMotion.sendEnabled)
                                .rotationEffect(iconRotation)
                                .frame(width: 40, height: 40)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .circle)
                        .glassEffectID("close", in: glassNS)
                        .frame(width: 40, height: 40)
                        .contentShape(Circle())
                        .accessibilityIdentifier("liquid_close_btn")

                        if stage1 {
                            Button(action: onDiscard) {
                                Label("捨てる", systemImage: "trash")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(ElasticMotion.destructiveRed)
                                    .padding(.horizontal, 14)
                                    .frame(height: 40)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(.regular.interactive(), in: .capsule)
                            .glassEffectID("discard", in: glassNS)
                            .accessibilityIdentifier("liquid_discard_btn")
                        }

                        if stage2 {
                            Button(action: onSaveDraft) {
                                Label("下書きに保存", systemImage: "tray.and.arrow.down")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(ElasticMotion.sendEnabled)
                                    .padding(.horizontal, 14)
                                    .frame(height: 40)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(.regular.interactive(), in: .capsule)
                            .glassEffectID("saveDraft", in: glassNS)
                            .accessibilityIdentifier("liquid_save_btn")
                        }
                    }
                    .accessibilityElement(children: .contain)
                }
                Spacer()
                if !isExpanded {
                    Button(action: onSaveDraft) {
                        Image(systemName: "tray")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(ElasticMotion.sendEnabled)
                            .frame(width: 40, height: 40)
                    }
                    .glassEffect(.regular.interactive(), in: .circle)
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
                }
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: isExpanded)
        .onChange(of: isExpanded) { _, expanded in
            cascadeTask?.cancel()
            cascadeTask = Task { @MainActor in
                if expanded {
                    withAnimation(.easeOut(duration: 0.12)) { showTitle = false }
                    withAnimation(reduceMotion ? .linear(duration: 0.12) : ElasticMotion.iconSpin) {
                        iconRotation = .degrees(90)
                    }
                    withAnimation(reduceMotion ? .easeOut(duration: 0.15) : ElasticMotion.liquidOpen) { stage1 = true }
                    try? await Task.sleep(for: .milliseconds(110))
                    guard !Task.isCancelled, isExpanded else { return }
                    withAnimation(reduceMotion ? .easeOut(duration: 0.15) : ElasticMotion.liquidOpen) { stage2 = true }
                } else {
                    withAnimation(ElasticMotion.liquidClose) {
                        iconRotation = .zero
                        stage2 = false
                    }
                    try? await Task.sleep(for: .milliseconds(60))
                    guard !Task.isCancelled, !isExpanded else { return }
                    withAnimation(ElasticMotion.liquidClose) { stage1 = false }
                    try? await Task.sleep(for: .milliseconds(190))
                    guard !Task.isCancelled, !isExpanded else { return }
                    withAnimation(ElasticMotion.microFade) { showTitle = true }
                }
            }
        }
    }
}

struct LiquidMetaballCancelHeader: View {
    @Binding var isExpanded: Bool
    var title: String = "メモを追加"
    var onDiscard: () -> Void
    var onSaveDraft: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var p1: CGFloat = 0
    @State private var p2: CGFloat = 0
    @State private var showLabel1 = false
    @State private var showLabel2 = false
    @State private var showTitle = true
    @State private var iconRotation: Angle = .zero
    @State private var pill1Width: CGFloat = 92
    @State private var pill2Width: CGFloat = 136
    @State private var cascadeTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Text(title)
                .font(.headline)
                .foregroundStyle(ElasticMotion.sendEnabled)
                .opacity(showTitle ? 1 : 0)
                .blur(radius: showTitle ? 0 : 4)

            HStack {
                ZStack(alignment: .leading) {
                    LiquidMetaballBackdrop(p1: p1, p2: p2, w1: pill1Width, w2: pill2Width)
                        .frame(width: 48 + pill1Width + pill2Width + 32, height: 48)
                        .shadow(color: .black.opacity(0.08), radius: 7, y: 2)

                    HStack(spacing: 10) {
                        Button { isExpanded.toggle() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(ElasticMotion.sendEnabled)
                                .rotationEffect(iconRotation)
                                .frame(width: 40, height: 40)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("liquid_close_btn")

                        if showLabel1 {
                            Button(action: onDiscard) {
                                Label("捨てる", systemImage: "trash")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(ElasticMotion.destructiveRed)
                                    .padding(.horizontal, 12)
                                    .frame(height: 40)
                            }
                            .buttonStyle(.plain)
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pill1Width = max(78, $0) }
                            .offset(x: (p1 - 1) * 50)
                            .transition(.opacity.combined(with: .scale(scale: 0.90)))
                            .accessibilityIdentifier("liquid_discard_btn")
                        }

                        if showLabel2 {
                            Button(action: onSaveDraft) {
                                Label("下書きに保存", systemImage: "tray.and.arrow.down")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(ElasticMotion.sendEnabled)
                                    .padding(.horizontal, 12)
                                    .frame(height: 40)
                            }
                            .buttonStyle(.plain)
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pill2Width = max(112, $0) }
                            .offset(x: (p2 - 1) * 32)
                            .transition(.opacity.combined(with: .scale(scale: 0.90)))
                            .accessibilityIdentifier("liquid_save_btn")
                        }
                    }
                    .padding(.leading, 4)
                    .accessibilityElement(children: .contain)
                }

                Spacer()

                Button(action: onSaveDraft) {
                    Image(systemName: "tray")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ElasticMotion.sendEnabled)
                        .frame(width: 40, height: 40)
                        .background(ElasticMotion.glassFill, in: Circle())
                        .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
                .opacity(isExpanded ? 0 : 1)
                .scaleEffect(isExpanded ? 0.85 : 1)
                .animation(ElasticMotion.microFade, value: isExpanded)
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: isExpanded)
        .onChange(of: isExpanded) { _, expanded in
            cascadeTask?.cancel()
            cascadeTask = Task { @MainActor in
                if expanded {
                    withAnimation(.easeOut(duration: 0.12)) { showTitle = false }
                    withAnimation(reduceMotion ? .linear(duration: 0.12) : ElasticMotion.iconSpin) {
                        iconRotation = .degrees(90)
                    }
                    withAnimation(reduceMotion ? .easeOut(duration: 0.15) : ElasticMotion.liquidOpen) { p1 = 1 }
                    try? await Task.sleep(for: .milliseconds(75))
                    guard !Task.isCancelled, isExpanded else { return }
                    withAnimation(.easeOut(duration: 0.15)) { showLabel1 = true }
                    try? await Task.sleep(for: .milliseconds(45))
                    guard !Task.isCancelled, isExpanded else { return }
                    withAnimation(reduceMotion ? .easeOut(duration: 0.15) : ElasticMotion.liquidOpen) { p2 = 1 }
                    try? await Task.sleep(for: .milliseconds(90))
                    guard !Task.isCancelled, isExpanded else { return }
                    withAnimation(.easeOut(duration: 0.16)) { showLabel2 = true }
                } else {
                    withAnimation(.easeIn(duration: 0.08)) {
                        showLabel2 = false
                    }
                    withAnimation(ElasticMotion.liquidClose) {
                        iconRotation = .zero
                        p2 = 0
                    }
                    try? await Task.sleep(for: .milliseconds(55))
                    guard !Task.isCancelled, !isExpanded else { return }
                    withAnimation(.easeIn(duration: 0.09)) {
                        showLabel1 = false
                    }
                    withAnimation(ElasticMotion.liquidClose) { p1 = 0 }
                    try? await Task.sleep(for: .milliseconds(190))
                    guard !Task.isCancelled, !isExpanded else { return }
                    withAnimation(ElasticMotion.microFade) { showTitle = true }
                }
            }
        }
    }
}

private struct LiquidMetaballBackdrop: View, @MainActor Animatable {
    var p1: CGFloat
    var p2: CGFloat
    var w1: CGFloat
    var w2: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(p1, p2) }
        set { p1 = newValue.first; p2 = newValue.second }
    }

    var body: some View {
        Canvas { context, _ in
            context.addFilter(.alphaThreshold(min: 0.5, color: ElasticMotion.glassFill))
            context.addFilter(.blur(radius: 7))
            context.drawLayer { layer in
                layer.fill(Path(ellipseIn: CGRect(x: 4, y: 4, width: 40, height: 40)), with: .color(.white))
                if p1 > 0.01 {
                    let x1 = 4 + 50 * p1
                    let curW1 = 40 + (w1 - 40) * min(p1, 1.0)
                    layer.fill(Path(roundedRect: CGRect(x: x1, y: 4, width: curW1, height: 40), cornerRadius: 20), with: .color(.white))
                }
                if p2 > 0.01 {
                    let targetX2 = 4 + 40 + 10 + w1 + 10
                    let x2 = 54 + (targetX2 - 54) * p2
                    let curW2 = 40 + (w2 - 40) * min(p2, 1.0)
                    layer.fill(Path(roundedRect: CGRect(x: x2, y: 4, width: curW2, height: 40), cornerRadius: 20), with: .color(.white))
                }
            }
        }
    }
}

// MARK: - Complete Memo Composer Content

struct MemoComposerContent: View {
    @Binding var isPresented: Bool
    var useNativeLiquidGlass: Bool
    var onCommit: (String, Bool) -> Void
    var onSaveDraft: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var text: String = ""
    @State private var cancelExpanded = false
    @State private var localTokenRect: CGRect = .zero
    @State private var textViewFrame: CGRect = .zero
    @State private var bellCenter: CGPoint = .zero
    @State private var detectionPhase: DetectionPhase = .idle
    @State private var underlineStart: CGFloat = 0
    @State private var underlineEnd: CGFloat = 0
    @State private var flightProgress: CGFloat = 0
    @State private var pillExpanded = false
    @State private var reminderLabel: String = "明日 16:00"
    @State private var sendFlying = false
    @State private var detectionTask: Task<Void, Never>?

    private var hasText: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var tokenRectInComposer: CGRect {
        guard !localTokenRect.isEmpty, !textViewFrame.isEmpty else { return .zero }
        return CGRect(
            x: textViewFrame.minX + localTokenRect.minX,
            y: textViewFrame.minY + localTokenRect.minY,
            width: localTokenRect.width,
            height: localTokenRect.height
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
                LiquidCancelHeaderView(
                    isExpanded: $cancelExpanded,
                    useNativeLiquidGlass: useNativeLiquidGlass,
                    onDiscard: {
                        detectionTask?.cancel()
                        cancelExpanded = false
                        isPresented = false
                    },
                    onSaveDraft: {
                        detectionTask?.cancel()
                        cancelExpanded = false
                        onSaveDraft(text.isEmpty ? "下書きメモ" : text)
                        isPresented = false
                    }
                )
                .padding(.horizontal, 16)
                .padding(.top, 6)

                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("テキストや URL を入力...")
                            .font(.system(size: 18))
                            .foregroundStyle(.secondary.opacity(0.65))
                            .padding(.top, 6)
                            .allowsHitTesting(false)
                    }

                    TokenTrackingTextView(
                        text: $text,
                        targetToken: "16時",
                        localTokenRect: $localTokenRect
                    )
                    .frame(minHeight: 130, maxHeight: 190)
                    .onGeometryChange(for: CGRect.self) { proxy in
                        proxy.frame(in: .named("composerSpace"))
                    } action: { rect in
                        textViewFrame = rect
                    }
                }
                .padding(.horizontal, 20)

                if text.isEmpty {
                    Button {
                        text = "16時に歯医者"
                    } label: {
                        Label("デモ入力:「16時に歯医者」", systemImage: "sparkles")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(ElasticMotion.accentPurple)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(ElasticMotion.softLavender.opacity(0.75), in: Capsule())
                    }
                    .buttonStyle(SquishyPillButtonStyle())
                    .padding(.horizontal, 20)
                    .accessibilityIdentifier("demo_fill_btn")
                }

                Spacer(minLength: 4)

                // Bottom Toolbar inside Sheet
                HStack(spacing: 16) {
                    Image(systemName: "slider.horizontal.3")
                    Image(systemName: "photo")
                    Image(systemName: "folder")

                    // Reminder Bell / Expanding Pill
                    Button {
                        if pillExpanded {
                            withAnimation(ElasticMotion.liquidClose) {
                                pillExpanded = false
                                detectionPhase = .idle
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: pillExpanded ? "bell.badge.fill" : "bell")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(pillExpanded ? .white : ElasticMotion.accentPurple)
                                .contentTransition(.symbolEffect(.replace))
                                .onGeometryChange(for: CGRect.self) { proxy in
                                    proxy.frame(in: .named("composerSpace"))
                                } action: { rect in
                                    bellCenter = CGPoint(x: rect.midX, y: rect.midY)
                                }

                            if pillExpanded {
                                Text(reminderLabel)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .transition(.opacity.combined(with: .move(edge: .leading)))

                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .transition(.opacity)
                            }
                        }
                        .padding(.horizontal, pillExpanded ? 12 : 6)
                        .frame(height: 32)
                        .background(
                            Capsule()
                                .fill(pillExpanded ? ElasticMotion.pillPurple : .clear)
                        )
                        .clipShape(Capsule())
                    }
                    .buttonStyle(SquishyPillButtonStyle())
                    .accessibilityIdentifier("reminder_pill_btn")

                    Spacer()

                    // Pattern 2: Send Button Color Transition + Launch Pop
                    Button {
                        guard hasText else { return }
                        withAnimation(ElasticMotion.squishRelease) {
                            sendFlying = true
                        }
                        let submitted = text
                        let hasReminder = pillExpanded
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(160))
                            onCommit(submitted, hasReminder)
                            isPresented = false
                        }
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .offset(y: sendFlying ? -18 : 0)
                            .opacity(sendFlying ? 0 : 1)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle()
                                    .fill(hasText ? ElasticMotion.sendEnabled : ElasticMotion.sendDisabled)
                            )
                            .animation(ElasticMotion.microFade, value: hasText)
                    }
                    .buttonStyle(SquishyPillButtonStyle(pressScaleX: 1.12, pressScaleY: 0.86))
                    .disabled(!hasText)
                    .accessibilityIdentifier("composer_send_btn")
                }
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(ElasticMotion.accentPurple)
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
        }
        .frame(height: 360)
        .overlay {
            DetectionFlightLayer(
                phase: detectionPhase,
                tokenRect: tokenRectInComposer,
                bellCenter: bellCenter,
                underlineTrimStart: underlineStart,
                underlineTrimEnd: underlineEnd,
                flightProgress: flightProgress
            )
        }
        .coordinateSpace(name: "composerSpace")
        .sensoryFeedback(.impact(flexibility: .soft), trigger: pillExpanded)
        .onChange(of: text) { _, newText in
            scheduleDetection(for: newText)
        }
        .onChange(of: localTokenRect) { _, rect in
            if !rect.isEmpty && detectionPhase == .idle && text.contains("16") {
                scheduleDetection(for: text)
            }
        }
    }

    private func scheduleDetection(for value: String) {
        detectionTask?.cancel()
        if !value.contains("16") && !value.contains("時") {
            withAnimation(ElasticMotion.liquidClose) {
                detectionPhase = .idle
                pillExpanded = false
                underlineStart = 0
                underlineEnd = 0
                flightProgress = 0
            }
            return
        }

        detectionTask = Task { @MainActor in
            // 判定デバウンス (~550ms)
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled, !tokenRectInComposer.isEmpty else { return }

            if reduceMotion {
                withAnimation(.easeOut(duration: 0.2)) {
                    detectionPhase = .pillActive
                    pillExpanded = true
                }
                return
            }

            // Phase 1: 左→右へ下線ドロー (230ms)
            underlineStart = 0
            underlineEnd = 0
            flightProgress = 0
            detectionPhase = .drawingUnderline
            withAnimation(.easeOut(duration: 0.23)) {
                underlineEnd = 1
            }
            try? await Task.sleep(for: .milliseconds(230))
            guard !Task.isCancelled else { return }

            // Phase 2: 右端の粒へ凝縮 (150ms + 33ms 溜め)
            detectionPhase = .condensingOrb
            withAnimation(.easeInOut(duration: 0.15)) {
                underlineStart = 1
            }
            try? await Task.sleep(for: .milliseconds(183))
            guard !Task.isCancelled else { return }

            // Phase 3: 放物線アーク飛翔 (267ms)
            detectionPhase = .flyingOrb
            withAnimation(.easeIn(duration: 0.27)) {
                flightProgress = 1
            }
            try? await Task.sleep(for: .milliseconds(270))
            guard !Task.isCancelled else { return }

            // Phase 4: ベル変態＆リマインダーピル展開
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled else { return }
            detectionPhase = .pillActive
            withAnimation(ElasticMotion.pillExpand) {
                pillExpanded = true
            }
        }
    }
}
