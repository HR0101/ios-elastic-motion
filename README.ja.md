[English](README.md) | 日本語

# ElasticMotion

**iOS向けの汎用・触覚的（Tactile）物理ベース Elastic & Liquid モーションライブラリ**

- **Swift**: 6.0+（Strict Concurrency 準拠）
- **iOS**: 17.0+（iOS 26+ ネイティブ Liquid Glass 自動対応、iOS 17-25 は Canvas Metaball フォールバック）
- **パッケージ管理**: Swift Package Manager（[Package.swift](Package.swift)）
- **ライセンス**: MIT（[LICENSE](LICENSE)）

`ElasticMotion` は、プロダクション品質のマイクロインタラクションを実現する SwiftUI / UIKit 向けモーションライブラリです。UI非依存の物理仕様・状態機械コア（`ElasticMotionCore`）を基盤に、iOS 26 のネイティブ Liquid Glass 自動対応、iOS 17〜25 向けの Canvas Metaball フォールバック、システム準拠のテーマ機構、IME/UTF-16 安全なリアルタイムテキスト検出を統合しています。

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
| **最小対応 OS** | iOS 17.0+ | 全コンポーネント動作（Canvas Metaball フォールバック適用） |
| **拡張対応 OS** | iOS 26.0+ | ネイティブ Liquid Glass（`GlassEffectContainer`）自動適用 |
| **Swift** | Swift 6.0+ | Strict Concurrency 準拠 |
| **macOS（ユニットテスト）** | macOS 14.0+ | `ElasticMotionCore` の Swift Testing を `swift test` で実行可能 |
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

## アーキテクチャとリポジトリ構成

```text
.
├── Package.swift                 # SwiftPM 定義（ElasticMotionCore, ElasticMotion）
├── Sources/
│   ├── ElasticMotionCore/        # UI非依存の物理仕様・数学・状態機械・IME/UTF-16安全なトークン検出
│   └── ElasticMotion/            # 全9パターンの SwiftUI/UIKit コンポーネント + ElasticMotionTheme
├── Tests/
│   └── ElasticMotionTests/       # Swift Testing によるコアユニットテスト
├── ElasticMotionShowcase/        # ElasticMotion を利用するデモアプリおよび UI テスト
├── skills/
│   └── ios-elastic-motion/       # AI エージェント向けスキル定義
├── docs/assets/                  # デモ動画などのアセット
└── LICENSE                       # MIT License
```

## アクセシビリティと IME / UTF-16 安全性

- **視差効果を減らす (`accessibilityReduceMotion`)**: 大きなスプリングの跳ね返り、弾道軌道、メタボール変形を自動的に抑制し、状態変化が明確に伝わるフェード・線形遷移へ切り替えます。
- **透明度を下げる (`accessibilityReduceTransparency`)**: 半透明のガラス合成を無効化し、システムのセマンティック背景色を用いた高コントラストな不透明サーフェスへフォールバックします。
- **変換中状態の尊重**: `Sources/ElasticMotionCore/` のリアルタイム検出ロジックは、日本語のかな漢字変換など未確定テキスト（`markedTextRange`）が存在する間、誤検出を回避します。
- **UTF-16 オフセット整合**: Swift の `String.Index` と UIKit / `NSRange` の UTF-16 オフセット変換を厳密に扱い、日本語・サロゲートペア・結合文字を含む文字列でも範囲外クラッシュを防止します。

## AI エージェント向けスキル

[`skills/ios-elastic-motion/`](skills/ios-elastic-motion/) に AI コーディングエージェント向けのスキルを同梱しています。`ElasticMotionTheme` の適用規約や iOS 26 / iOS 17 フォールバック設計に沿ったコード生成を自動化できます。

## テストの実行方法

### コアユニットテスト（macOS 14+）

```bash
swift test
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
