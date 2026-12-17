import ElasticMotion
import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ElasticLabView: View {
    enum LiquidRenderMode: String, CaseIterable, Identifiable {
        case canvasMetaball = "Canvas Metaball"
        case nativeLiquidGlass = "Native Liquid Glass"

        var id: String { rawValue }
    }

    @Binding var themePreset: ShowcaseThemePreset
    let onShowToast: (String, String) -> Void

    @Environment(\.elasticMotionTheme) private var theme

    // Interactive Spring Curve Tuner state
    @State private var selectedIntensity: MotionIntensity = .standard
    @State private var tunerResponse: Double = 0.42
    @State private var tunerDamping: Double = 0.56
    @State private var tunerVelocity: Double = 4.0
    @State private var tunerExpanded: Bool = false
    @State private var isCleanRecordingMode: Bool = false

    // Before / After Comparison state
    @State private var compareActive: Bool = false
    @State private var isSlowMotion: Bool = false
    @State private var showGhostTrail: Bool = true

    // GPU Shader & New Practical Component state
    @State private var rippleOrigin: CGPoint = CGPoint(x: 120, y: 60)
    @State private var rippleDate: Date?
    @State private var meshDragOffset: CGSize = .zero
    @State private var detentValue: Double = 0.5
    @State private var errorShakeCount: Int = 0
    @State private var rollingAmount: Double = 12800
    @State private var asyncButtonState: ElasticAsyncState = .idle
    @State private var asyncDemoTask: Task<Void, Never>?
    @State private var badgeCount: Int = 3
    @State private var demoProgress: Double = 0.65
    @State private var demoEmail: String = ""
    @State private var demoEmailError: String?
    @State private var demoEmailErrorTrigger: Int = 0
    @State private var demoPasscode: String = ""

    // Existing Lab state
    @State private var liquidMode: LiquidRenderMode = .canvasMetaball
    @State private var isLiquidExpanded: Bool = false
    @State private var isStarred: Bool = false
    @State private var starCount: Int = 24
    @State private var isHearted: Bool = true
    @State private var heartCount: Int = 42
    @State private var isBookmarked: Bool = false
    @State private var bookmarkCount: Int = 12

    private var currentTunerSpec: ElasticSpringSpec {
        ElasticSpringSpec(response: tunerResponse, dampingFraction: tunerDamping)
    }

    private var generatedSwiftCode: String {
        let r = String(format: "%.2f", tunerResponse)
        let d = String(format: "%.2f", tunerDamping)
        let v = String(format: "%.1f", tunerVelocity)
        return """
        let spec = ElasticSpringSpec(response: \(r), dampingFraction: \(d))
        withAnimation(ElasticMotion.animation(spec, intensity: .\(selectedIntensity.rawValue), initialVelocity: \(v))) {
            isExpanded.toggle()
        }
        """
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                recordingToolbar
                springCurveTunerSection

                if !isCleanRecordingMode {
                    beforeAfterComparisonSection
                    gpuShaderPlaygroundSection
                    practicalComponentsSection
                    formAndIndicatorsSection
                    themePresetSection
                    liquidCancelSection
                    burstToggleSection
                    toastPillSection
                    rubberCardSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 112)
        }
        .scrollIndicators(.hidden)
        .elasticIntensity(selectedIntensity)
        .onDisappear {
            asyncDemoTask?.cancel()
        }
    }

    private var recordingToolbar: some View {
        HStack {
            Picker("Intensity", selection: $selectedIntensity) {
                ForEach(MotionIntensity.allCases, id: \.self) { level in
                    Text(level.displayName).tag(level)
                }
            }
            .pickerStyle(.segmented)

            Button {
                withAnimation(ElasticMotion.snappyElastic) {
                    isCleanRecordingMode.toggle()
                }
            } label: {
                Image(systemName: isCleanRecordingMode ? "video.fill" : "video")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isCleanRecordingMode ? theme.onAccent : theme.accent)
                    .frame(width: 36, height: 32)
                    .background(
                        Capsule()
                            .fill(isCleanRecordingMode ? theme.accent : theme.softSurface)
                    )
            }
            .buttonStyle(.elastic)
            .accessibilityLabel("Toggle Clean Recording Mode")
        }
    }

    private var springCurveTunerSection: some View {
        labCard(
            title: "Interactive Spring Curve Tuner",
            subtitle: "Adjust response, damping, and initial velocity to inspect live settling physics and copy Swift code."
        ) {
            VStack(alignment: .leading, spacing: 14) {
                SpringWaveformCanvas(
                    spec: currentTunerSpec.scaled(for: selectedIntensity),
                    initialVelocity: tunerVelocity,
                    accentColor: theme.accent
                )
                .frame(height: 110)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(theme.softSurface.opacity(0.45))
                )

                HStack {
                    RoundedRectangle(cornerRadius: tunerExpanded ? 24 : 12, style: .continuous)
                        .fill(theme.accent)
                        .frame(width: tunerExpanded ? 180 : 88, height: 42)
                        .overlay {
                            Text(tunerExpanded ? "Expanded" : "Tap / Drag")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(theme.onAccent)
                        }
                        .rubberDrag(limit: 42)
                        .onTapGesture {
                            withAnimation(
                                ElasticMotion.animation(
                                    currentTunerSpec,
                                    intensity: selectedIntensity,
                                    initialVelocity: tunerVelocity
                                )
                            ) {
                                tunerExpanded.toggle()
                            }
                        }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(String(format: "Settling: %.2fs", currentTunerSpec.scaled(for: selectedIntensity).estimatedSettlingDuration(initialVelocity: tunerVelocity)))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(String(format: "Bounce: %.2f", currentTunerSpec.bounce))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                if !isCleanRecordingMode {
                    VStack(spacing: 8) {
                        labeledSlider(title: "Response", value: $tunerResponse, range: 0.12...0.85, format: "%.2fs")
                        labeledSlider(title: "Damping", value: $tunerDamping, range: 0.25...1.05, format: "%.2f")
                        labeledSlider(title: "Velocity", value: $tunerVelocity, range: 0.0...16.0, format: "%.1f")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(generatedSwiftCode)
                            .font(.system(.caption2, design: .monospaced))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(theme.softSurface.opacity(0.6))
                            )

                        Button {
                            copyToClipboard(generatedSwiftCode)
                            onShowToast("Swift code copied", "doc.on.doc")
                        } label: {
                            Label("Copy Swift Code", systemImage: "doc.on.doc")
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .foregroundStyle(theme.onAccent)
                                .background(Capsule().fill(theme.accent))
                        }
                        .buttonStyle(.elastic)
                    }
                }
            }
        }
    }

    private var beforeAfterComparisonSection: some View {
        labCard(
            title: "Before / After: Standard SwiftUI vs ElasticMotion",
            subtitle: "Trigger both lanes simultaneously with optional 0.25x slow motion and ghost trails."
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Toggle("0.25x Slow", isOn: $isSlowMotion)
                        .font(.caption)
                    Toggle("Ghost Trail", isOn: $showGhostTrail)
                        .font(.caption)
                }

                comparisonLane(
                    label: "Standard SwiftUI (.spring)",
                    isElastic: false
                )
                comparisonLane(
                    label: "ElasticMotion (Asymmetric + Velocity)",
                    isElastic: true
                )

                Button {
                    let speedFactor = isSlowMotion ? 0.25 : 1.0
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.65).speed(speedFactor)) {
                        compareActive.toggle()
                    }
                } label: {
                    Label("Sync Trigger Both", systemImage: "play.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(theme.onAccent)
                        .background(Capsule().fill(theme.accent))
                }
                .buttonStyle(.elastic)
            }
        }
    }

    private func comparisonLane(label: String, isElastic: Bool) -> some View {
        let speedFactor = isSlowMotion ? 0.25 : 1.0
        let laneAnim: Animation = isElastic
            ? ElasticMotion.animation(currentTunerSpec, intensity: selectedIntensity, initialVelocity: 6.0).speed(speedFactor)
            : .spring(response: 0.42, dampingFraction: 0.65).speed(speedFactor)

        return VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            GeometryReader { proxy in
                let maxTravel = max(proxy.size.width - 44, 0)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(theme.softSurface.opacity(0.55))
                        .frame(height: 10)

                    if showGhostTrail {
                        ForEach([0.25, 0.5, 0.75], id: \.self) { ghost in
                            Circle()
                                .fill((isElastic ? theme.accent : Color.gray).opacity(0.18))
                                .frame(width: 24, height: 24)
                                .offset(x: compareActive ? maxTravel * ghost : maxTravel * (1.0 - ghost))
                                .animation(laneAnim.delay(0.03 * ghost), value: compareActive)
                        }
                    }

                    Circle()
                        .fill(isElastic ? theme.accent : Color.secondary)
                        .frame(width: 32, height: 32)
                        .scaleEffect(x: isElastic && compareActive ? 1.12 : 1.0, y: isElastic && compareActive ? 0.90 : 1.0)
                        .offset(x: compareActive ? maxTravel : 0)
                        .animation(laneAnim, value: compareActive)
                }
            }
            .frame(height: 36)
        }
    }

    private var gpuShaderPlaygroundSection: some View {
        labCard(
            title: "GPU Metal Ripple & MeshGradient",
            subtitle: "Tap to trigger a damped Metal jelly ripple or drag to warp the elastic mesh backdrop."
        ) {
            ZStack {
                ElasticMeshBackgroundView(dragOffset: meshDragOffset)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(spacing: 6) {
                    Text(ElasticShaders.isAvailable ? "Metal Shaders Active" : "Gradient Fallback Mode")
                        .font(.subheadline.weight(.semibold))
                    Text("Tap for Jelly Ripple / Drag to warp Mesh")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .frame(height: 130)
            .elasticJellyRipple(origin: rippleOrigin, triggerDate: rippleDate)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if value.translation == .zero {
                            rippleOrigin = value.location
                            rippleDate = Date()
                        }
                        meshDragOffset = value.translation
                    }
                    .onEnded { value in
                        if hypot(value.translation.width, value.translation.height) < 6 {
                            rippleOrigin = value.location
                            rippleDate = Date()
                        }
                        withAnimation(ElasticMotion.rubberSnap) {
                            meshDragOffset = .zero
                        }
                    }
            )
        }
    }

    private var practicalComponentsSection: some View {
        labCard(
            title: "Commercial UI Components",
            subtitle: "Detent slider, error shake, rolling number, morphing async button, and viscous swipe row."
        ) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("ElasticDetentSlider")
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Text("\(Int(detentValue * 100))%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    ElasticDetentSlider(value: $detentValue)
                }

                HStack {
                    ElasticRollingNumber(
                        value: rollingAmount,
                        format: .number.precision(.fractionLength(0))
                    )
                    Spacer()
                    Button("+1,250") {
                        rollingAmount += 1250
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(theme.softSurface))
                    .buttonStyle(.elastic)

                    Button("Error Shake") {
                        errorShakeCount += 1
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .foregroundStyle(theme.destructive)
                    .background(Capsule().fill(theme.destructive.opacity(0.12)))
                    .buttonStyle(.elastic)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(theme.softSurface.opacity(0.35))
                )
                .elasticErrorShake(trigger: errorShakeCount)

                ElasticAsyncButton(
                    title: "Submit Payment",
                    state: asyncButtonState
                ) {
                    runAsyncButtonDemo()
                }

                ElasticSwipeActionRow(
                    actionTitle: "Archive",
                    systemImage: "archivebox.fill",
                    tint: theme.accent
                ) {
                    onShowToast("Row archived via viscous swipe", "archivebox.fill")
                } content: {
                    HStack {
                        Label("Swipe left to archive this item", systemImage: "arrow.left")
                            .font(.subheadline)
                        Spacer()
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(theme.softSurface.opacity(0.5))
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var formAndIndicatorsSection: some View {
        labCard(
            title: "Badges, Progress & Elastic Forms",
            subtitle: "Spring-driven badges, completion-detent progress indicators, and shake-validated text fields."
        ) {
            VStack(alignment: .leading, spacing: 16) {
                // ElasticBadge showcase
                HStack(spacing: 8) {
                    ElasticBadge(count: badgeCount)
                    ElasticBadge("Live", systemImage: "bolt.fill", variant: .tinted)
                    ElasticBadge("Swift 6", variant: .outlined)
                    ElasticBadge(variant: .dot, tint: .green, accessibilityLabel: "Online")
                    Spacer()
                    Button("+1") {
                        badgeCount += 1
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(theme.softSurface))
                    .buttonStyle(.elastic)

                    Button("Reset") {
                        badgeCount = 0
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(theme.softSurface))
                    .buttonStyle(.elastic)
                }

                // ElasticProgressRing & ElasticProgressBar showcase
                HStack(spacing: 16) {
                    ElasticProgressRing(progress: demoProgress, size: 60, label: "Sync Progress")
                    VStack(alignment: .leading, spacing: 8) {
                        ElasticProgressBar(progress: demoProgress, label: "Sync Progress")
                        HStack(spacing: 8) {
                            Button("+25%") {
                                demoProgress = min(1.0, demoProgress + 0.25)
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(theme.softSurface))
                            .buttonStyle(.elastic)

                            Button("Complete") {
                                demoProgress = 1.0
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .foregroundStyle(theme.onAccent)
                            .background(Capsule().fill(theme.accent))
                            .buttonStyle(.elastic)

                            Button("0%") {
                                demoProgress = 0.0
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(theme.softSurface))
                            .buttonStyle(.elastic)
                        }
                    }
                }

                // ElasticTextField showcase
                VStack(alignment: .leading, spacing: 10) {
                    ElasticTextField(
                        "Email",
                        text: $demoEmail,
                        prompt: "name@example.com",
                        systemImage: "envelope",
                        errorMessage: demoEmailError,
                        errorTrigger: demoEmailErrorTrigger,
                        onSubmit: validateDemoEmail
                    )

                    ElasticTextField(
                        "Passcode",
                        text: $demoPasscode,
                        prompt: "Enter passcode",
                        systemImage: "lock",
                        isSecure: true
                    )

                    Button {
                        validateDemoEmail()
                    } label: {
                        Label("Validate Email Field", systemImage: "checkmark.shield")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .foregroundStyle(theme.onAccent)
                            .background(Capsule().fill(theme.accent))
                    }
                    .buttonStyle(.elastic)
                }
            }
        }
    }

    private func validateDemoEmail() {
        let trimmed = demoEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.contains("@") && trimmed.contains(".") {
            demoEmailError = nil
            onShowToast("Email validated", "checkmark.circle.fill")
        } else {
            demoEmailError = "Enter a valid email address."
            demoEmailErrorTrigger += 1
        }
    }

    private var themePresetSection: some View {
        labCard(
            title: "Theme System",
            subtitle: "Switch between native System tokens and the Pastel showcase theme."
        ) {
            VStack(alignment: .leading, spacing: 10) {
                Picker("Theme Preset", selection: $themePreset) {
                    ForEach(ShowcaseThemePreset.allCases) { preset in
                        Text(preset.rawValue).tag(preset)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lab_theme_picker")

                Text(themePreset.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var liquidCancelSection: some View {
        labCard(
            title: "Liquid Cancel Header",
            subtitle: "Tap to expand or drag to tear the metaball bridge across 3 viscous phases."
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Liquid Render Mode", selection: $liquidMode) {
                    ForEach(LiquidRenderMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("liquid_mode_picker")

                LiquidCancelHeaderView(
                    isExpanded: $isLiquidExpanded,
                    useNativeLiquidGlass: liquidMode == .nativeLiquidGlass,
                    labels: .default,
                    onDiscard: {
                        withAnimation(ElasticMotion.liquidClose) {
                            isLiquidExpanded = false
                        }
                        onShowToast("Draft discarded", "trash")
                    },
                    onSaveDraft: {
                        withAnimation(ElasticMotion.liquidClose) {
                            isLiquidExpanded = false
                        }
                        onShowToast("Saved to drafts", "tray.and.arrow.down")
                    }
                )
            }
        }
    }

    private var burstToggleSection: some View {
        labCard(
            title: "Elastic Burst Toggles",
            subtitle: "Spring-driven micro-interactions with radial burst particles and dynamic counters."
        ) {
            HStack(spacing: 12) {
                ElasticBurstToggle(
                    isOn: $isStarred,
                    count: $starCount,
                    symbolName: "star.fill",
                    activeColor: .orange,
                    accessibilityLabelText: "Toggle star"
                )
                .accessibilityIdentifier("lab_star_toggle")

                ElasticBurstToggle(
                    isOn: $isHearted,
                    count: $heartCount,
                    symbolName: "heart.fill",
                    activeColor: .pink,
                    accessibilityLabelText: "Toggle heart"
                )
                .accessibilityIdentifier("lab_heart_toggle")

                ElasticBurstToggle(
                    isOn: $isBookmarked,
                    count: $bookmarkCount,
                    symbolName: "bookmark.fill",
                    activeColor: .indigo,
                    accessibilityLabelText: "Toggle bookmark"
                )
                .accessibilityIdentifier("lab_bookmark_toggle")

                Spacer()
            }
        }
    }

    private var toastPillSection: some View {
        labCard(
            title: "Elastic Toast Pill",
            subtitle: "Non-blocking floating feedback capsule with jellyPop entry and microFade dismissal."
        ) {
            Button {
                onShowToast("Motion parameters synchronized", "checkmark.circle.fill")
            } label: {
                Label("Trigger Toast Notification", systemImage: "bell.badge")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundStyle(theme.onAccent)
                    .background(Capsule().fill(theme.accent))
            }
            .buttonStyle(.elasticPill)
            .accessibilityIdentifier("lab_toast_btn")
        }
    }

    private var rubberCardSection: some View {
        labCard(
            title: "Elastic Rubber Card",
            subtitle: "Drag in any direction to feel synchronized CoreHaptics tension and squash-and-stretch."
        ) {
            ElasticRubberCard(appearIndex: 0, useHighPriorityDrag: true) {
                HStack(spacing: 12) {
                    Image(systemName: "hand.draw")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(theme.accent)
                        .frame(width: 40, height: 40)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(theme.accent.opacity(0.12))
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Interactive Rubber Surface")
                            .font(.subheadline.weight(.semibold))
                        Text("Drag horizontally or vertically and release to observe velocity handoff.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(theme.softSurface.opacity(0.45))
                )
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("lab_rubber_card")
        }
    }

    private func labeledSlider(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        format: String
    ) -> some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.caption)
                .frame(width: 64, alignment: .leading)
            Slider(value: value, in: range)
            Text(String(format: format, value.wrappedValue))
                .font(.caption.monospacedDigit())
                .frame(width: 44, alignment: .trailing)
        }
    }

    private func runAsyncButtonDemo() {
        asyncDemoTask?.cancel()
        asyncButtonState = .loading
        asyncDemoTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            guard !Task.isCancelled else { return }
            asyncButtonState = .success
            try? await Task.sleep(for: .milliseconds(1200))
            guard !Task.isCancelled else { return }
            asyncButtonState = .idle
        }
    }

    private func copyToClipboard(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }

    private func labCard<Content: View>(
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(cardBackgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(theme.ink.opacity(0.06), lineWidth: 1)
        )
    }

    private var cardBackgroundColor: Color {
        if themePreset == .pastel {
            return Color(red: 0.99, green: 0.98, blue: 1.0)
        }
        return theme.opaqueSurface
    }
}

private struct SpringWaveformCanvas: View {
    let spec: ElasticSpringSpec
    let initialVelocity: Double
    let accentColor: Color

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }

            let spring = Spring(duration: spec.duration, bounce: spec.bounce)
            let totalTime = max(spec.estimatedSettlingDuration(initialVelocity: initialVelocity), 0.6)
            let baselineY = size.height * 0.78
            let targetY = size.height * 0.30
            let amplitude = baselineY - targetY

            // Target line
            var targetLine = Path()
            targetLine.move(to: CGPoint(x: 8, y: targetY))
            targetLine.addLine(to: CGPoint(x: size.width - 8, y: targetY))
            context.stroke(
                targetLine,
                with: .color(accentColor.opacity(0.25)),
                style: StrokeStyle(lineWidth: 1, dash: [4, 4])
            )

            // Damped curve
            var curve = Path()
            let samples = 120
            for index in 0...samples {
                let progress = Double(index) / Double(samples)
                let t = progress * totalTime
                let value = spring.value(target: 1.0, initialVelocity: initialVelocity, time: t)
                let x = 8 + CGFloat(progress) * (size.width - 16)
                let y = baselineY - CGFloat(value) * amplitude
                let point = CGPoint(x: x, y: min(max(y, 6), size.height - 6))
                if index == 0 {
                    curve.move(to: point)
                } else {
                    curve.addLine(to: point)
                }
            }

            context.stroke(
                curve,
                with: .color(accentColor),
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
            )
        }
        .accessibilityHidden(true)
    }
}
