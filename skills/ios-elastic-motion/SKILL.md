---
name: ios-elastic-motion
description: SwiftPM パッケージ ElasticMotion / ElasticMotionCore（iOS 17.0+, Swift 6.0+）を用いた、触覚的な弾性スプリング・ラバーバンド・リキッドメタボール・トークン検出フライト演出の設計および SwiftUI 実装ガイド。物理トークンとカラーテーマの分離、IME・座標安全ガード、Canvas ブリードパディング、アクセシビリティ対応を一貫して適用する際に使用する。
---

# iOS Tactile Elastic & Liquid Motion

弾性スプリング、ラバーバンド減衰、リキッドメタボール結合、テキスト入力連動のトークンフライトを備えた、汎用的な iOS タクタイルモーション設計・実装スキル。
デフォルトのシステム適応テーマ（`ElasticMotionTheme.system`）により業務・ユーティリティ系を含む幅広いアプリに馴染む一方、`.pastel` などのテーマ差し替えでポップ・プレイフルな表現にも対応できる。

## Single Source of Truth

実装の唯一の正本はリポジトリ直下の SwiftPM パッケージとする。ドキュメント側へ実装本体を複製せず、常に実コードおよび機械可読カタログを参照すること。

- パッケージ定義: [`Package.swift`](../../Package.swift)（ターゲット: `ElasticMotionCore` / `ElasticMotion`、iOS 17.0+ / macOS 14.0+、Swift 6.0+）
- AI 向け構造化 API カタログ: [`manifest.json`](./manifest.json)
- AI 向けルート索引・開発規約: [`llms.txt`](../../llms.txt) / [`AGENTS.md`](../../AGENTS.md)
- 物理仕様・トークン表: [`references/motion-spec.md`](./references/motion-spec.md)
- 利用レシピ・ソース参照表: [`references/swiftui-patterns.md`](./references/swiftui-patterns.md)

## 実装ワークフロー

### Step 1: 導入方式の判断（SwiftPM 導入 vs 既存アプリへのネイティブ統合）

1. **SwiftPM パッケージ導入（推奨デフォルト）**
   - 対象アプリが iOS 17.0+ / Swift 6.0+ に対応しており、パッケージ依存を追加できる場合は [`Package.swift`](../../Package.swift) から `ElasticMotion`（UI + コア）をリンクし、`import ElasticMotion` で利用する。
   - 物理計算・状態機械・トークン検出のみを単体テストや非 UI レイヤーで使う場合は、UIKit/SwiftUI 非依存の `ElasticMotionCore` のみをリンクする。
2. **既存アプリへのネイティブ統合（フォールバック）**
   - 依存追加が制限された環境や、既存デザインシステムへ一部アルゴリズムだけを組み込む場合は、[`references/swiftui-patterns.md`](./references/swiftui-patterns.md) のソース参照表から該当ファイルのみを確認し、以下のガードレールを満たした状態で統合する。
   - 旧シンボル名からの移行期は [`DeprecatedAliases.swift`](../../Sources/ElasticUI/Compatibility/DeprecatedAliases.swift) を確認し、新規実装では非推奨エイリアスを使用しない。

### Step 2: 物理トークンとテーマの選定

- 物理挙動は [`ElasticMotion.swift`](../../Sources/ElasticMotionFoundation/Tokens/ElasticMotion.swift) と [`ElasticSpringSpec.swift`](../../Sources/ElasticMotionCore/ElasticSpringSpec.swift) のプリセットから選ぶ。
- 配色・サーフェス・ボーダー・影は [`ElasticMotionTheme.swift`](../../Sources/ElasticUI/Theme/ElasticMotionTheme.swift) で管理し、ルートまたは機能スコープに `.elasticMotionTheme(_:)` を適用する。
  - 標準アプリ・OS 準拠 UI: `.system`（デフォルト）
  - 柔らかなリファレンス配色: `.pastel`
  - ブランド固有 UI: `ElasticMotionTheme` をカスタム生成して注入

### Step 3: コンポーネントおよびパターンの組み立て

- 9 つの標準パターン（Arch Sheet / Token Flight / Liquid Cancel Header / Pill Button / Segmented Bar / Rubber Card / Burst Toggle / Toast Pill / Core Math & Detection）は [`references/swiftui-patterns.md`](./references/swiftui-patterns.md) のレシピに従って組み合わせる。
- コンポーネント内の文言（キャンセル操作など）はハードコードせず、[`LiquidCancelHeader.swift`](../../Sources/ElasticTextFlow/Views/LiquidCancelHeader.swift) の `LiquidCancelLabels` 経由でローカライズ文字列を注入する。

### Step 4: ガードレール検証

実装完了前に、以下の必須ガードレール 4 項目をすべて満たしているか確認する。

## 必須ガードレール

### 1. 物理定数（`ElasticMotion`）と色テーマ（`ElasticMotionTheme`）の厳格な分離

- [`ElasticMotion.swift`](../../Sources/ElasticMotionFoundation/Tokens/ElasticMotion.swift) にはスプリング・タイミングなどの物理定数のみを定義し、色・グラデーション・シャドウ値を混在させない。
- コンポーネントは `@Environment(\.elasticMotionTheme)` からセマンティックトークンを取得する。特定テーマ（特に `.pastel`）のカラーリテラルを View 実装へ直接書かない。

### 2. IME 変換ガード・UTF-16/絵文字安全境界・座標サニタイズ

- テキスト入力連動のトークン検出（[`TextTokenDetector.swift`](../../Sources/ElasticTextFlow/Core/TextTokenDetector.swift) / [`TokenTrackingTextView.swift`](../../Sources/ElasticTextFlow/Views/TokenTrackingTextView.swift)）では、IME 変換中（`markedTextRange != nil` / `isComposing == true`）の間は確定検出・フライト発火を必ず抑止する。
- `UITextView` の UTF-16 ベース範囲と Swift `String.Index` の変換では、サロゲートペアや絵文字（拡張書記素クラスタ）の境界を分断しない安全な範囲変換を行う。
- フライト演出（[`DetectionFlightLayer.swift`](../../Sources/ElasticTextFlow/Views/DetectionFlightLayer.swift)）の始点・終点座標は [`ElasticMath.swift`](../../Sources/ElasticMotionCore/ElasticMath.swift) の `sanitizedRect` / `sanitizedPoint` を必ず通し、`CGRect.null`・無限大・`NaN` を排除する。さらに終点アンカー未計測状態（`targetPoint == .zero`）ではアニメーションを起動せず安全にスキップする。

### 3. `LiquidMetaballCancelHeader` の Canvas ブリードパディングによるクリップ防止

- [`LiquidCancelHeader.swift`](../../Sources/ElasticTextFlow/Views/LiquidCancelHeader.swift) のメタボール描画では、スプリングのオーバーシュートおよびガウスぼかし・アルファ閾値フィルタが `Canvas` 境界で切断されないよう、`bleed = 32pt` の余白を確保し、描画コンテキストに `translateBy(x: bleed, y: bleed)` を適用する。
- レイアウト外寸を崩さないよう `.padding(-bleed)` で視覚余白のみを外側へ逃がし、`clipped()` を安易に親へ付与してオーバーシュートを切らない。

### 4. `accessibilityReduceMotion` と `accessibilityReduceTransparency` の全 9 パターン統一対応

- 全 9 パターンで `@Environment(\.accessibilityReduceMotion)` と `@Environment(\.accessibilityReduceTransparency)` を読み取り、例外なくフォールバックを提供する。
  - **Reduce Motion 有効時**: オーバーシュートを伴うバウンス・フライト軌道・パーティクルバーストを停止し、短時間のクロスフェードまたは非オーバーシュート遷移へ切り替える。
  - **Reduce Transparency 有効時**: 半透明マテリアル・ぼかし依存のメタボール透過合成を不透明な高コントラスト面と明瞭な境界線へ切り替える。
- パターン別の具体的なフォールバック規定は [`references/motion-spec.md`](./references/motion-spec.md) を参照する。

## レビューチェックリスト

- [ ] `ElasticMotion` に色定義が混入しておらず、`.system` デフォルトでライト/ダーク両対応できているか
- [ ] 日本語 IME 変換中（`markedTextRange != nil`）および絵文字を含むテキストで誤検出・クラッシュが起きないか
- [ ] `sanitizedRect` / `sanitizedPoint` と `targetPoint == .zero` ガードがフライト発火前に通っているか
- [ ] `LiquidCancelHeader` の `Canvas` に `bleed = 32pt` + `translateBy` が維持され、オーバーシュートがクリップされないか
- [ ] 全 9 パターンで Reduce Motion / Reduce Transparency 有効時の挙動が仕様どおりにフォールバックするか
