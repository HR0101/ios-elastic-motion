---
name: ios-elastic-motion
description: >-
  Applies an elastic and liquid iOS UI motion grammar—asymmetric elastic springs,
  elastic-arch modal sheets, causal text-detection particle-to-pill morphing,
  cascading Liquid Glass / metaball cancel pills, and cute elastic micro-interactions
  (squishy press, jelly segmented pills, rubber-band cards, sparkle toggles, jelly toasts)—
  specifically for iOS app repositories (SwiftUI, UIKit, Xcode projects). Use when building,
  refactoring, or polishing iOS screens with tactile Liquid Glass morphing (リキッドキャンセルUI),
  real-time NLP/text detection feedback (リアルタイムテキスト判定), elastic/jelly
  sheets (弾性シート), or cute bouncy micro-interactions (ぷにぷに・弾力アニメーション).
---

# iOS Elastic & Liquid UI Motion Grammar

iOSアプリ開発リポジトリ（Xcode / SwiftUI / UIKit）向けに、実測モバイルUIモーション解析と同系統の可愛い弾力インタラクション（全9パターン）を設計・実装するためのスキルです。すべてのパターンは iOS Simulator 上での視覚確認および Swift 5 / Swift 6 型チェック済みです。

* 実測タイムライン・pt換算・拡張弾力プリセット・カラー仕様: [references/motion-spec.md](./references/motion-spec.md)
* 型チェック済み SwiftUI 全9パターン実装レシピ（iOS 26+ Liquid Glass & iOS 17+ Canvas Fallback / UIKit TextKit 連携）: [references/swiftui-patterns.md](./references/swiftui-patterns.md)

---

## Core iOS Motion Principles

1. **非対称ダンピング（Bouncy Open / Snappy Close）**
   * **開く・生成する動き**には低減衰スプリング（`dampingFraction ~0.48–0.55` / `response ~0.36–0.46`）を使い、オーバーシュートによる生命感と可愛さを与える。
   * **閉じる・格納する動き**には高減衰スプリング（`dampingFraction ~0.88–0.95` / `response ~0.28–0.32`）を使い、揺れ戻しを排して素早く次の操作へ戻す。
2. **体積保存と先端先行（Squash, Stretch & Edge Lag）**
   * ボタンを押したら面積（体積）を保つよう横へ少し伸ばし縦を潰す（`1.07x, 0.90y`）。セグメント移動では進行方向の端を速く、逆端を遅いスプリングで追従させてゼリーのような伸縮を作る。
3. **因果関係の視覚接続（Causal Data Flow）**
   * 認識結果や通知をいきなり出さず、「文字の下線 → 右端オーブ凝縮 → 低めホップ放物線飛翔 → アイコン変態 → ピル展開」や「点からカプセルへ横展開」など、視線の根拠を1本の軌道で繋ぐ。
4. **リキッド連鎖分離とタイトル時間差復帰（Liquid Cascade & Stagger）**
   * `[×]` ボタンからの展開は2段階のくびれ分離で順次展開し、中央タイトルは衝突を避けるため「先に退避・格納完了後に時間差復帰」させる。
5. **静かな背景と一転集中（Quiet Backing）**
   * モーダル起動時も背面一覧ビューの縮尺は `1.0x` のまま維持し、約 `20%` の半透明スクリムのみで奥行きを作る。

---

## Quick Reference (全9パターン: Video 実測 1–4 ＋ Cute Elastic 拡張 5–9)

`886px` 動画幅を標準iPhone幅 `393pt` に正規化した目安（`1px ≈ 0.444pt`）：

| パターン | トリガー | 主な時間 / スプリング目安 | 主な挙動・目安値 |
| :--- | :--- | :--- | :--- |
| **1. 弾性アーチシート** | Dock中央タップ等 | `elasticArchOpen` (`0.45 / 0.52`) | 背面 `1.0x`＋`~20%` 減光。上端が凸アーチ（`~40–62pt`）→ 凹サグ（`~-9pt`）へ減衰振動 |
| **2. 送信ボタン活性＆発射** | 1文字目入力 / 送信 | `160ms` / `squishRelease` | `#A4A0AB` → `#191729` カラー補間。送信時は `↑` が上方向へポップ消滅 |
| **3. テキスト判定→ピル** | 入力停止後 `~550ms` | 一連 `~1.22s` (`pillExpand`) | 下線 → 粒(`~8.5pt→4.5pt`)が低めホップ（`~7pt`上制御点）後にベル着弾 → 紫ピル展開 |
| **4. リキッドキャンセル** | `[×]` タップ | 開 `liquidOpen` / 閉 `liquidClose` | `×` が90°回転(`+`通過) → 1段目 → 2段目が連鎖分離。閉はオーバーシュート無し |
| **5. スクイッシュ押し込み** | 押下中 (`isPressed`) | 押 `0.22 / 0.78` → 離 `0.36 / 0.45` | `scaleEffect(x: 1.07, y: 0.90)` で横へむにゅっと潰れ、離すとぷるんと跳ねる |
| **6. ゼリー・セグメント** | タブ選択切替 | 先行端 `0.28 / 0.56`・追従端 `0.44 / 0.64` | 両端に異なるスプリングを与え、移動中だけ白カプセルが横に引き伸びて着地する |
| **7. ラバーバンドカード** | 一覧出現 / ドラッグ | `jellyPop` / `rubberSnap` (`0.44 / 0.48`) | 出現時は時差 `55ms` で縦長→着地。ドラッグ時は漸近関数で抵抗伸び＋微回転し反発復帰 |
| **8. スパークル・トグル** | お気に入り押下 | `sparkleBurst` (`0.48 / 0.55`) | 縮み→膨張しつつ6粒のパステル円が放射状に弾け、`.numericText` で数字がロール更新 |
| **9. 浮遊ゼリー・トースト** | 保存・完了通知 | 開 `toastOpen` / 閉 `toastClose` | アイコン円からぷるんと横展開し、消去時はオーバーシュート無し（`0.92`）で収束 |

---

## Workflow in an iOS App Repository

### Step 1: リポジトリ環境のスキャン
実装前に必ず対象iOSプロジェクトの構成を確認する：
1. `*.xcodeproj/project.pbxproj` / `Package.swift` から **Minimum Deployment Target**（`iOS 17.0` vs `iOS 26.0`）を確認する。
2. UI技術スタックを特定する（Pure SwiftUI / UIKit ハイブリッド `UITextView` / `UIHostingController`）。
3. 既存のデザインシステム（カラー、スプリング定数、Hapticsヘルパー）を確認し、統一感を保つ。

### Step 2: ターゲットOSに応じた実装方式の選択
* **Pattern 4（リキッドキャンセルUI）の分岐**:
  * **iOS 26+（`@available(iOS 26.0, *)`）**: `GlassEffectContainer(spacing:)` + `.glassEffect(.regular.interactive(), in:)` + `.glassEffectID(_:in:)`。
  * **iOS 17–25 互換（または粘性・くびれ幅固定）**: `Canvas`（`.alphaThreshold` + `.blur`）を `AnimatablePair` で駆動するメタボール実装。
* **Pattern 3（文字認識→飛翔）の座標取得**:
  * `UITextView`（`UIViewRepresentable`）で `firstRect(for:)` を取得し、`NamedCoordinateSpace` 経由でオーバーレイへ渡す。

### Step 3: iOS 実装上の重要ガードレール（実機・Simulator 検証済み）
1. **オーバーレイ粒子によるレイアウト膨張防止**:
   `DetectionFlightLayer` 等の `Path` 描画ビューは **`ZStack` の兄弟に置かず `.overlay { ... }` に配置する**（`Path` がシートの高さを画面全高へ押し広げるバグを防ぐ）。
2. **`GlassEffectContainer` 内のアクセシビリティ・ヒット領域分離**:
   iOS 26+ の `GlassEffectContainer` 内で最初のボタンがコンテナ全体幅を吸い込まないよう、各ボタンに `.buttonStyle(.plain)` と明示的 `.frame(...)`、さらに内側の `HStack` に **`.accessibilityElement(children: .contain)`** を必ず付与する。
3. **Canvas メタボールの時間差テキスト分離とカプセルクリップ**:
   `LiquidMetaballCancelHeader` では第1ラベル（`showLabel1`）と第2ラベル（`showLabel2`）の表示フラグを分離し、`p2` が第1ピルから十分離れたタイミングで第2ラベルを出す。展開カプセル（リマインダーピル・トースト等）には **`.clipShape(Capsule())`** を付け、展開途中のテキストはみ出しを防ぐ。
4. **`ElasticSegmentedBar` の視認性とアニメーション保護**:
   白背景カード上でもアクティブピルが埋もれないよう、トラックには淡いティント（`softLavender.opacity(0.55)` 等）を使う。また `onGeometryChange` は初期確定またはサイズ大幅変化時のみ発火させ、`select()` の非対称スプリングを同期代入で上書きしない。
5. **割り込み安全・Reduce Motion・Dynamic Type・Haptics**:
   遅延連鎖は `DispatchQueue` ではなくキャンセル可能な Swift Concurrency `Task` で管理し、`accessibilityReduceMotion` 時はオーバーシュート・飛翔粒子を抑える。`.sensoryFeedback(.impact(flexibility: .soft), ...)` / `.selection` で触覚を添える。

### Step 4: iOS ビルド・シミュレータ視覚検証
変更後はコンパイルだけでなく実画面の挙動を確認する：
1. `xcodebuild`（または `swiftc -typecheck -swift-version 6`）でビルド・型チェックを通す。
2. 可能であれば `xcrun simctl io <UDID> recordVideo` と UI テストを組み合わせ、アニメーション中の **オーバーシュート頂点・文字重なり・レイアウト飛び・タップ領域** を目視確認する。
