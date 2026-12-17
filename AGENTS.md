# AGENTS.md — AI Coding Agent Guide for ElasticMotion

This repository is a modular Swift 6.0+ Tactile Physics Engine and opt-in SwiftUI UIKit targeting **iOS / iPadOS 17.0 - 27.x and macOS 14.0 - 27.x**.

## 1. Modular Package Architecture (Progressive Adoption)

Prefer the narrowest module that solves the user's task:

- **`ElasticMotionCore`** (`Sources/ElasticMotionCore/`): Pure Swift physics/math kernel with zero UI or Metal dependencies (`ElasticSpringSpec`, `MotionIntensity`, `ElasticMath`, `ElasticVelocityFilter`, `ElasticParticleSolver`, `ContinuousSpringState`).
- **`ElasticMotionFoundation`** (`Sources/ElasticMotionFoundation/`): 5-pillar SwiftUI motion engine, unified `.elasticMotionPolicy(...)`, and 4-vocabulary `ElasticHapticEngine` (`impact`, `tension`, `release`, `detent`). Zero Metal or theme lock-in.
- **`ElasticUI`** (`Sources/ElasticUI/`): Opt-in modular UIKit with 7-axis `ElasticTheme` (`.system` zero-config default), `ElasticSurfaceStyle` protocol, and ejectable components.
- **`ElasticMotionFX`** (`Sources/ElasticMotionFX/`): Optional Metal GPU shader distortions and `ElasticMeshBackgroundView`.
- **`ElasticTextFlow`** (`Sources/ElasticTextFlow/`): Optional plugin for IME-safe token tracking (`TokenTrackingTextView`), Bezier orb flight (`DetectionFlightLayer`), and OS 26/27 Liquid Glass cancel headers (`LiquidCancelHeaderView`).
- **`ElasticMotion`** (`Sources/ElasticMotion/`): Umbrella re-export of all 5 modules for backward compatibility.

## 2. How to Find the Right API Fast

1. **Read `skills/ios-elastic-motion/manifest.json`** (schema v2.0: includes `module`, `intents`, `incompatibleWith`, `ejectable`, file paths, and snippets) or **`llms.txt`**.
2. **Search source headers by keyword**:
   ```bash
   grep -rn "@keywords:" Sources/
   grep -rn "@elastic-layer:" Sources/
   ```
3. **Hybrid Distribution (Ejectable UI)**: When a user wants full design ownership of an `ElasticUI` / `ElasticTextFlow` component, inspect or copy it via:
   ```bash
   python3 scripts/elastic-eject.py list --module ElasticUI
   python3 scripts/elastic-eject.py add ElasticDetentSlider --dest path/to/App/Components
   ```

## 3. Composition Constraints & Cross-Platform Guardrails

- **Do Not Double-Apply Motion**: Never wrap `ElasticAsyncButton` in `.elasticPress()` or `.buttonStyle(.elastic)`, and never wrap `ElasticSwipeActionRow`, `ElasticDetentSlider`, or `ElasticRubberCard` in `.rubberDrag()`. Check `incompatibleWith` in `manifest.json`.
- **Zero `UIScreen.main` Dependencies**: Never read `UIScreen.main` inside `Sources/`. Derive dimensions from container geometry for OS 27 resizable iPhone / iPhone Duo / Split View / macOS windows (enforced by `scripts/check-docs-drift.py`).
- **Unified Policy & `appearsActive`**: Attach `.elasticMotionPolicy(intensity: .standard)` (or `.elasticWindowActiveAware()`) on root views so `MotionFeedbackPolicy` tracks `@Environment(\.appearsActive)`, Reduce Motion, Low Power Mode, and thermal state.
- **Cross-Platform Safety**: Guard `UIKit` APIs with `#if canImport(UIKit)` and provide `#elseif canImport(AppKit)` or pure SwiftUI fallbacks. Route all haptics through `ElasticHapticEngine.shared`.
- **Swift 6 Strict Concurrency**: Keep all `ElasticMotionCore` and `ElasticTheme` token types `Sendable`. Capture `@Environment` values into local `let` bindings before entering `@Sendable` closures.
- **No Emojis & ASCII Filenames Only**: Zero emojis across code, comments, and docs; ASCII-only paths with no spaces.

## 4. Verification Commands

```bash
# Build all 6 SwiftPM modules (Core, Foundation, UI, FX, TextFlow, Umbrella)
swift build --disable-sandbox

# Run docs, links, public symbol, UIScreen.main, metadata header, and manifest checks
python3 scripts/check-docs-drift.py

# Verify hybrid eject CLI catalog
python3 scripts/elastic-eject.py list

# Run unit tests (requires full Xcode / Swift Testing toolchain)
swift test
```
