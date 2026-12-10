English | [日本語](README.ja.md)

# ElasticMotion

**Tactile, physics-driven elastic and liquid motion components for iOS.**

- **Swift**: 6.0+ (Strict Concurrency)
- **iOS**: 17.0+ (Enhanced iOS 26+ Liquid Glass, Canvas Metaball fallback on iOS 17-25)
- **Package Manager**: Swift Package Manager ([Package.swift](Package.swift))
- **License**: MIT ([LICENSE](LICENSE))

`ElasticMotion` is a production-ready SwiftUI and UIKit motion library engineered for responsive, physically grounded micro-interactions. It combines UI-independent spring and state-machine primitives (`ElasticMotionCore`) with adaptive iOS 26 Liquid Glass surfaces, seamless iOS 17-25 Canvas Metaball fallbacks, system-first theming, and IME/UTF-16-safe real-time text token detection.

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
| **iOS (Minimum)** | iOS 17.0+ | Full component support with Canvas Metaball fallback |
| **iOS (Enhanced)** | iOS 26.0+ | Automatic native Liquid Glass (`GlassEffectContainer`) rendering |
| **Swift** | Swift 6.0+ | Strict Concurrency compliant |
| **macOS (Unit Tests)** | macOS 14.0+ | Runs `ElasticMotionCore` Swift Testing suite via `swift test` |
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

## Architecture & Repository Layout

```text
.
├── Package.swift                 # SwiftPM manifest (ElasticMotionCore, ElasticMotion)
├── Sources/
│   ├── ElasticMotionCore/        # UI-independent physics specs, math, state machines, IME/UTF-16 token detection
│   └── ElasticMotion/            # 9 SwiftUI/UIKit motion patterns + ElasticMotionTheme
├── Tests/
│   └── ElasticMotionTests/       # Swift Testing unit tests for Core logic
├── ElasticMotionShowcase/        # Demo application importing ElasticMotion + UI tests
├── skills/
│   └── ios-elastic-motion/       # AI agent skill definition and usage guidelines
├── docs/assets/                  # Demo media assets
└── LICENSE                       # MIT License
```

## Accessibility & IME / UTF-16 Safety

- **Reduce Motion (`accessibilityReduceMotion`)**: Replaces high-amplitude spring overshoot, ballistic arcs, and metaball warping with crisp opacity cross-fades and linear settle transitions.
- **Reduce Transparency (`accessibilityReduceTransparency`)**: Disables translucent glass blending in favor of high-contrast opaque surfaces using semantic system backgrounds.
- **Composition-Aware Scanning**: Real-time token detection in `Sources/ElasticMotionCore/` defers detection while `markedTextRange != nil` (such as Japanese Kana-Kanji or Chinese Pinyin input).
- **UTF-16 Range Alignment**: Boundary calculations bridge Swift `String.Index` and UIKit/NSRange UTF-16 offsets cleanly, preventing out-of-bounds crashes with multibyte characters, surrogate pairs, and composed character sequences.

## AI Agent Skill

This repository includes a dedicated skill package under [`skills/ios-elastic-motion/`](skills/ios-elastic-motion/) so coding agents can generate idiomatic `ElasticMotion` integrations, apply `ElasticMotionTheme` correctly, and respect iOS 26 / iOS 17 fallback boundaries.

## Running Tests

### Core Unit Tests (macOS 14+)

```bash
swift test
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
