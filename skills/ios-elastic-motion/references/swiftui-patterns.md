# SwiftUI Patterns & Integration Recipes

このドキュメントは `import ElasticMotion` による利用レシピ、カスタマイズ指針、および実ソースコードへの参照マップを提供する。
実装本体は [`Sources/ElasticMotion/`](../../../Sources/ElasticMotion/Tokens/ElasticMotion.swift) および [`Sources/ElasticMotionCore/`](../../../Sources/ElasticMotionCore/ElasticSpringSpec.swift) を唯一の正本（Single Source of Truth）とし、ここには実装の複製を置かない。

前提要件: iOS 17.0+ / Swift 6.0+ / 詳細な物理定数・アクセシビリティ規定は [`motion-spec.md`](./motion-spec.md) および [`SKILL.md`](../SKILL.md) を参照。

---

## 1. セットアップとテーマ適用

`Package.swift` にローカルまたはリモートパッケージとして `ElasticMotion` を追加し、ルート View でテーマを注入する（未指定時は `.system` が適用される）。

```swift
import SwiftUI
import ElasticMotion

@main
struct SampleApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .elasticMotionTheme(.system) // または .pastel / カスタム定義
        }
    }
}
```

---

## 2. 9 パターンの利用レシピ

### Pattern 1: Elastic Arch Sheet（アーチ変形オーバーレイシート）

```swift
struct SheetDemoView: View {
    @State private var isPresented = false

    var body: some View {
        Button("開く") { isPresented = true }
            .elasticArchSheet(isPresented: $isPresented) {
                VStack(spacing: 16) {
                    Text("クイック設定")
                    Button("閉じる") { isPresented = false }
                }
                .padding()
            }
    }
}
```

### Pattern 2: Token Tracking & Detection Flight（入力トークン検出＋ベジェフライト）

IME 変換ガード（`markedTextRange != nil`）、UTF-16/絵文字境界処理、座標サニタイズ、`targetPoint == .zero` 回避はパッケージ内部で自動適用される。

```swift
struct ReminderInputView: View {
    @State private var text = ""
    @State private var isComposing = false
    @State private var detectedToken: DetectedToken?
    @State private var tokenRect: CGRect = .zero
    @State private var targetPoint: CGPoint = .zero
    @State private var phase: DetectionPhase = .idle

    private let detector = TextTokenDetector()

    var body: some View {
        ZStack {
            TokenTrackingTextView(
                text: $text,
                isComposing: $isComposing,
                detector: detector,
                detectedToken: $detectedToken,
                localTokenRect: $tokenRect
            )
            DetectionFlightLayer(
                phase: phase,
                tokenRect: tokenRect,
                targetPoint: targetPoint,
                underlineTrimStart: 0,
                underlineTrimEnd: 1,
                flightProgress: 0.5
            )
        }
    }
}
```

### Pattern 3: Liquid Metaball Cancel Header（リキッドメタボールキャンセルヘッダー）

`Canvas` 内部に `bleed = 32pt` と `translateBy` が組み込まれているため、親 View 側で過剰な `.clipped()` を付けないこと。

```swift
LiquidCancelHeaderView(
    isExpanded: $isExpanded,
    useNativeLiquidGlass: true,
    labels: .japanese,
    onDiscard: { dismiss() },
    onSaveDraft: { saveDraft() }
)
```

### Pattern 4: Elastic Pill Button（弾性ピルボタン）

```swift
Button("保存する") { save() }
    .buttonStyle(.elasticPill)
```

### Pattern 5: Elastic Segmented Bar（弾性セグメントバー）

```swift
ElasticSegmentedBar(
    items: ["すべて", "進行中", "完了"],
    selection: $selectedIndex
)
```

### Pattern 6: Elastic Rubber Card（ラバーバンド追従カード）

```swift
ElasticRubberCard {
    VStack(alignment: .leading, spacing: 8) {
        Text("ドラッグで弾性追従").font(.headline)
        Text("指を離すとスプリングで原位置へ戻る").font(.subheadline)
    }
    .padding()
}
```

### Pattern 7: Elastic Burst Toggle（弾性バーストトグル）

```swift
ElasticBurstToggle(
    isOn: $isFavorite,
    count: $favoriteCount,
    symbolName: "heart.fill",
    accessibilityLabelText: "Favorite"
)
```

### Pattern 8: Elastic Toast Pill（弾性トーストピル）

```swift
ContentView()
    .elasticToast(message: toastMessage)
```

### Pattern 9: Core Math & Spring Spec（カスタム View での物理トークン再利用）

```swift
import ElasticMotion
import ElasticMotionCore

let dampedOffset = ElasticMath.rubberBand(dragY, limit: 120)
let arcPoint = ElasticMath.quadBezierPoint(t: progress, p0: start, control: control, p1: end)

withAnimation(ElasticMotion.elasticTab) {
    isExpanded.toggle()
}
```

---

## 3. カスタマイズ指針

- **テーマの差し替え**: 物理定数を複製せず `ElasticMotionTheme` を拡張して `.elasticMotionTheme(customTheme)` を注入する。ライト/ダークモードと Reduce Transparency 時のコントラスト比を必ず確認する。
- **文言のローカライズ**: `LiquidCancelLabels` などのラベル構造体へアプリ側のローカライズ文字列を渡す。
- **コアロジックの単体テスト**: UIKit/SwiftUI を起動せずに状態遷移・ラバーバンド計算・IME ガード付きトークン検出を検証する場合は、テストターゲットで `ElasticMotionCore` のみを `import` する。
- **非推奨エイリアスからの移行**: 既存コードで旧シンボル名を使用している場合は [`DeprecatedAliases.swift`](../../../Sources/ElasticMotion/Compatibility/DeprecatedAliases.swift) のマッピングに従い段階的に新名称へ置換する。

---

## 4. 実ソースパス参照表（Single Source of Truth）

| 区分 | 主な型・API | 正本ソースファイル |
| --- | --- | --- |
| Package | `ElasticMotion`, `ElasticMotionCore` | [`Package.swift`](../../../Package.swift) |
| Core / Physics | `ElasticSpringSpec`, `ElasticSpringPair` | [`ElasticSpringSpec.swift`](../../../Sources/ElasticMotionCore/ElasticSpringSpec.swift) |
| Core / Math | `ElasticMath.rubberBand`, `quadBezierPoint`, `sanitizedRect`, `sanitizedPoint` | [`ElasticMath.swift`](../../../Sources/ElasticMotionCore/ElasticMath.swift) |
| Core / State | `DetectionPhase`, `DetectionStateMachine` | [`DetectionPhase.swift`](../../../Sources/ElasticMotionCore/DetectionPhase.swift) |
| Core / Detector | `TextTokenDetector`, `DetectedToken`（IME `isComposing` ガード） | [`TextTokenDetector.swift`](../../../Sources/ElasticMotionCore/TextTokenDetector.swift) |
| Tokens | `ElasticMotion`（物理プリセットのみ） | [`ElasticMotion.swift`](../../../Sources/ElasticMotion/Tokens/ElasticMotion.swift) |
| Theme | `ElasticMotionTheme`（`.system` / `.pastel`）, `.elasticMotionTheme(_:)` | [`ElasticMotionTheme.swift`](../../../Sources/ElasticMotion/Theme/ElasticMotionTheme.swift) |
| Pattern 1 | `ElasticArchSheetShape`, `ElasticSheetOverlay`, `.elasticArchSheet` | [`ElasticArchSheet.swift`](../../../Sources/ElasticMotion/Sheets/ElasticArchSheet.swift) |
| Pattern 2 | `TokenTrackingTextView` | [`TokenTrackingTextView.swift`](../../../Sources/ElasticMotion/Detection/TokenTrackingTextView.swift) |
| Pattern 2 | `DetectionFlightLayer` | [`DetectionFlightLayer.swift`](../../../Sources/ElasticMotion/Detection/DetectionFlightLayer.swift) |
| Pattern 3 | `LiquidCancelHeaderView`, `LiquidCancelLabels`（`bleed = 32pt`） | [`LiquidCancelHeader.swift`](../../../Sources/ElasticMotion/Detection/LiquidCancelHeader.swift) |
| Pattern 4 | `ElasticPillButtonStyle` | [`ElasticPillButtonStyle.swift`](../../../Sources/ElasticMotion/Components/ElasticPillButtonStyle.swift) |
| Pattern 5 | `ElasticSegmentedBar` | [`ElasticSegmentedBar.swift`](../../../Sources/ElasticMotion/Components/ElasticSegmentedBar.swift) |
| Pattern 6 | `ElasticRubberCard` | [`ElasticRubberCard.swift`](../../../Sources/ElasticMotion/Components/ElasticRubberCard.swift) |
| Pattern 7 | `ElasticBurstToggle` | [`ElasticBurstToggle.swift`](../../../Sources/ElasticMotion/Components/ElasticBurstToggle.swift) |
| Pattern 8 | `ElasticToastPill` | [`ElasticToastPill.swift`](../../../Sources/ElasticMotion/Components/ElasticToastPill.swift) |
| Compatibility | 非推奨エイリアス群 | [`DeprecatedAliases.swift`](../../../Sources/ElasticMotion/Compatibility/DeprecatedAliases.swift) |
