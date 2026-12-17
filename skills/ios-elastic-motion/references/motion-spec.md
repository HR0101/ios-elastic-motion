# Motion Specification & Token Architecture

このドキュメントは `ElasticMotion` / `ElasticMotionCore` の物理トークン設計、ジオメトリ・状態機械仕様、テーマ分離構造、およびアクセシビリティフォールバック規定を定義する。
数値リテラルの最終的な正本は [`ElasticMotion.swift`](../../../Sources/ElasticMotionFoundation/Tokens/ElasticMotion.swift) および [`ElasticSpringSpec.swift`](../../../Sources/ElasticMotionCore/ElasticSpringSpec.swift) とし、変更時はコードと本仕様を同時に更新する。

関連ドキュメント: [`SKILL.md`](../SKILL.md) / [`swiftui-patterns.md`](./swiftui-patterns.md)

---

## 1. アーキテクチャ原則：物理とテーマの分離

- **物理レイヤー（`ElasticMotionCore` + `Tokens/ElasticMotion.swift`）**:
  - `ElasticSpringSpec`（`response`, `dampingFraction`）と、出現/退場や押下/解放を対で管理する `ElasticSpringPair` のみを持つ。
  - カラー・マテリアル・シャドウへの依存を一切持たない。
- **テーマレイヤー（`Theme/ElasticMotionTheme.swift`）**:
  - すべての視覚トークン（アクセント、サーフェス、ボーダー、キャンセル/警告色、シャドウ、マテリアル強度）を `ElasticMotionTheme` に集約し、Environment 経由（`.elasticMotionTheme(_:)`）で伝播する。

### 組み込みテーマ比較

| テーマプリセット | 用途 | 配色方針 | Reduce Transparency 時の振る舞い |
| --- | --- | --- | --- |
| `ElasticMotionTheme.system`（デフォルト） | 標準 iOS アプリ、業務・ユーティリティ UI | システムセマンティックカラーに準拠し、ライト/ダーク/ハイコントラストへ自動追従 | 半透明マテリアルを不透明サーフェス＋1pt セパレータ境界へ切替 |
| `ElasticMotionTheme.pastel`（リファレンス配色） | 柔らかなトーン・ライフスタイル・プレイフル UI | パステル基調のリファレンス配色セットを明示指定（オプトイン） | パステル透過レイヤーを不透明サーフェス＋高コントラスト縁取りへ切替 |

---

## 2. スプリング・物理トークン表

正本: [`ElasticSpringSpec.swift`](../../../Sources/ElasticMotionCore/ElasticSpringSpec.swift) / [`ElasticMotion.swift`](../../../Sources/ElasticMotionFoundation/Tokens/ElasticMotion.swift)

| トークン名 | `response` | `dampingFraction` | 主な適用先 |
| --- | --- | --- | --- |
| `elasticArchOpen` | 0.45 | 0.52 | `ElasticSheetOverlay` 出現とアーチ曲率復元 |
| `liquidOpen` | 0.45 | 0.50 | `LiquidCancelHeaderView` 展開 |
| `liquidClose` | 0.30 | 0.92 | `LiquidCancelHeaderView`・シート収納 |
| `iconSpin` | 0.28 | 0.72 | クローズアイコン回転 |
| `pillExpand` | 0.42 | 0.68 | 検出ピル展開・フライト |
| `squishPress` | 0.22 | 0.78 | `ElasticPillButtonStyle` 押下時圧縮 |
| `squishRelease` | 0.36 | 0.45 | `ElasticPillButtonStyle` 解放時反発 |
| `elasticTab` | 0.40 | 0.62 | 一般タブ・フィルタ切替 |
| `elasticTabFast` | 0.28 | 0.56 | `ElasticSegmentedBar` 先行エッジ |
| `elasticTabSlow` | 0.44 | 0.64 | `ElasticSegmentedBar` 追従エッジ |
| `jellyPop` | 0.46 | 0.52 | カード出現・トグル強調 |
| `rubberSnap` | 0.44 | 0.48 | `ElasticRubberCard` ドラッグ解放 |
| `sparkleBurst` | 0.48 | 0.55 | `ElasticBurstToggle` 放射パーティクル |
| `toastOpen` | 0.42 | 0.52 | `ElasticToastPill` 出現 |
| `toastClose` | 0.28 | 0.92 | `ElasticToastPill` 退場 |

---

## 3. ジオメトリ・数値計算・安全ガード仕様

正本: [`ElasticMath.swift`](../../../Sources/ElasticMotionCore/ElasticMath.swift) / [`LiquidCancelHeader.swift`](../../../Sources/ElasticTextFlow/Views/LiquidCancelHeader.swift)

| 項目 | 定義・制約 | 目的 |
| --- | --- | --- |
| ラバーバンド減衰 (`ElasticMath.rubberBand`) | 変位 `value` と上限 `limit` に対し漸近的に抵抗を増加させ、`(-limit, limit)` に収める | 過大なドラッグでも画面外逸脱を防ぎ、自然な弾性抵抗を与える |
| フライト軌道 (`ElasticMath.quadBezierPoint`) | `p0`・`control`・`p1` を進捗 `t in [0, 1]` で補間し、非有限値をガード | トークン検出位置からターゲットへの有機的な弧を描く |
| 座標サニタイズ (`sanitizedRect` / `sanitizedPoint`) | `CGRect.null`、`isInfinite`、`isNaN` を検出し `nil` を返す | `UITextView` レイアウト未確定フレームでの描画崩れ・CoreAnimation 例外を防止 |
| アンカー未計測ガード | `targetPoint == .zero` の間は `DetectionFlightLayer` の描画をスキップ | 初回レイアウト前の原点 `(0, 0)` 向け誤フライトを防止 |
| Canvas ブリードパディング | `bleed = 32pt` を `Canvas` 領域へ加算し `context.translateBy(x: bleed, y: bleed)` で描画 | `LiquidMetaballCancelHeader` のメタボールぼかし・スプリングオーバーシュートの境界クリップを防止 |

---

## 4. トークン検出と状態機械仕様

正本: [`DetectionPhase.swift`](../../../Sources/ElasticTextFlow/Core/DetectionPhase.swift) / [`TextTokenDetector.swift`](../../../Sources/ElasticTextFlow/Core/TextTokenDetector.swift) / [`TokenTrackingTextView.swift`](../../../Sources/ElasticTextFlow/Views/TokenTrackingTextView.swift)

1. **状態遷移（`DetectionPhase` / `DetectionStateMachine`）**
   - `idle` -> `drawingUnderline` -> `condensingOrb` -> `flyingOrb` -> `pillActive` の順に決定論的遷移を行い、`reset()` で任意フェーズから安全に `.idle` へ復帰する。
2. **IME 変換ガード（`isComposing`）**
   - `UITextView.markedTextRange != nil` の間は `isComposing = true` として `TextTokenDetector` の確定発火をブロックする。変換確定後にのみトークン範囲を評価する。
3. **UTF-16 / 絵文字安全境界**
   - `NSRange`（UTF-16 コード単位）と Swift `String` の相互変換は必ず有効な文字境界へ整合し、サロゲートペアや結合絵文字・NFD濁点分離による範囲外クラッシュを防ぐ。

---

## 5. 全 9 パターン アクセシビリティ対応マトリクス

全コンポーネントは `@Environment(\.accessibilityReduceMotion)` および `@Environment(\.accessibilityReduceTransparency)` を必須で参照する。

| # | パターン / コンポーネント | Reduce Motion 有効時 | Reduce Transparency 有効時 |
| --- | --- | --- | --- |
| 1 | `ElasticArchSheetShape` / `ElasticSheetOverlay` | アーチ曲率変形（`bowOffset`）を `0` に固定し、クロスフェードで開閉 | シート面を不透明 `theme.opaqueSurface`＋明確な境界線へ切替 |
| 2 | `TokenTrackingTextView` + `DetectionFlightLayer` | 下線描画・粒子フライトをスキップし、`pillActive` へ即時遷移 | テーマに応じた高コントラスト表示を維持 |
| 3 | `LiquidCancelHeaderView` | アイコン回転・メタボール伸縮を抑止し、即時/フェード表示へ切替 | `.glassEffect` / メタボールぼかしを無効化し、不透明サーフェス＋1pt 枠線へ切替 |
| 4 | `ElasticPillButtonStyle` | スケールバウンスを抑止し、穏やかな明度変化（`brightness`）のみ適用 | 不透明ボタン背景＋コントラスト確保済みボーダーへ切替 |
| 5 | `ElasticSegmentedBar` | バウンスなしの `.easeOut(duration: 0.16)` で単一移動 | トラック・選択ピルともに `theme.opaqueSurface`＋明確な境界へ切替 |
| 6 | `ElasticRubberCard` | ドラッグ伸縮・傾き・時差スカッシュを無効化し、シンプルフェード出現のみ | カード面を不透明サーフェス＋1pt 境界線へ切替 |
| 7 | `ElasticBurstToggle` | 6 粒スパークル拡散と過剰なスケールバウンスを抑止 | カプセル背景を `theme.opaqueSurface`＋1pt 枠線へ切替 |
| 8 | `ElasticToastPill` | スプリング移動を抑止し、不透明度フェードイン/アウトのみ | ブラー・影を抑え、`theme.opaqueSurface`＋コントラスト枠線へ切替 |
| 9 | `ElasticMotionCore` 物理・検出基盤 | `ElasticMotion.animation(_:reduceMotion: true)` により 0.18s イーズアウトへ統一 | UI 非依存レイヤーのためテーマ環境値を通じて上位へ委譲 |
