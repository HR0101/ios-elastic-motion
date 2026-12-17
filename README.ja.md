[English](README.md) | 日本語

# ElasticMotion

**iOS 17+ / macOS 14+ 両対応の汎用・触覚的（Tactile）物理ベース Elastic & Liquid モーションライブラリ**

- **Swift**: 6.0+（Strict Concurrency 準拠）
- **対応プラットフォーム**: iOS 17.0+ / macOS 14.0+（iOS 18+/macOS 15+ `MeshGradient`、iOS 26+/macOS 26+ Liquid Glass、Metal GPU シェーダー、CoreHaptics / AppKit Haptics 自動適応）
- **パッケージ管理**: Swift Package Manager（[Package.swift](Package.swift)）
- **AI エージェント向け索引**: [`llms.txt`](llms.txt) | [`AGENTS.md`](AGENTS.md) | [`manifest.json`](skills/ios-elastic-motion/manifest.json)
- **ライセンス**: MIT（[LICENSE](LICENSE)）

`ElasticMotion` は、iOS / iPadOS 17.0 - 27.x および macOS 14.0 - 27.x に対応したモジュラー型の **Tactile Physics Engine + 任意導入 SwiftUI UIKit** です。純粋 Swift 物理カーネル（`ElasticMotionCore`）、Metal・テーマ非依存の 5 本柱モーション基盤（`ElasticMotionFoundation`）、7 軸デザイン トークン `ElasticTheme` と `ElasticSurfaceStyle` を備えた任意 UIKit（`ElasticUI`、`scripts/elastic-eject.py` によるソース展開にも対応）、任意 Metal シェーダ（`ElasticMotionFX`）、テキスト空間飛行プラグイン（`ElasticTextFlow`）から必要な層だけを選択導入でき、従来の `import ElasticMotion` アンブレラ互換も 100% 維持しています。

## デモ

<img src="docs/assets/demo-elastic-motion-showcase.gif" width="320" alt="ElasticMotionShowcase デモ" />

[高画質デモ動画を再生 (MP4)](https://github.com/HR0101/ios-elastic-motion/raw/main/docs/assets/demo-elastic-motion-showcase.mp4)

*`ElasticMotionShowcase` を iOS シミュレータで実機収録したデモです（Elastic Segmented Bar、Elastic Arch Sheet、IME変換に安全なリアルタイムトークン検出＋`DetectionFlightLayer`、`LiquidCancelHeaderView` による iOS 26 Liquid Glass / Canvas Metaball 遷移、Sparkle Toggle、Rubber-Band Card、Jelly Toast）。*

## 主な特長

- **適応型 Liquid Glass アーキテクチャ**: iOS 26.0 以降ではネイティブの `GlassEffectContainer` に自動対応し、iOS 17.0〜25.x では高フレームレートの Canvas Metaball レンダリングへシームレスにフォールバックします。
- **システム準拠のデフォルトテーマ**: `ElasticMotionTheme` のデフォルトに `.system`（Apple HIG のセマンティックカラーおよびライト/ダークモード対応）を採用。金融・業務・ユーティリティ系アプリにそのまま馴染み、必要に応じて `.pastel` プリセットへ切り替えられます。
- **Swift 6 Strict Concurrency 準拠**: Swift 6.0+ の厳格な並行性チェックに対応し、`Sendable` 安全な物理トークンと明確な UI 境界を設計しています。
- **UI非依存でテスト可能なコア層**: 物理計算・幾何計算・状態機械・テキスト検出ロジックを `ElasticMotionCore` に分離しており、macOS 14+ 上でシミュレータ不要の高速な `swift test` が実行できます。
- **アクセシビリティと IME/UTF-16 安全性**: 全コンポーネントで「視差効果を減らす」「透明度を下げる」に対応し、日本語等の IME 変換中やマルチバイト文字環境でもオフセット崩れを防ぎます。

## 動作要件

| 項目 | 要件 | 備考 |
| :--- | :--- | :--- |
| **iOS / iPadOS** | iOS 17.0 - 27.x | 全コンポーネント動作、リサイズ可能 iPhone / iPhone Duo 対応（`UIScreen.main` 依存ゼロ）、OS 26+/27+ ネイティブ Liquid Glass 自動適用 |
| **macOS** | macOS 14.0 - 27.x | SwiftUI + AppKit `NSTextView`、`NSHapticFeedbackManager`、ポインタ連動 Liquid Glass、`.elasticWindowActiveAware()` 対応 |
| **Xcode** | Xcode 26 / Xcode 27 | Swift Package Manager および Xcode 27 Agent Skills ワークフロー対応 |
| **Swift** | Swift 6.0+ | Strict Concurrency 準拠 |
| **パッケージ管理** | Swift Package Manager | [Package.swift](Package.swift) にて定義 |

## インストール

### Swift Package Manager (`Package.swift`)

```swift
dependencies: [
    .package(url: "https://github.com/HR0101/ios-elastic-motion.git", from: "1.0.0")
]
```

ターゲットの依存関係に `ElasticMotion` を追加します。

```swift
targets: [
    .target(
        name: "YourApp",
        dependencies: [
            .product(name: "ElasticMotion", package: "ios-elastic-motion")
        ]
    )
]
```

## クイックスタート

```swift
import SwiftUI
import ElasticMotion

struct QuickStartView: View {
    var body: some View {
        VStack(spacing: 16) {
            Button("Confirm Action") { }
                .buttonStyle(ElasticPillButtonStyle())
        }
        .padding()
        .elasticMotionTheme(.system)
    }
}
```

## コンポーネント一覧（全9パターン）

| # | パターン / コンポーネント名 | レイヤー | 概要 |
| :- | :--- | :--- | :--- |
| 1 | `ElasticArchSheetShape` | SwiftUI | ドラッグ量や表示進捗に連動してアーチ状に弾性変形するシート形状。 |
| 2 | `DetectionFlightLayer` | SwiftUI | 検出されたテキストトークンを元座標からターゲット領域へ飛ばす弾道オーバーレイ。 |
| 3 | `LiquidCancelHeaderView` | SwiftUI | iOS 26+ の Liquid Glass と iOS 17-25 の Canvas Metaball に自動適応するキャンセルヘッダー。 |
| 4 | `ElasticPillButtonStyle` | SwiftUI | 押下時の圧縮とバネ反発を備えた触覚的ピルボタンスタイル。 |
| 5 | `ElasticSegmentedBar` | SwiftUI | インジケータが弾性的に伸縮追従するセグメントコントロール。 |
| 6 | `ElasticRubberCard` | SwiftUI | 抵抗クランプ付きドラッグ物理と復元挙動を持つインタラクティブカード。 |
| 7 | `ElasticBurstToggle` | SwiftUI | 放射状の微細なバースト表現と減衰収束を備えた弾性トグル。 |
| 8 | `ElasticToastPill` | SwiftUI | スプリング出現・スワイプ消去・ステータス配色に対応したフローティングトースト。 |
| 9 | リアルタイムトークン検出パイプライン | Core + UIKit/SwiftUI | IME変換・UTF-16境界に安全なリアルタイムテキスト解析（`ElasticMotionCore`）とライブUI連携。 |

## モジュラー構成と段階的採用（Progressive Adoption）

| プロダクト | 役割 | 依存 | 配布形態 |
| :--- | :--- | :--- | :--- |
| `ElasticMotionCore` | Layer 0 純粋 Swift 物理・数学カーネル | なし | SwiftPM |
| `ElasticMotionFoundation` | Layer 1 5本柱 Modifier、`.elasticMotionPolicy(...)`、4語彙 Haptics | Core | SwiftPM |
| `ElasticUI` | Layer 2 任意導入 UIKit（7軸 `ElasticTheme`、`ElasticSurfaceStyle`、コンポーネント群） | Core + Foundation | SwiftPM または `elastic-eject.py` |
| `ElasticMotionFX` | 任意 Metal GPU 物理変形シェーダ・`ElasticMeshBackgroundView` | Core + Foundation + UI | SwiftPM または `elastic-eject.py` |
| `ElasticTextFlow` | 任意 IME 安全トークン追跡・ベジェ飛行・Liquid Glass ヘッダー | Core + Foundation + UI | SwiftPM または `elastic-eject.py` |
| `ElasticMotion` | 全 5 モジュールを再エクスポートするアンブレラ（100% 後方互換） | 全モジュール | SwiftPM |

```bash
# ElasticUI / ElasticTextFlow のコンポーネントをアプリ内へ直接コピー展開（ハイブリッド配布）
python3 scripts/elastic-eject.py list --module ElasticUI
python3 scripts/elastic-eject.py add ElasticDetentSlider --dest Sources/Components
```

```text
.
├── Package.swift                 # モジュラー SwiftPM 定義（6プロダクト、2テストターゲット）
├── Sources/
│   ├── ElasticMotionCore/        # 純粋 Swift 物理仕様・数学・RTL 方向変換
│   ├── ElasticMotionFoundation/  # 5本柱 Modifier・統一ポリシー・4語彙 Haptics
│   ├── ElasticUI/                # 7軸 ElasticTheme・Style プロトコル・UI コンポーネント群
│   ├── ElasticMotionFX/          # 任意 Metal シェーダ・MeshGradient
│   ├── ElasticTextFlow/          # 任意トークン検出・空間飛行・Liquid Glass ヘッダー
│   └── ElasticMotion/            # アンブレラ再エクスポート
├── Tests/
│   ├── ElasticMotionTests/       # Core 物理ユニットテスト
│   └── ElasticTextFlowTests/     # トークン検出・状態機械ユニットテスト
├── scripts/
│   ├── check-docs-drift.py       # ドキュメント・公開シンボル・UIScreen.main・Manifest 整合性検査
│   └── elastic-eject.py          # ハイブリッド配布用ソース展開 CLI
├── ElasticMotionShowcase/        # デモアプリおよび UI テスト
├── skills/ios-elastic-motion/    # AI エージェント向けスキル・v2.0 manifest
└── LICENSE                       # MIT License
```

## アクセシビリティと IME / UTF-16 安全性

- **視差効果を減らす (`accessibilityReduceMotion`)**: 大きなスプリングの跳ね返り、弾道軌道、メタボール変形を自動的に抑制し、状態変化が明確に伝わるフェード・線形遷移へ切り替えます。
- **透明度を下げる (`accessibilityReduceTransparency`)**: 半透明のガラス合成を無効化し、システムのセマンティック背景色を用いた高コントラストな不透明サーフェスへフォールバックします。
- **RTL・キーボード操作・モーダル A11y 完全対応**: `ElasticDetentSlider`、`ElasticSegmentedBar`、`ElasticSwipeActionRow`、`LiquidMetaballCancelHeader` での `layoutDirection` 反転および `.focusable()` + `.onKeyPress` 操作、`ElasticArchSheet` の `.isModal` / Escape キー終了に対応しています。
- **App Store プライバシーマニフェスト同梱**: `ElasticMotionFoundation` に `PrivacyInfo.xcprivacy` を同梱し、`NSPrivacyAccessedAPICategorySystemBootTime`（理由コード `35F9.1`）を宣言済みです。
- **変換中状態の尊重**: `Sources/ElasticMotionCore/` のリアルタイム検出ロジックは、日本語のかな漢字変換など未確定テキスト（`markedTextRange`）が存在する間、誤検出を回避します。
- **UTF-16 オフセット整合**: Swift の `String.Index` と UIKit / `NSRange` の UTF-16 オフセット変換を厳密に扱い、日本語・サロゲートペア・結合文字を含む文字列でも範囲外クラッシュを防止します。

## AI エージェント向け探索ガイド・スキル

AI コーディングエージェントが「どの UI にどのアニメーションを適用すべきか」を迷わず即座に特定できるよう、以下の機械可読インデックスを同梱しています。

- **[`llms.txt`](llms.txt)**: UI 用途から最適な API・ファイルパス・iOS/macOS 対応状況・1 行スニペットを引けるルート索引
- **[`AGENTS.md`](AGENTS.md)**: 3 層アーキテクチャ選定ルール、iOS/macOS クロスプラットフォーム規約、Swift 6 / Reduce Motion / 絵文字禁止ガードレール
- **[`skills/ios-elastic-motion/manifest.json`](skills/ios-elastic-motion/manifest.json)**: 全公開 API の構造化 JSON カタログ（`scripts/check-docs-drift.py` で実ファイル存在を自動検証）
- **ソースヘッダメタデータ**: 全ソースファイル先頭に `@elastic-layer` / `@platforms` / `@keywords` を付与（`grep -rn "@keywords:" Sources/` で横断検索可能）
- **[`skills/ios-elastic-motion/`](skills/ios-elastic-motion/)**: 詳細な SwiftUI 実装スキルと物理仕様書

## テストの実行方法

### パッケージビルド（iOS 17+ / macOS 14+）

```bash
swift build
```

### コアユニットテスト（macOS 14+）

```bash
swift test
```

### ドキュメント・Manifest 整合性チェック

```bash
python3 scripts/check-docs-drift.py
```

### デモアプリおよび UI テスト（iOS シミュレータ）

```bash
xcodebuild test \
  -project ElasticMotionShowcase/ElasticMotionShowcase.xcodeproj \
  -scheme ElasticMotionShowcase \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

## ライセンス

`ElasticMotion` は MIT License の下で公開されています。詳細は [LICENSE](LICENSE) を参照してください。
