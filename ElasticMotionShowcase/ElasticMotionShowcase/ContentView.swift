import SwiftUI

struct MemoItem: Identifiable {
    let id = UUID()
    let category: String
    let timeAgo: String
    let title: String
    let subtitle: String
    let accent: Color
    var liked: Bool = false
    var likes: Int = 12
    var hasReminder: Bool = false
}

struct ContentView: View {
    @State private var dockTab: Int = 0 // 0 = Home, 1 = Elastic Lab
    @State private var selectedSegment: Int = 0
    @State private var showComposer = false
    @State private var useNativeLiquidGlass = true
    @State private var labCancelExpanded = false
    @State private var labSegment: Int = 0
    @State private var toastMessage: String?
    @State private var toastTask: Task<Void, Never>?

    @State private var starOn = true
    @State private var starCount = 24
    @State private var heartOn = false
    @State private var heartCount = 8
    @State private var bookmarkOn = true
    @State private var bookmarkCount = 5

    @State private var memos: [MemoItem] = [
        MemoItem(
            category: "音楽",
            timeAgo: "3日前",
            title: "スーサイドラブ 歌詞",
            subtitle: "YouTube チャンネル「山田yum」による楽曲「スーサイドラブ」...",
            accent: ElasticMotion.pillPurple,
            liked: true,
            likes: 18
        ),
        MemoItem(
            category: "テック",
            timeAgo: "先週",
            title: "iOS UI モーション研究メモ",
            subtitle: "非対称スプリングとメタボール分離の心地よい減衰比を記録。",
            accent: Color(red: 0.88, green: 0.28, blue: 0.45),
            liked: false,
            likes: 9
        ),
        MemoItem(
            category: "アイデア",
            timeAgo: "2週間前",
            title: "ぷよっと弾むマイクロインタラクション",
            subtitle: "押下時に体積を保って横へ潰れ、離すと軽やかに反発する手触り。",
            accent: Color(red: 0.25, green: 0.56, blue: 0.85),
            liked: true,
            likes: 31
        )
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [ElasticMotion.homeBgTop, ElasticMotion.homeBgBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topAppBar
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                if dockTab == 0 {
                    homeContent
                } else {
                    elasticLabContent
                }
            }

            // Left-edge floating tag that retreats upward when sheet rises (retreats smoothly when sheet rises)
            if dockTab == 0 {
                HStack {
                    leftEdgeFloatingTag
                        .offset(y: showComposer ? -135 : 0)
                        .animation(ElasticMotion.elasticArchOpen, value: showComposer)
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            // Bottom Floating Glass Dock
            VStack {
                Spacer()
                bottomDock
                    .padding(.bottom, 12)
            }
            .opacity(showComposer ? 0 : 1)
            .animation(ElasticMotion.microFade, value: showComposer)

            // Pattern 9: Floating Jelly Toast Pill
            VStack {
                JellyToastPill(message: toastMessage)
                    .padding(.top, 56)
                Spacer()
            }
            .allowsHitTesting(false)

            // Pattern 1 + 2 + 3 + 4: Elastic Arch Sheet with Composer
            ElasticSheetOverlay(isPresented: $showComposer) {
                MemoComposerContent(
                    isPresented: $showComposer,
                    useNativeLiquidGlass: useNativeLiquidGlass,
                    onCommit: { text, hasReminder in
                        withAnimation(ElasticMotion.jellyPop) {
                            memos.insert(
                                MemoItem(
                                    category: hasReminder ? "リマインダー" : "メモ",
                                    timeAgo: "たった今",
                                    title: text,
                                    subtitle: hasReminder ? "明日 16:00 に通知を設定しました" : "新規追加されたメモ",
                                    accent: ElasticMotion.pillPurple,
                                    liked: false,
                                    likes: 1,
                                    hasReminder: hasReminder
                                ),
                                at: 0
                            )
                        }
                        showToast("メモを追加しました")
                    },
                    onSaveDraft: { _ in
                        showToast("下書きに保存しました")
                    }
                )
            }
        }
    }

    // MARK: - Top Bar

    private var topAppBar: some View {
        HStack {
            Button {
                showToast("メニュー")
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ElasticMotion.sendEnabled)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.85), in: Circle())
                    .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
            }
            .buttonStyle(SquishyPillButtonStyle())

            Spacer()

            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [ElasticMotion.sendEnabled, ElasticMotion.pillPurple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                )
                .shadow(color: ElasticMotion.pillPurple.opacity(0.25), radius: 8, y: 3)

            Spacer()

            Button {
                withAnimation(ElasticMotion.jellyPop) {
                    memos.reverse()
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ElasticMotion.sendEnabled)
                    .frame(width: 40, height: 40)
                    .background(.white.opacity(0.85), in: Circle())
                    .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
            }
            .buttonStyle(SquishyPillButtonStyle())
        }
    }

    // MARK: - Home Content

    private var homeContent: some View {
        ScrollView {
            VStack(spacing: 14) {
                ElasticSegmentedBar(
                    items: ["すべて", "メモ", "リンク", "メディア"],
                    selection: $selectedSegment
                )
                .padding(.horizontal, 16)
                .padding(.top, 10)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip("サイト", icon: nil, active: false)
                        filterChip("カテゴリ", icon: nil, active: false)
                        filterChip("YouTube", icon: "play.rectangle.fill", active: true)
                        filterChip("Instagram", icon: "camera.circle.fill", active: false)
                    }
                    .padding(.horizontal, 16)
                }

                VStack(spacing: 14) {
                    ForEach(Array(memos.enumerated()), id: \.element.id) { index, memo in
                        JellyRubberCard(appearIndex: index) {
                            memoCardView(memo: memo, index: index)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 100)
            }
        }
    }

    private func filterChip(_ title: String, icon: String?, active: Bool) -> some View {
        Button {
            showToast("\(title) で絞り込み")
        } label: {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(active ? Color.red : ElasticMotion.accentPurple)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(active ? ElasticMotion.accentPurple : Color.primary.opacity(0.75))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(active ? ElasticMotion.softLavender : .white.opacity(0.78))
            )
        }
        .buttonStyle(SquishyPillButtonStyle())
    }

    private func memoCardView(memo: MemoItem, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(memo.accent)
                        .frame(width: 8, height: 8)
                    Text(memo.category)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(memo.accent)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(memo.accent.opacity(0.12), in: Capsule())

                if memo.hasReminder {
                    Label("明日 16:00", systemImage: "bell.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(ElasticMotion.pillPurple, in: Capsule())
                }

                Spacer()

                Text(memo.timeAgo)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(memo.title)
                .font(.headline)
                .foregroundStyle(ElasticMotion.sendEnabled)

            Text(memo.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            HStack {
                Spacer()
                SparklePopToggle(
                    isOn: $memos[index].liked,
                    count: $memos[index].likes,
                    symbolName: "heart.fill",
                    activeColor: ElasticMotion.pillPurple
                )
                .accessibilityIdentifier("card_like_\(index)")
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.white.opacity(0.88))
                .shadow(color: ElasticMotion.accentPurple.opacity(0.08), radius: 12, y: 5)
        )
        .accessibilityIdentifier("memo_card_\(index)")
    }

    private var leftEdgeFloatingTag: some View {
        VStack(spacing: 6) {
            Image(systemName: "globe")
                .font(.system(size: 10, weight: .semibold))
            Text("youtube.com")
                .font(.system(size: 10, weight: .semibold))
                .fixedSize()
                .rotationEffect(.degrees(90))
                .frame(width: 14, height: 68)
            Text("71")
                .font(.system(size: 10, weight: .bold).monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(ElasticMotion.sendEnabled)
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: .black.opacity(0.07), radius: 6, y: 2)
        .padding(.leading, 2)
    }

    // MARK: - Elastic Lab (Patterns 4-9 Showcase)

    private var elasticLabContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pattern 4: リキッドキャンセル比較")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(ElasticMotion.sendEnabled)

                    Picker("Style", selection: $useNativeLiquidGlass) {
                        Text("iOS 26 Glass").tag(true)
                        Text("Canvas Metaball").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("liquid_mode_picker")

                    LiquidCancelHeaderView(
                        isExpanded: $labCancelExpanded,
                        useNativeLiquidGlass: useNativeLiquidGlass,
                        title: "プレビュー中",
                        onDiscard: {
                            labCancelExpanded = false
                            showToast("破棄を選択しました")
                        },
                        onSaveDraft: {
                            labCancelExpanded = false
                            showToast("下書きに保存しました")
                        }
                    )
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(ElasticMotion.sheetTop)
                    )
                }
                .padding(16)
                .background(.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Pattern 6: ゼリー・セグメントピル")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(ElasticMotion.sendEnabled)
                    ElasticSegmentedBar(
                        items: ["ふつう", "ぷにぷに", "きらきら"],
                        selection: $labSegment
                    )
                }
                .padding(16)
                .background(.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Pattern 5 & 8 & 9: 押し込み・スパークル・トースト")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(ElasticMotion.sendEnabled)

                    HStack(spacing: 10) {
                        SparklePopToggle(isOn: $starOn, count: $starCount, symbolName: "star.fill", activeColor: ElasticMotion.pillPurple)
                            .accessibilityIdentifier("lab_star_toggle")
                        SparklePopToggle(isOn: $heartOn, count: $heartCount, symbolName: "heart.fill", activeColor: Color(red: 0.89, green: 0.25, blue: 0.45))
                            .accessibilityIdentifier("lab_heart_toggle")
                        SparklePopToggle(isOn: $bookmarkOn, count: $bookmarkCount, symbolName: "bookmark.fill", activeColor: Color(red: 0.22, green: 0.52, blue: 0.86))
                            .accessibilityIdentifier("lab_bookmark_toggle")
                    }

                    HStack(spacing: 12) {
                        Button {
                            showToast("むにゅっと保存しました ✨")
                        } label: {
                            Label("トースト発動", systemImage: "sparkles")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 11)
                                .background(ElasticMotion.pillPurple, in: Capsule())
                        }
                        .buttonStyle(SquishyPillButtonStyle())
                        .accessibilityIdentifier("lab_toast_btn")

                        Button {
                            showComposer = true
                        } label: {
                            Label("弾性シート起動", systemImage: "arrow.up.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(ElasticMotion.sendEnabled)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 11)
                                .background(ElasticMotion.softLavender, in: Capsule())
                        }
                        .buttonStyle(SquishyPillButtonStyle())
                    }
                }
                .padding(16)
                .background(.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                JellyRubberCard(appearIndex: 1, useHighPriorityDrag: true) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Pattern 7: ラバーバンド・ドラッグカード")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(ElasticMotion.sendEnabled)
                        Text("上下左右に引っ張るとゴムのように伸び、指を離すと減衰スプリングでぷるんと戻ります。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(LinearGradient(colors: [.white, ElasticMotion.softLavender.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .shadow(color: ElasticMotion.pillPurple.opacity(0.10), radius: 10, y: 4)
                    )
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("lab_rubber_card")
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 100)
        }
    }

    // MARK: - Bottom Floating Dock

    private var bottomDock: some View {
        HStack(spacing: 14) {
            dockIcon("house.fill", active: dockTab == 0, id: "dock_home") {
                withAnimation(ElasticMotion.elasticTab) { dockTab = 0 }
            }
            dockIcon("magnifyingglass", active: false, id: "dock_search") {
                showToast("検索準備中")
            }

            // Center + Button (opens Elastic Arch Sheet)
            Button {
                showComposer = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(ElasticMotion.sendEnabled)
                    .frame(width: 52, height: 44)
                    .background(ElasticMotion.softLavender, in: Capsule())
            }
            .buttonStyle(SquishyPillButtonStyle(pressScaleX: 1.12, pressScaleY: 0.84))
            .accessibilityIdentifier("dock_add_btn")

            dockIcon("sparkles", active: dockTab == 1, id: "dock_lab") {
                withAnimation(ElasticMotion.elasticTab) { dockTab = 1 }
            }
            dockIcon("gearshape.fill", active: false, id: "dock_settings") {
                useNativeLiquidGlass.toggle()
                showToast(useNativeLiquidGlass ? "iOS 26 Glass モード" : "Canvas メタボールモード")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(.white.opacity(0.75), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.10), radius: 16, y: 6)
    }

    private func dockIcon(_ systemName: String, active: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(active ? ElasticMotion.pillPurple : ElasticMotion.sendEnabled.opacity(0.70))
                .frame(width: 38, height: 38)
        }
        .buttonStyle(SquishyPillButtonStyle())
        .accessibilityIdentifier(id)
    }

    private func showToast(_ text: String) {
        toastTask?.cancel()
        toastMessage = text
        toastTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1600))
            guard !Task.isCancelled else { return }
            toastMessage = nil
        }
    }
}
