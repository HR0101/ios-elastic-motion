import SwiftUI

/// Centralized motion tokens and pastel palette for tactile elastic and liquid iOS UI motion.
enum ElasticMotion {
    // MARK: - Asymmetric Spring Presets (Bouncy Open / Snappy Close)
    static let elasticArchOpen = Animation.spring(response: 0.45, dampingFraction: 0.52)
    static let liquidOpen = Animation.spring(response: 0.45, dampingFraction: 0.50)
    static let liquidClose = Animation.spring(response: 0.30, dampingFraction: 0.92)
    static let iconSpin = Animation.spring(response: 0.28, dampingFraction: 0.72)
    static let pillExpand = Animation.spring(response: 0.42, dampingFraction: 0.68)

    // MARK: - Cute Elastic Extension Presets
    static let squishPress = Animation.spring(response: 0.22, dampingFraction: 0.78)
    static let squishRelease = Animation.spring(response: 0.36, dampingFraction: 0.45)
    static let elasticTab = Animation.spring(response: 0.40, dampingFraction: 0.62)
    static let jellyPop = Animation.spring(response: 0.46, dampingFraction: 0.52)
    static let rubberSnap = Animation.spring(response: 0.44, dampingFraction: 0.48)
    static let sparkleBurst = Animation.spring(response: 0.48, dampingFraction: 0.55)
    static let toastOpen = Animation.spring(response: 0.42, dampingFraction: 0.52)
    static let toastClose = Animation.spring(response: 0.28, dampingFraction: 0.92)
    static let microFade = Animation.easeOut(duration: 0.16)

    // MARK: - Color Tokens
    static let sheetTop = Color(red: 0.988, green: 0.914, blue: 0.965)        // #FCE9F6
    static let sheetBottom = Color(red: 0.996, green: 0.953, blue: 0.984)     // #FEF3FB
    static let homeBgTop = Color(red: 0.965, green: 0.925, blue: 0.976)       // #F6ECF9
    static let homeBgBottom = Color(red: 0.992, green: 0.965, blue: 0.988)    // #FDF6FC
    static let accentPurple = Color(red: 0.392, green: 0.275, blue: 0.580)    // #644694
    static let pillPurple = Color(red: 0.404, green: 0.298, blue: 0.690)      // #674CB0
    static let softLavender = Color(red: 0.898, green: 0.863, blue: 0.961)    // #E5DCF5
    static let glassFill = Color(red: 0.957, green: 0.957, blue: 0.965)       // #F4F4F6
    static let destructiveRed = Color(red: 0.627, green: 0.047, blue: 0.102)  // #A00C1A
    static let sendEnabled = Color(red: 0.098, green: 0.090, blue: 0.161)     // #191729
    static let sendDisabled = Color(red: 0.643, green: 0.627, blue: 0.671)    // #A4A0AB
}
