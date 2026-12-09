import ElasticMotion
import Foundation

public enum ShowcaseTab: Int, CaseIterable, Sendable {
    case home = 0
    case lab = 1
    case settings = 2

    public var title: String {
        switch self {
        case .home:
            return "Workspace"
        case .lab:
            return "Motion Lab"
        case .settings:
            return "Settings"
        }
    }
}

public enum ShowcaseThemePreset: String, CaseIterable, Identifiable, Sendable {
    case system = "System"
    case pastel = "Pastel"

    public var id: String { rawValue }

    public var elasticTheme: ElasticMotionTheme {
        switch self {
        case .system:
            return .system
        case .pastel:
            return .pastel
        }
    }

    public var subtitle: String {
        switch self {
        case .system:
            return "Native iOS semantic colors and materials"
        case .pastel:
            return "Soft showcase palette for motion studies"
        }
    }
}

public enum MemoCategory: String, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case design = "Design"
    case engineering = "Engineering"
    case meetings = "Meetings"

    public var id: String { rawValue }

    public static var segmentTitles: [String] {
        allCases.map(\.rawValue)
    }
}

public enum MemoQuickFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All Items"
    case pinned = "Pinned"
    case reminders = "With Reminder"
    case liked = "Liked"

    public var id: String { rawValue }

    public var symbolName: String {
        switch self {
        case .all:
            return "tray.full"
        case .pinned:
            return "pin"
        case .reminders:
            return "bell"
        case .liked:
            return "heart"
        }
    }
}

public struct MemoItem: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var body: String
    public var category: MemoCategory
    public var tag: String
    public var updatedAtLabel: String
    public var reminderLabel: String?
    public var isLiked: Bool
    public var likeCount: Int
    public var isPinned: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        body: String,
        category: MemoCategory,
        tag: String,
        updatedAtLabel: String,
        reminderLabel: String? = nil,
        isLiked: Bool = false,
        likeCount: Int = 0,
        isPinned: Bool = false
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.category = category
        self.tag = tag
        self.updatedAtLabel = updatedAtLabel
        self.reminderLabel = reminderLabel
        self.isLiked = isLiked
        self.likeCount = likeCount
        self.isPinned = isPinned
    }

    public static let samples: [MemoItem] = [
        MemoItem(
            title: "Spring Physics Calibration",
            body: "Align response and dampingFraction across sheet presentation, segmented tabs, and rubber card release curves.",
            category: .design,
            tag: "Motion Spec",
            updatedAtLabel: "10m ago",
            reminderLabel: "Tomorrow 10:00",
            isLiked: true,
            likeCount: 14,
            isPinned: true
        ),
        MemoItem(
            title: "Swift 6 Strict Concurrency Audit",
            body: "Verify Sendable conformance for token detectors, isolate UI state machines on MainActor, and eliminate data races.",
            category: .engineering,
            tag: "Architecture",
            updatedAtLabel: "1h ago",
            reminderLabel: "Thu 14:30",
            isLiked: false,
            likeCount: 9,
            isPinned: true
        ),
        MemoItem(
            title: "Design System Handoff Sync",
            body: "Review System vs. Pastel theme tokens with product designers and confirm dynamic color contrast in Dark Mode.",
            category: .meetings,
            tag: "Design Ops",
            updatedAtLabel: "Today 11:20",
            reminderLabel: "Fri 16:00",
            isLiked: false,
            likeCount: 6,
            isPinned: false
        ),
        MemoItem(
            title: "Reduce Motion Fallback Checklist",
            body: "Ensure all spring transitions degrade gracefully to opacity fades when accessibilityReduceMotion is enabled.",
            category: .design,
            tag: "Accessibility",
            updatedAtLabel: "Yesterday",
            reminderLabel: nil,
            isLiked: true,
            likeCount: 19,
            isPinned: false
        ),
        MemoItem(
            title: "IME Composition Guard Verification",
            body: "Confirm Japanese and Chinese marked text sessions do not prematurely trigger token flight overlays before commit.",
            category: .engineering,
            tag: "Text Input",
            updatedAtLabel: "2d ago",
            reminderLabel: nil,
            isLiked: false,
            likeCount: 11,
            isPinned: false
        ),
        MemoItem(
            title: "Release Readiness Review",
            body: "Finalize SwiftPM manifest, verify iOS 17.0 deployment compatibility, and run full UI test suite on simulator.",
            category: .meetings,
            tag: "Release",
            updatedAtLabel: "3d ago",
            reminderLabel: "Mon 09:30",
            isLiked: false,
            likeCount: 5,
            isPinned: false
        )
    ]
}
