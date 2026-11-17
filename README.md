# ios-elastic-motion

有機的で心地よい弾力（Asymmetric Elastic Springs）、因果の繋がるリアルタイム文字判定アニメーション、iOS 26+ Liquid Glass / iOS 17+ Canvas メタボールによるリキッドキャンセルUIをまとめた **iOS 向け UI モーションスキル & SwiftUI ショーケース集** です。

---

## Included Motion Patterns (全9パターン)

1. **弾性アーチ変形モーダルシート (`ElasticArchSheetShape`)**
   背面スクロールビューを `1.0x` 維持＋20%減光し、シート上端が凸アーチ（`+40〜62pt` 相当）→ 凹サグへ減衰振動しながら着地。
2. **送信ボタン活性遷移＆発射ポップ**
   1文字目入力で非活性→活性へ `160ms` カラー補間。送信時は矢印が上方へポップ消滅し、新規カードが弾性挿入。
3. **リアルタイムテキスト判定 → 放物線オーブ飛翔 → ピル展開 (`DetectionFlightLayer`)**
   入力停止デバウンス（`550ms`）後、日時トークン（例: `16時`）直下に下線を描画 → 右端オーブへ凝縮 → 低めホップの2次ベジェ曲線でツールバーのベルへ着弾 → 濃紫リマインダーピルへ展開。
4. **リキッドキャンセルUI (`LiquidGlassCancelHeader` / `LiquidMetaballCancelHeader`)**
   `×` の90°回転（`+` 通過）に連動し、「捨てる」「下書きに保存」の2カプセルが連鎖分離（iOS 26+ `GlassEffectContainer` & iOS 17–25 互換 `Canvas` `.alphaThreshold`＋`.blur` メタボール）。閉じる際はオーバーシュート無しで格納し、タイトルを時間差復帰。
5. **スクイッシュ押し込み (`SquishyPillButtonStyle`)**
   押下時に体積を保つ横潰れ（`1.07x / 0.90y`）、離すと低減衰スプリング（`dampingFraction: 0.45`）で反発。
6. **ゼリー・セグメントピル (`ElasticSegmentedBar`)**
   タブ切替時に先行端・追従端へ異なるスプリングを与え、移動中だけ白カプセルが進行方向へ伸び縮み。
7. **ゼリー出現＆ラバーバンドカード (`JellyRubberCard`)**
   リスト時差（`55ms`）での縦長スカッシュ出現と、漸近抵抗ドラッグ（`rubberBand`）＋反発復帰。
8. **スパークル・ポップトグル＆数字ロール (`SparklePopToggle`)**
   タップの縮み→膨張と同時に6粒パステル円が放射拡散し、`.contentTransition(.numericText)` でカウントをロール更新。
9. **浮遊ゼリー・トーストピル (`JellyToastPill`)**
   円からカプセルへ弾性展開し、消去時は `dampingFraction: 0.92` で揺れずに収納。

---

## Repository Structure

```text
.
├── skills/
│   └── ios-elastic-motion/
│       ├── SKILL.md
│       └── references/
│           ├── motion-spec.md        # 実測タイミング・pt換算・カラー/スプリングトークン
│           └── swiftui-patterns.md   # iOS 17+ / iOS 26+ Swift 5・6 検証済み実装レシピ
└── ElasticMotionShowcase/
    ├── ElasticMotionShowcase.xcodeproj
    ├── ElasticMotionShowcase/        # SwiftUI + UIKit(UITextView) 全9パターン実装アプリ
    └── ElasticMotionShowcaseUITests/ # UIテスト一式
```

---

## Skill Installation

### Gemini CLI / Antigravity / Claude Code 等
`skills/ios-elastic-motion` を各エージェントのスキルディレクトリへ配置またはシンボリックリンクして利用できます：

```bash
git clone https://github.com/HR0101/ios-elastic-motion.git
mkdir -p ~/.gemini/skills
ln -s "$(pwd)/ios-elastic-motion/skills/ios-elastic-motion" ~/.gemini/skills/ios-elastic-motion
```

---

## Running the Showcase App & UI Tests

Xcode プロジェクトを開いて iOS Simulator で実行、またはコマンドラインから UI テストを実行できます（Xcode 27.2 / iOS 27.2 Simulator で動作確認済み）：

```bash
xcodebuild \
  -project ElasticMotionShowcase/ElasticMotionShowcase.xcodeproj \
  -scheme ElasticMotionShowcase \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  test
```
