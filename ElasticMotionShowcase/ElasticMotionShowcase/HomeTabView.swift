import ElasticMotion
import SwiftUI

struct HomeTabView: View {
    @Binding var memos: [MemoItem]
    let themePreset: ShowcaseThemePreset
    let onShowToast: (String, String) -> Void

    @Environment(\.elasticMotionTheme) private var theme
    @State private var selectedCategoryIndex: Int = 0
    @State private var selectedFilter: MemoQuickFilter = .all
    @State private var selectedIntensity: MotionIntensity = .standard

    private var selectedCategory: MemoCategory {
        let categories = MemoCategory.allCases
        guard categories.indices.contains(selectedCategoryIndex) else {
            return .all
        }
        return categories[selectedCategoryIndex]
    }

    private var filteredMemos: [MemoItem] {
        memos.filter { memo in
            let matchesCategory = selectedCategory == .all || memo.category == selectedCategory
            let matchesFilter: Bool
            switch selectedFilter {
            case .all:
                matchesFilter = true
            case .pinned:
                matchesFilter = memo.isPinned
            case .reminders:
                matchesFilter = memo.reminderLabel != nil
            case .liked:
                matchesFilter = memo.isLiked
            }
            return matchesCategory && matchesFilter
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Motion Intensity")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("Intensity", selection: $selectedIntensity) {
                        ForEach(MotionIntensity.allCases, id: \.self) { level in
                            Text(level.displayName).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 240)
                }
                .padding(.horizontal, 16)

                ElasticSegmentedBar(
                    items: MemoCategory.segmentTitles,
                    selection: $selectedCategoryIndex
                )
                .padding(.horizontal, 16)

                filterChipStrip

                if filteredMemos.isEmpty {
                    emptyStateView
                } else {
                    LazyVStack(spacing: 14) {
                        ForEach(Array(filteredMemos.enumerated()), id: \.element.id) { index, memo in
                            memoCardRow(memo: memo, index: index)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 112)
        }
        .scrollIndicators(.hidden)
        .elasticIntensity(selectedIntensity)
    }

    private var filterChipStrip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(MemoQuickFilter.allCases) { filter in
                    let isSelected = selectedFilter == filter
                    Button {
                        withAnimation(ElasticMotion.animation(.elasticTab, intensity: selectedIntensity)) {
                            selectedFilter = filter
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: filter.symbolName)
                                .font(.caption.weight(.semibold))
                            Text(filter.rawValue)
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(isSelected ? theme.onAccent : theme.ink)
                        .background(
                            Capsule()
                                .fill(isSelected ? theme.accent : theme.softSurface)
                        )
                    }
                    .buttonStyle(.elasticPill)
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }

    private func memoCardRow(memo: MemoItem, index: Int) -> some View {
        ElasticRubberCard(appearIndex: index, useHighPriorityDrag: false) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 8) {
                    Text(memo.tag)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .foregroundStyle(theme.accent)
                        .background(
                            Capsule()
                                .fill(theme.accent.opacity(0.12))
                        )

                    if memo.isPinned {
                        Label("Pinned", systemImage: "pin.fill")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text(memo.updatedAtLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Text(memo.title)
                    .font(.headline)
                    .foregroundStyle(theme.ink)

                Text(memo.body)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)

                HStack(spacing: 10) {
                    if let reminder = memo.reminderLabel {
                        Label(reminder, systemImage: "bell.badge")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(theme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(theme.accent.opacity(0.10))
                            )
                    }

                    Spacer()

                    ElasticBurstToggle(
                        isOn: likeBinding(for: memo.id),
                        count: likeCountBinding(for: memo.id),
                        symbolName: "heart.fill",
                        activeColor: .pink,
                        accessibilityLabelText: "Like \(memo.title)"
                    )
                    .accessibilityIdentifier("card_like_\(index)")
                }
                .padding(.top, 2)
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
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("memo_card_\(index)")
    }

    private var emptyStateView: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text("No matching notes")
                .font(.headline)
            Text("Switch category or clear the active filter to view all workspace items.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 24)
    }

    private func likeBinding(for id: UUID) -> Binding<Bool> {
        Binding(
            get: {
                memos.first(where: { $0.id == id })?.isLiked ?? false
            },
            set: { newValue in
                guard let idx = memos.firstIndex(where: { $0.id == id }) else { return }
                let previous = memos[idx].isLiked
                guard previous != newValue else { return }
                memos[idx].isLiked = newValue
                if newValue {
                    onShowToast("Added to liked notes", "heart.fill")
                }
            }
        )
    }

    private func likeCountBinding(for id: UUID) -> Binding<Int> {
        Binding(
            get: {
                memos.first(where: { $0.id == id })?.likeCount ?? 0
            },
            set: { newValue in
                guard let idx = memos.firstIndex(where: { $0.id == id }) else { return }
                memos[idx].likeCount = max(0, newValue)
            }
        )
    }

    private var cardBackgroundColor: Color {
        themePreset == .pastel
            ? Color(red: 0.99, green: 0.98, blue: 1.0)
            : theme.opaqueSurface
    }
}
