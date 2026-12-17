English | [日本語](README.ja.md)

# ElasticMotion

**Tactile, physics-driven elastic and liquid motion library for iOS 17+ and macOS 14+.**

- **Swift**: 6.0+ (Strict Concurrency)
- **Platforms**: iOS 17.0+ and macOS 14.0+ (Enhanced iOS 18+/macOS 15+ `MeshGradient`, iOS 26+/macOS 26+ Liquid Glass, Metal GPU shaders, CoreHaptics / AppKit Haptics)
- **Package Manager**: Swift Package Manager ([Package.swift](Package.swift))
- **AI Agent Index**: [`llms.txt`](llms.txt) | [`AGENTS.md`](AGENTS.md) | [`manifest.json`](skills/ios-elastic-motion/manifest.json)
- **License**: MIT ([LICENSE](LICENSE))

`ElasticMotion` is a modular **Tactile Physics Engine + opt-in SwiftUI UIKit** for **iOS / iPadOS 17.0 - 27.x and macOS 14.0 - 27.x**. Adopt only the layer you need: pure Swift physics (`ElasticMotionCore`), a zero-Metal / zero-theme-lock-in 5-pillar motion engine (`ElasticMotionFoundation`), an opt-in 7-axis design-token UIKit (`ElasticUI`, also ejectable via `scripts/elastic-eject.py`), optional Metal distortions (`ElasticMotionFX`), and the optional semantic text-flight plugin (`ElasticTextFlow`) — or import the all-in-one `ElasticMotion` umbrella.

## Demo

<img src="docs/assets/demo-elastic-motion-showcase.gif" width="320" alt="ElasticMotionShowcase Demo" />

[Watch Full-Resolution Demo Video (MP4)](https://github.com/HR0101/ios-elastic-motion/raw/main/docs/assets/demo-elastic-motion-showcase.mp4)

*Recorded from `ElasticMotionShowcase` on iOS Simulator: Elastic Segmented Bar, Elastic Arch Sheet, IME-safe real-time token detection with `DetectionFlightLayer`, `LiquidCancelHeaderView` (iOS 26 Liquid Glass & iOS 17-25 Canvas Metaball), Sparkle Toggle, Rubber-Band Card, and Jelly Toast.*

## Key Highlights

- **Adaptive Liquid Glass Architecture**: Automatically adopts native iOS 26 `GlassEffectContainer` surfaces when available, while falling back cleanly to a high-frame-rate Canvas Metaball renderer on iOS 17 through iOS 25.
- **System-First Theming**: Ships with `ElasticMotionTheme` defaulting to `.system` (Apple HIG semantic colors and Light/Dark Mode parity) so components fit finance, productivity, and enterprise apps out of the box, alongside an opt-in `.pastel` preset.
- **Swift 6 Strict Concurrency**: Built from the ground up for Swift 6.0+ with `Sendable`-safe physics tokens, state machines, and isolated UI boundaries.
- **Testable UI-Independent Core**: Core kinematics, geometry math, state machines, and text detection live in `ElasticMotionCore`, runnable directly via `swift test` on macOS 14+ without launching a simulator.
- **Accessibility & IME/UTF-16 Safe**: Respects `Reduce Motion` and `Reduce Transparency` across all components and prevents cursor or range corruption during CJK/Japanese IME composition.

## Requirements

| Platform / Tool | Requirement | Notes |
| :--- | :--- | :--- |
| **iOS / iPadOS** | iOS 17.0 - 27.x | Full component support, resizable iPhone / iPhone Duo ready (zero `UIScreen.main`), native Liquid Glass on OS 26+/27+ |
| **macOS** | macOS 14.0 - 27.x | Full SwiftUI + AppKit `NSTextView`, `NSHapticFeedbackManager`, pointer-interactive Liquid Glass, `.elasticWindowActiveAware()` |
| **Xcode** | Xcode 26 / Xcode 27 | Swift Package Manager & Xcode 27 Agent Skills compatible |
| **Swift** | Swift 6.0+ | Strict Concurrency compliant |
| **Package Manager** | Swift Package Manager | Defined in [Package.swift](Package.swift) |

## Installation

Add this repository as a package dependency in your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/HR0101/ios-elastic-motion.git", from: "1.0.0")
]
```

Then add `ElasticMotion` to your target dependencies:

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

## Quick Start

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

## Component Catalog (9 Patterns)

| # | Pattern / Component | Layer | Description |
| :- | :--- | :--- | :--- |
| 1 | `ElasticArchSheetShape` | SwiftUI | Elastic arch-deforming sheet contour driven by drag and presentation progress. |
| 2 | `DetectionFlightLayer` | SwiftUI | Ballistic flight overlay that animates detected text tokens from source bounds to target slots. |
| 3 | `LiquidCancelHeaderView` | SwiftUI | Adaptive Liquid Glass (iOS 26+) / Canvas Metaball (iOS 17-25) header with fluid cancel morphing. |
| 4 | `ElasticPillButtonStyle` | SwiftUI | Tactile pill button style with velocity-aware compression and spring rebound. |
| 5 | `ElasticSegmentedBar` | SwiftUI | Rubber-band segmented selector with continuous elastic indicator stretching. |
| 6 | `ElasticRubberCard` | SwiftUI | Interactive card surface with resistance-clamped drag physics and snap-back recovery. |
| 7 | `ElasticBurstToggle` | SwiftUI | Elastic toggle switch with subtle radial burst feedback and damped settle. |
| 8 | `ElasticToastPill` | SwiftUI | Floating status toast pill with spring-driven presentation, swipe dismissal, and status tinting. |
| 9 | Realtime Token Detection Pipeline | Core + UIKit/SwiftUI | IME-aware, UTF-16-safe real-time text scanning (`ElasticMotionCore`) paired with live visual feedback. |

## Modular Architecture & Progressive Adoption

| Product | Role | Dependencies | Hybrid Eject |
| :--- | :--- | :--- | :--- |
| `ElasticMotionCore` | Layer 0 pure Swift physics & math kernel | None | SwiftPM |
| `ElasticMotionFoundation` | Layer 1 5-pillar SwiftUI modifiers, `.elasticMotionPolicy(...)`, 4-vocabulary haptics | Core | SwiftPM |
| `ElasticUI` | Layer 2 opt-in UIKit (7-axis `ElasticTheme`, `ElasticSurfaceStyle`, components) | Core + Foundation | SwiftPM or `elastic-eject.py` |
| `ElasticMotionFX` | Optional Metal GPU distortion shaders & `ElasticMeshBackgroundView` | Core + Foundation + UI | SwiftPM or `elastic-eject.py` |
| `ElasticTextFlow` | Optional IME-safe token tracking, Bezier flight & Liquid Glass header | Core + Foundation + UI | SwiftPM or `elastic-eject.py` |
| `ElasticMotion` | Umbrella re-export of all 5 modules (100% backward compatible) | All | SwiftPM |

```bash
# Inspect or copy an ElasticUI / ElasticTextFlow component directly into your app
python3 scripts/elastic-eject.py list --module ElasticUI
python3 scripts/elastic-eject.py add ElasticDetentSlider --dest Sources/Components
```

```text
.
├── Package.swift                 # Modular SwiftPM manifest (6 library products, 2 test targets)
├── Sources/
│   ├── ElasticMotionCore/        # Pure Swift physics, spring specs, math, RTL sign
│   ├── ElasticMotionFoundation/  # 5-pillar modifiers, unified policy, 4-vocabulary haptics
│   ├── ElasticUI/                # 7-axis ElasticTheme, Style protocols, ejectable components
│   ├── ElasticMotionFX/          # Optional Metal shaders & MeshGradient
│   ├── ElasticTextFlow/          # Optional token detection, Bezier flight & Liquid Glass header
│   └── ElasticMotion/            # Umbrella re-export module
├── Tests/
│   ├── ElasticMotionTests/       # Pure Core physics unit tests
│   └── ElasticTextFlowTests/     # Token detection & state machine unit tests
├── scripts/
│   ├── check-docs-drift.py       # Docs, symbol, UIScreen.main & manifest drift checker
│   └── elastic-eject.py          # Hybrid distribution source-eject CLI
├── ElasticMotionShowcase/        # Demo application importing ElasticMotion + UI tests
├── skills/ios-elastic-motion/    # AI agent skill & v2.0 manifest (modules, intents, constraints)
└── LICENSE                       # MIT License
```

## Accessibility & IME / UTF-16 Safety

- **Reduce Motion (`accessibilityReduceMotion`)**: Replaces high-amplitude spring overshoot, ballistic arcs, and metaball warping with crisp opacity cross-fades and linear settle transitions.
- **Reduce Transparency (`accessibilityReduceTransparency`)**: Disables translucent glass blending in favor of high-contrast opaque surfaces using semantic system backgrounds.
- **RTL & Keyboard Navigation Parity**: Full right-to-left layout mirroring (`layoutDirection` + `ElasticMath.layoutDirectionSign`) and macOS/iPadOS keyboard navigation (`.focusable()`, `.onKeyPress`, `.keyboardShortcut(.cancelAction)`, `.isModal`, `.accessibilityAction(.escape)`) across interactive controls and sheets.
- **App Store Privacy Manifest**: `ElasticMotionFoundation` bundles `PrivacyInfo.xcprivacy` declaring `NSPrivacyAccessedAPICategorySystemBootTime` (`35F9.1`) for CoreHaptics timing.
- **Composition-Aware Scanning**: Real-time token detection in `Sources/ElasticMotionCore/` defers detection while `markedTextRange != nil` (such as Japanese Kana-Kanji or Chinese Pinyin input).
- **UTF-16 Range Alignment**: Boundary calculations bridge Swift `String.Index` and UIKit/NSRange UTF-16 offsets cleanly, preventing out-of-bounds crashes with multibyte characters, surrogate pairs, and composed character sequences.

## AI Agent Discoverability & Skill

This repository is engineered for zero-friction discovery by AI coding agents (Claude Code, Cursor, Codex, Gemini CLI):

- **[`llms.txt`](llms.txt)**: Compact root-level routing table mapping UI surfaces and intents to exact APIs, file paths, iOS/macOS support, and 1-line snippets.
- **[`AGENTS.md`](AGENTS.md)**: Repo-level coding agent guidelines covering the 3-layer architecture, iOS 17+ / macOS 14+ rules, Swift 6 concurrency, Reduce Motion, and verification commands.
- **[`skills/ios-elastic-motion/manifest.json`](skills/ios-elastic-motion/manifest.json)**: Machine-readable JSON catalog of all Layer 0 / Layer 1 / Layer 2 APIs, validated automatically by `scripts/check-docs-drift.py`.
- **Structured Source Headers**: Every source file includes `@elastic-layer`, `@platforms`, and `@keywords` metadata comments (`grep -rn "@keywords:" Sources/`).
- **[`skills/ios-elastic-motion/`](skills/ios-elastic-motion/)**: Full SwiftUI skill instructions and motion specifications.

## Running Tests

### Build Package (iOS 17+ & macOS 14+)

```bash
swift build
```

### Core Unit Tests (macOS 14+)

```bash
swift test
```

### Docs & Manifest Drift Check

```bash
python3 scripts/check-docs-drift.py
```

### Showcase App & UI Tests (iOS Simulator)

```bash
xcodebuild test \
  -project ElasticMotionShowcase/ElasticMotionShowcase.xcodeproj \
  -scheme ElasticMotionShowcase \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro'
```

## License

`ElasticMotion` is released under the MIT License. See [LICENSE](LICENSE) for full details.
