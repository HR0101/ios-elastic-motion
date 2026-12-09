import ElasticMotion
import SwiftUI

struct ContentView: View {
    @State private var selectedTab: ShowcaseTab = .home
    @State private var themePreset: ShowcaseThemePreset = .system
    @State private var memos: [MemoItem] = MemoItem.samples
    @State private var isComposerPresented: Bool = false
    @State private var toastMessage: String?
    @State private var toastIcon: String = "checkmark.circle.fill"
    @State private var toastTask: Task<Void, Never>?

    var body: some View {
        ZStack(alignment: .bottom) {
            backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                Group {
                    switch selectedTab {
                    case .home:
                        HomeTabView(
                            memos: $memos,
                            themePreset: themePreset,
                            onShowToast: showToast
                        )
                    case .lab:
                        ElasticLabView(
                            themePreset: $themePreset,
                            onShowToast: showToast
                        )
                    case .settings:
                        settingsView
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            floatingDock
                .padding(.bottom, 16)
        }
        .elasticToast(message: toastMessage, icon: toastIcon)
        .elasticArchSheet(isPresented: $isComposerPresented) {
            MemoComposerView(
                isPresented: $isComposerPresented,
                onCommit: { newMemo in
                    withAnimation(ElasticMotion.jellyPop) {
                        memos.insert(newMemo, at: 0)
                    }
                    showToast("Note published", "paperplane.fill")
                },
                onSaveDraft: { draftText in
                    if !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        showToast("Saved to drafts", "tray.and.arrow.down")
                    }
                },
                onShowToast: showToast
            )
        }
        .elasticMotionTheme(themePreset.elasticTheme)
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(selectedTab.title)
                    .font(.title2.bold())
                Text("ElasticMotion Showcase")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(themePreset.rawValue)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(themePreset.elasticTheme.softSurface))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var floatingDock: some View {
        HStack(spacing: 12) {
            dockButton(tab: .home, icon: "house.fill", label: "Home", id: "dock_home")
            dockButton(tab: .lab, icon: "waveform.path.ecg", label: "Lab", id: "dock_lab")

            Button {
                isComposerPresented = true
            } label: {
                Image(systemName: "plus")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(themePreset.elasticTheme.onAccent)
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(themePreset.elasticTheme.accent)
                    )
            }
            .buttonStyle(.elasticPill)
            .accessibilityLabel("Create memo")
            .accessibilityIdentifier("dock_add_btn")

            dockButton(tab: .settings, icon: "slider.horizontal.3", label: "Settings", id: "dock_settings")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .strokeBorder(themePreset.elasticTheme.ink.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func dockButton(tab: ShowcaseTab, icon: String, label: String, id: String) -> some View {
        let isSelected = selectedTab == tab
        return Button {
            withAnimation(ElasticMotion.elasticTab) {
                selectedTab = tab
            }
        } label: {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(isSelected ? themePreset.elasticTheme.accent : .secondary)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.elasticPill)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    private var settingsView: some View {
        Form {
            Section("Appearance") {
                Picker("Theme Preset", selection: $themePreset) {
                    ForEach(ShowcaseThemePreset.allCases) { preset in
                        Text(preset.rawValue).tag(preset)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("About") {
                LabeledContent("Package", value: "ElasticMotion")
                LabeledContent("Minimum OS", value: "iOS 17.0")
                LabeledContent("Swift", value: "6.0")
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var backgroundGradient: some View {
        let theme = themePreset.elasticTheme
        return LinearGradient(
            colors: [theme.homeBackgroundTop, theme.homeBackgroundBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private func showToast(_ message: String, _ icon: String) {
        toastTask?.cancel()
        toastIcon = icon
        toastMessage = message

        toastTask = Task {
            try? await Task.sleep(for: .seconds(2.0))
            guard !Task.isCancelled else { return }
            toastMessage = nil
        }
    }
}
