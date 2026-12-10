# AGENTS.md — AI Coding Agent Guide for ElasticMotion

This repository (`ElasticMotion` / `ElasticMotionCore`) is a Swift 6.0+ SwiftUI/Metal/Haptics animation OSS targeting **both iOS 17.0+ and macOS 14.0+**.

## 1. How to Find the Right API Fast

When asked to add or modify an animation in an iOS or macOS app, follow this lookup order before writing custom animation code:

1. **Read `skills/ios-elastic-motion/manifest.json`** (structured JSON with every public symbol, file path, layer, platform support, fallback, keywords, and snippet) or **`llms.txt`** (compact routing table).
2. **Search source headers by keyword**: every source file starts with structured metadata comments:
   ```bash
   grep -rn "@keywords:" Sources/
   grep -rn "@elastic-layer:" Sources/
   ```
3. **Prefer the highest abstraction layer that fits**:
   - **Layer 2 (`Components/`, `Sheets/`, `Detection/`)**: Use when the user wants a complete interactive UI pattern (`ElasticAsyncButton`, `ElasticSwipeActionRow`, `ElasticDetentSlider`, `ElasticRollingNumber`, `ElasticSegmentedBar`, `ElasticRubberCard`, `ElasticArchSheetContainer`, `LiquidCancelHeaderView`, `TokenTrackingTextView`, `DetectionFlightLayer`, `ElasticHeroOverlay`).
   - **Layer 1 (`Modifiers/`, `Animation/`, `Shaders/`, `Haptics/`, `Accessibility/`, `Tokens/`)**: Use when enhancing an existing custom view (`.buttonStyle(.elastic)`, `.elasticPress()`, `.jellyAppear(index:)`, `.rubberDrag()`, `.elasticHoverPull()`, `.elasticErrorShake(trigger:)`, `.elasticJellyRipple(...)`, `Animation.elastic(...)`).
   - **Layer 0 (`Sources/ElasticMotionCore/`)**: Use when building new custom physics, unit-testable kinematics, or non-UI logic (`ElasticSpringSpec`, `MotionIntensity`, `ElasticMath`, `ElasticVelocityFilter`, `ElasticParticleSolver`, `ContinuousSpringState`).

## 2. iOS 17+ & macOS 14+ Cross-Platform Rules

- Both `ElasticMotionCore` and `ElasticMotion` MUST compile cleanly on **both iOS 17.0+ and macOS 14.0+**.
- Never call `UIKit` APIs (`UIColor`, `UITextView`, `UIImpactFeedbackGenerator`, `UIScreen`) without `#if canImport(UIKit)` and an `#elseif canImport(AppKit)` or SwiftUI fallback.
- For haptics, ALWAYS route through `ElasticHapticEngine.shared` (handles `CoreHaptics` on iOS, `NSHapticFeedbackManager` on macOS, and safe no-op on Simulators / unsupported hardware).
- For Metal shaders (`ElasticShaders.metal`), ALWAYS guard calls with `ElasticShaders.isAvailable` and `MotionFeedbackPolicy.resolved(...)` so CLI SwiftPM builds and Reduce Motion users never crash or glitch.
- For macOS pointer ergonomics, prefer adding `.elasticHoverPull()` on interactive cards/buttons where appropriate.

## 2.5 OS 27 (iOS 27 / iPadOS 27 / macOS 27) & Resizable Window Rules

- **Zero `UIScreen.main` Dependencies**: Never read `UIScreen.main` inside `Sources/ElasticMotion/`. Always derive dimensions and dismiss thresholds from container geometry (`GeometryReader`) so resizable iPhone, iPhone Duo, iPad Split View, and macOS windows scale cleanly. Enforced by `scripts/check-docs-drift.py`.
- **Window Active Awareness (`.elasticWindowActiveAware()` / `appearsActive`)**: Attach `.elasticWindowActiveAware()` on root containers so `MotionFeedbackPolicy.isWindowActive` tracks `@Environment(\.appearsActive)` on iOS 18-27 / macOS 14-27, automatically pausing heavy GPU shaders and dimming decorative effects when a window is inactive.
- **Adaptive Sheet Width (`maxSheetWidth`)**: `ElasticSheetOverlay` and `.elasticArchSheet` default to `maxSheetWidth: 620` and scale dismiss thresholds proportionally to container height.
- **Automatic OS 26+/27+ Liquid Glass**: Prefer `LiquidCancelHeaderView` over custom glass blurs; it adopts native `GlassEffectContainer` and `@Environment(\.appearsActive)` dimming automatically on OS 26+ / OS 27+.

## 3. Mandatory Engineering Guardrails

1. **Swift 6 Strict Concurrency**:
   - All Core value types (`ElasticSpringSpec`, `MotionIntensity`, `SquashStretchResult`, etc.) must remain `Sendable`.
   - Avoid capturing `@MainActor` `@Environment` properties directly inside `@Sendable` closures (capture local `let` copies before closures such as `keyframeAnimator` or `visualEffect`).
2. **Physics vs. Theme Separation**:
   - Never hardcode colors inside `ElasticMotion.swift` or physics specs. Always read `@Environment(\.elasticMotionTheme)`.
3. **Accessibility First**:
   - Every animated modifier/component must read `@Environment(\.accessibilityReduceMotion)` (and `@Environment(\.accessibilityReduceTransparency)` for glass/blur/shader surfaces) and respect `MotionFeedbackPolicy`.
   - Respect `@Environment(\.elasticMotionIntensity)` (`.subtle`, `.standard`, `.expressive`) and `@Environment(\.elasticHapticsEnabled)`.
4. **No Emojis**:
   - Do not put emojis in Swift files, Markdown docs, comments, or commit messages (enforced by CI `lint-no-emoji`).
5. **ASCII Filenames Only**:
   - All tracked file paths must be ASCII with no spaces (enforced by `scripts/check-docs-drift.py`).

## 4. Adding a New Animation / Component

Whenever you add a new public API to `Sources/`:
1. Add the 3-line metadata header at the top of the `.swift` file:
   ```swift
   // @elastic-layer: Layer 1 (or Layer 0 / Layer 2)
   // @platforms: iOS 17+, macOS 14+
   // @keywords: comma, separated, search, terms
   ```
2. Register the new API in `skills/ios-elastic-motion/manifest.json` and `llms.txt`.
3. Add or update unit tests in `Tests/ElasticMotionTests/` for any Layer 0 math/physics logic.
4. Run the verification commands below before finishing.

## 5. Verification Commands

```bash
# Build both ElasticMotionCore and ElasticMotion on macOS
swift build --disable-sandbox

# Run docs, links, public symbol, and manifest.json integrity checks
python3 scripts/check-docs-drift.py

# Run Core unit tests (requires full Xcode / Swift Testing toolchain)
swift test
```
