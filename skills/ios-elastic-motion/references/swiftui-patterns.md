# iOS / SwiftUI Reference Implementation Patterns (All 9 Patterns)

> **Note**: 以下は [motion-spec.md](./motion-spec.md) の実測・拡張仕様をiOSアプリで再現するための **SwiftUIリファレンス設計パターン**（Swift 5 / Swift 6 × iOS 17 / iOS 26 型チェック＆シミュレータ視覚検証済み）です。

---

## 0. Centralized Motion & Color Tokens (`ElasticMotion`)

```swift
import SwiftUI

enum ElasticMotion {
    // Video-Derived Asymmetric Springs
    static let elasticArchOpen = Animation.spring(response: 0.45, dampingFraction: 0.52)
    static let liquidOpen = Animation.spring(response: 0.45, dampingFraction: 0.50)
    static let liquidClose = Animation.spring(response: 0.30, dampingFraction: 0.92)
    static let iconSpin = Animation.spring(response: 0.28, dampingFraction: 0.72)
    static let pillExpand = Animation.spring(response: 0.42, dampingFraction: 0.68)

    // Cute Elastic Extension Springs
    static let squishPress = Animation.spring(response: 0.22, dampingFraction: 0.78)
    static let squishRelease = Animation.spring(response: 0.36, dampingFraction: 0.45)
    static let elasticTab = Animation.spring(response: 0.40, dampingFraction: 0.62)
    static let jellyPop = Animation.spring(response: 0.46, dampingFraction: 0.52)
    static let rubberSnap = Animation.spring(response: 0.44, dampingFraction: 0.48)
    static let sparkleBurst = Animation.spring(response: 0.48, dampingFraction: 0.55)
    static let toastOpen = Animation.spring(response: 0.42, dampingFraction: 0.52)
    static let toastClose = Animation.spring(response: 0.28, dampingFraction: 0.92)
    static let microFade = Animation.easeOut(duration: 0.16)

    // Palette
    static let sheetTop = Color(red: 0.988, green: 0.914, blue: 0.965)        // #FCE9F6
    static let sheetBottom = Color(red: 0.996, green: 0.953, blue: 0.984)     // #FEF3FB
    static let homeBgTop = Color(red: 0.965, green: 0.925, blue: 0.976)       // #F6ECF9
    static let homeBgBottom = Color(red: 0.992, green: 0.965, blue: 0.988)    // #FDF6FC
    static let accentPurple = Color(red: 0.392, green: 0.275, blue: 0.580)    // #644694
    static let pillPurple = Color(red: 0.404, green: 0.298, blue: 0.690)      // #674CB0
    static let softLavender = Color(red: 0.898, green: 0.863, blue: 0.961)    // #E5DCF5
    static let glassFill = Color(red: 0.957, green: 0.957, blue: 0.965)       // #F4F4F6
    static let destructiveRed = Color(red: 0.627, green: 0.047, blue: 0.102)  // #A00C1A
    static let sendEnabled = Color(red: 0.098, green: 0.090, blue: 0.161)     // #191729
    static let sendDisabled = Color(red: 0.643, green: 0.627, blue: 0.671)    // #A4A0AB
}
```

---

## 1. Pattern 1: 弾性アーチ変形シート (`ElasticArchSheetShape`)

背面スクロールビューの縮尺を変えず（`1.0x`）、半透明スクリムと `bowOffset` 変形シートを重ねる。

```swift
import SwiftUI

struct ElasticArchSheetShape: Shape {
    var cornerRadius: CGFloat = 28
    /// 正: 上へ凸アーチ、負: 下へ凹サグ、0: 水平
    var bowOffset: CGFloat

    var animatableData: CGFloat {
        get { bowOffset }
        set { bowOffset = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let r = min(cornerRadius, rect.width / 2)

        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + r, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        // 2次ベジェ中央の変位は controlY の 1/2 のため bowOffset * 2
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - r, y: rect.minY),
            control: CGPoint(x: rect.midX, y: rect.minY - bowOffset * 2)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + r),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct ElasticSheetOverlay<Content: View>: View {
    @Binding var isPresented: Bool
    @ViewBuilder var content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bowOffset: CGFloat = 0
    @State private var sheetVisible = false
    @State private var archTask: Task<Void, Never>?

    var body: some View {
        ZStack(alignment: .bottom) {
            if sheetVisible {
                Color.black.opacity(0.20)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .onTapGesture { isPresented = false }

                VStack(spacing: 0) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.32))
                        .frame(width: 36, height: 4)
                        .padding(.top, 9)
                        .offset(y: -bowOffset * 0.65)
                    content()
                }
                .frame(maxWidth: .infinity)
                .background(
                    ElasticArchSheetShape(bowOffset: bowOffset)
                        .fill(
                            LinearGradient(
                                colors: [ElasticMotion.sheetTop, ElasticMotion.sheetBottom],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .shadow(color: .black.opacity(0.10), radius: 18, y: -4)
                        .ignoresSafeArea(edges: .bottom)
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onChange(of: isPresented) { _, show in
            archTask?.cancel()
            if show {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : ElasticMotion.elasticArchOpen) {
                    sheetVisible = true
                    bowOffset = reduceMotion ? 0 : 40
                }
                guard !reduceMotion else { return }
                archTask = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(90))
                    guard !Task.isCancelled else { return }
                    withAnimation(ElasticMotion.elasticArchOpen) { bowOffset = 0 }
                }
            } else {
                withAnimation(ElasticMotion.liquidClose) {
                    bowOffset = 0
                    sheetVisible = false
                }
            }
        }
    }
}
```

---

## 2. Pattern 2 & 3: リアルタイムテキスト判定 → 放物線オーブ飛翔 → ピル展開

> **最重要ルール**: `DetectionFlightLayer` は `Path` を内包するため、親コンテナの兄弟（`ZStack`）ではなく **固定高または安定高のコンポーザー `VStack` の `.overlay { ... }` に配置する** こと（`ZStack` 兄弟だと飛翔中だけシートが全高へ膨張する）。

```swift
import SwiftUI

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
                // 文字へ被らない低めホップ制御点 (-7pt)
                let control = CGPoint(x: p0.x + (bellCenter.x - p0.x) * 0.35, y: p0.y - 7)
                let pos = phase == .condensingOrb ? p0 : quadBezierPoint(t: flightProgress, p0: p0, control: control, p1: bellCenter)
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
```

### UIKit `UITextView` からトークン座標を取る方法
`UITextView`（`UIViewRepresentable`）で `NSDataDetector` 等の `NSRange` から `UITextRange` を作り、`textView.firstRect(for: range)` を取得する。コンポーザー側は `textViewFrame = proxy.frame(in: .named("composerSpace"))` に加算するだけで完全一致する。

---

## 3. Pattern 4: リキッドキャンセルUI（iOS 26+ Native & iOS 17+ Canvas Fallback）

### 3A. iOS 26+ ネイティブ (`GlassEffectContainer`)
> **アクセシビリティ注意**: `.buttonStyle(.plain)` と `.accessibilityElement(children: .contain)` を併用しないと、展開時に先頭 `[×]` ボタンのヒット／VoiceOver領域がコンテナ全体へ膨張する。

```swift
import SwiftUI

@available(iOS 26.0, *)
struct LiquidGlassCancelHeader: View {
    @Binding var isExpanded: Bool
    var title: String = "メモを追加"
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
                    .buttonStyle(.plain)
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
```

### 3B. iOS 17–25 互換 (`Canvas` メタボール合成 + 重なり防止時間差ラベル)
```swift
import SwiftUI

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
                    withAnimation(.easeIn(duration: 0.08)) { showLabel2 = false }
                    withAnimation(ElasticMotion.liquidClose) {
                        iconRotation = .zero
                        p2 = 0
                    }
                    try? await Task.sleep(for: .milliseconds(55))
                    guard !Task.isCancelled, !isExpanded else { return }
                    withAnimation(.easeIn(duration: 0.09)) { showLabel1 = false }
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
```

---

## 4. Pattern 5–9: Cute Elastic Extension Components

```swift
import SwiftUI

// Pattern 5: Squishy Volume-Preserving Button Style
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

// Pattern 6: Elastic Jelly Segmented Pill Bar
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
                    Button { select(idx) } label: {
                        Text(title)
                            .font(.subheadline.weight(selection == idx ? .semibold : .medium))
                            .foregroundStyle(selection == idx ? ElasticMotion.sendEnabled : Color.primary.opacity(0.55))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(SquishyPillButtonStyle(pressScaleX: 1.05, pressScaleY: 0.92))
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

        let fast = Animation.spring(response: 0.28, dampingFraction: 0.56)
        let slow = Animation.spring(response: 0.44, dampingFraction: 0.64)
        withAnimation(movingRight ? slow : fast) { pillMinX = target.minX }
        withAnimation(movingRight ? fast : slow) {
            pillMaxX = target.maxX
            pillHeight = target.height
        }
    }
}

// Pattern 7: Jelly Entrance + Rubber-Band Pull Card
struct JellyRubberCard<Content: View>: View {
    var appearIndex: Int = 0
    var useHighPriorityDrag: Bool = false
    @ViewBuilder var content: () -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var dragOffset: CGSize = .zero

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
                withAnimation(ElasticMotion.rubberSnap) { dragOffset = .zero }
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
            .rotationEffect(.degrees(Double(dragOffset.width) * 0.03))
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

// Pattern 8: Sparkle Pop Toggle & Rolling Counter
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
        Button { toggle() } label: {
            HStack(spacing: 6) {
                ZStack {
                    ForEach(0..<6, id: \.self) { idx in
                        let angle = Double(idx) * (Double.pi * 2 / 6) - Double.pi / 6
                        let radius = 18 * burstProgress
                        Circle()
                            .fill(idx.isMultiple(of: 2) ? activeColor : Color.pink.opacity(0.85))
                            .frame(width: 5 * (1 - burstProgress * 0.65), height: 5 * (1 - burstProgress * 0.65))
                            .offset(x: cos(angle) * radius, y: sin(angle) * radius)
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
            .background(Capsule().fill(isOn ? activeColor.opacity(0.14) : Color.white.opacity(0.85)))
            .overlay(Capsule().strokeBorder(isOn ? activeColor.opacity(0.28) : Color.black.opacity(0.06), lineWidth: 1))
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
                withAnimation(ElasticMotion.squishRelease) { iconScale = 1.0 }
                withAnimation(.easeOut(duration: 0.22)) { burstOpacity = 0 }
            }
        } else {
            withAnimation(ElasticMotion.liquidClose) {
                iconScale = 1.0
                burstOpacity = 0
            }
        }
    }
}

// Pattern 9: Floating Jelly Toast Pill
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
```
