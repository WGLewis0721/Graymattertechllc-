import Foundation

public enum PlanStatus: String, CaseIterable, Codable, Sendable {
    case draft, active, archived

    public var displayName: String {
        switch self {
        case .draft: "Draft"
        case .active: "Active"
        case .archived: "Archived"
        }
    }
}

public enum GoalHorizon: String, CaseIterable, Codable, Sendable {
    case annual, quarterly, monthly

    public var displayName: String {
        switch self {
        case .annual: "Annual"
        case .quarterly: "Quarterly"
        case .monthly: "Monthly"
        }
    }
}

/// Status shared by goals, objectives and weekly priorities.
public enum GoalStatus: String, CaseIterable, Codable, Sendable {
    case notStarted, inProgress, done, dropped

    public var displayName: String {
        switch self {
        case .notStarted: "Not started"
        case .inProgress: "In progress"
        case .done: "Done"
        case .dropped: "Dropped"
        }
    }

    public var symbol: String {
        switch self {
        case .notStarted: "square"
        case .inProgress: "square.lefthalf.filled"
        case .done: "checkmark.square.fill"
        case .dropped: "xmark.square"
        }
    }

    /// The next status when the user clicks a status control.
    public var toggled: GoalStatus {
        self == .done ? .notStarted : .done
    }
}

public enum ActionStatus: String, CaseIterable, Codable, Sendable {
    case pending, done, skipped, moved

    public var displayName: String {
        switch self {
        case .pending: "To do"
        case .done: "Done"
        case .skipped: "Skipped"
        case .moved: "Moved"
        }
    }

    /// Whether the action still counts toward the day's plan.
    /// A moved action lives on its new day, so it leaves this day's count.
    public var countsTowardPlan: Bool { self != .moved }
}

public enum ReviewKind: String, CaseIterable, Codable, Sendable {
    case weekly, monthly, quarterly, annual

    public var displayName: String {
        switch self {
        case .weekly: "Weekly"
        case .monthly: "Monthly"
        case .quarterly: "Quarterly"
        case .annual: "Annual"
        }
    }

    public var symbol: String {
        switch self {
        case .weekly: "calendar.badge.clock"
        case .monthly: "calendar"
        case .quarterly: "square.grid.2x2"
        case .annual: "star.circle"
        }
    }
}
