import ElasticMotion
import SwiftUI

struct ElasticLabView: View {
    enum LiquidRenderMode: String, CaseIterable, Identifiable {
        case canvasMetaball = "Canvas Metaball"
        case nativeLiquidGlass = "Native Liquid Glass"

        var id: String { rawValue }
    }

    @Binding var themePreset: ShowcaseThemePreset
    let onShowToast: (String, String) -> Void

    @Environment(\.elasticMotionTheme) private var theme
    @State private var liquidMode: LiquidRenderMode = .canvasMetaball
    @State private var isLiquidExpanded: Bool = false

    @State private var isStarred: Bool = false
    @State private var starCount: Int = 24
    @State private var isHearted: Bool = true
    @State private var heartCount: Int = 42
    @State private var isBookmarked: Bool = false
    @State private var bookmarkCount: Int = 12

    @State private var springPreviewActive: Bool = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                themePresetSection
                liquidCancelSection
                burstToggleSection
                toastPillSection
                rubberCardSection
                pillButtonSection
                springPresetSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 112)
        }
        .scrollIndicators(.hidden)
    }

    private var themePresetSection: some View {
        labCard(
            title: "Theme System",
            subtitle: "Switch between native iOS System tokens and the Pastel showcase theme."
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
            title: "Pattern 4: Liquid Cancel Header",
            subtitle: "Expandable confirmation header supporting Canvas metaball and native Liquid Glass rendering."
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
            title: "Pattern 5: Elastic Burst Toggles",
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
            title: "Pattern 6: Elastic Toast Pill",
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
                    .background(
                        Capsule()
                            .fill(theme.accent)
                    )
            }
            .buttonStyle(.elasticPill)
            .accessibilityIdentifier("lab_toast_btn")
        }
    }

    private var rubberCardSection: some View {
        labCard(
            title: "Pattern 7: Elastic Rubber Card",
            subtitle: "Drag in any direction to inspect damped rubber-band resistance and snap-back physics."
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
                        Text("Drag horizontally or vertically and release to observe spring recovery.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.tertiarySystemGroupedBackground))
                )
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("lab_rubber_card")
        }
    }

    private var pillButtonSection: some View {
        labCard(
            title: "Pattern 8: Squish Pill Button Style",
            subtitle: "Compare default .elasticPill compression with a custom stretch-and-squish ratio."
        ) {
            HStack(spacing: 12) {
                Button("Default Pill") {
                    onShowToast("Default elasticPill pressed", "hand.tap")
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .foregroundStyle(theme.ink)
                .background(Capsule().fill(Color(.secondarySystemFill)))
                .buttonStyle(.elasticPill)

                Button("High Squish") {
                    onShowToast("Custom squish scale pressed", "sparkles")
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .foregroundStyle(theme.onAccent)
                .background(Capsule().fill(theme.accent))
                .buttonStyle(ElasticPillButtonStyle(pressScaleX: 1.08, pressScaleY: 0.88))
            }
        }
    }

    private var springPresetSection: some View {
        labCard(
            title: "Pattern 9: Spring Presets",
            subtitle: "Toggle to preview ElasticMotion.elasticArchOpen and ElasticMotion.pillExpand timing."
        ) {
            HStack {
                RoundedRectangle(cornerRadius: springPreviewActive ? 22 : 10, style: .continuous)
                    .fill(theme.accent.opacity(springPreviewActive ? 0.9 : 0.35))
                    .frame(width: springPreviewActive ? 140 : 64, height: 36)
                    .overlay {
                        Text(springPreviewActive ? "Expanded" : "Idle")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(springPreviewActive ? theme.onAccent : theme.ink)
                    }
                Spacer()
                Button(springPreviewActive ? "Reset" : "Animate") {
                    withAnimation(springPreviewActive ? ElasticMotion.squishRelease : ElasticMotion.pillExpand) {
                        springPreviewActive.toggle()
                    }
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(theme.accent)
                .background(Capsule().fill(theme.accent.opacity(0.12)))
                .buttonStyle(.elasticPill)
            }
        }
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
        themePreset == .pastel
            ? Color(red: 0.99, green: 0.98, blue: 1.0)
            : Color(.secondarySystemGroupedBackground)
    }
}
