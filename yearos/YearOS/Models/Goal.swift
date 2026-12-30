import Foundation
import SwiftData
import YearOSCore

/// An annual, quarterly or monthly goal. Annual goals can have quarterly
/// children, and quarterly goals monthly children.
@Model
final class Goal {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var title: String = ""
    var detail: String = ""
    var lifeAreaRaw: String = "being"
    var horizonRaw: String = "annual"
    var year: Int = 2027
    var quarter: Int? = nil
    var month: Int? = nil
    var targetMetric: String = ""
    var targetValue: Double? = nil
    var currentValue: Double = 0
    var unit: String = ""
    var deadline: Date? = nil
    var statusRaw: String = "notStarted"
    var isHeadline: Bool = false
    var sortOrder: Int = 0
    var notes: String = ""
    /// The onboarding answer this goal came from, e.g. `fiveBiggest.2`.
    var sourceKey: String? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    var parentGoal: Goal?
    @Relationship(deleteRule: .nullify, inverse: \Goal.parentGoal) var childGoals: [Goal]? = []
    @Relationship(deleteRule: .cascade, inverse: \GoalProgressEntry.goal) var progressEntries: [GoalProgressEntry]? = []
    @Relationship(deleteRule: .nullify, inverse: \Objective.goal) var objectives: [Objective]? = []
    @Relationship(deleteRule: .nullify, inverse: \WeeklyPriority.linkedGoal) var priorities: [WeeklyPriority]? = []
    @Relationship(deleteRule: .nullify, inverse: \DailyAction.linkedGoal) var actions: [DailyAction]? = []
    @Relationship(deleteRule: .nullify, inverse: \FundingSource.linkedGoal) var fundingSources: [FundingSource]? = []

    init(title: String, area: LifeArea, horizon: GoalHorizon, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.title = title
        self.lifeAreaRaw = area.rawValue
        self.horizonRaw = horizon.rawValue
        self.year = plan.year
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var area: LifeArea {
        get { LifeArea(rawValue: lifeAreaRaw) ?? .being }
        set { lifeAreaRaw = newValue.rawValue }
    }

    var horizon: GoalHorizon {
        get { GoalHorizon(rawValue: horizonRaw) ?? .annual }
        set { horizonRaw = newValue.rawValue }
    }

    var status: GoalStatus {
        get { GoalStatus(rawValue: statusRaw) ?? .notStarted }
        set { statusRaw = newValue.rawValue }
    }

    var sortedChildren: [Goal] { (childGoals ?? []).sorted(by: Goal.ordering) }

    var sortedProgress: [GoalProgressEntry] {
        (progressEntries ?? []).sorted { $0.recordedAt < $1.recordedAt }
    }

    /// 0...1, from the metric, the children or the status.
    var progress: Double {
        let children = sortedChildren
        return GoalProgressMath.fraction(
            currentValue: currentValue,
            targetValue: targetValue,
            status: status,
            childFractions: children.isEmpty ? [] : children.map(\.progress)
        )
    }

    var hasMetric: Bool { (targetValue ?? 0) > 0 }

    var periodLabel: String {
        switch horizon {
        case .annual: return "\(year)"
        case .quarterly: return "Q\(quarter ?? 1) \(year)"
        case .monthly: return "\(PlanCalendar.monthName(month ?? 1, short: true)) \(year)"
        }
    }

    func touch() { updatedAt = .nowMillis }

    static func ordering(_ a: Goal, _ b: Goal) -> Bool {
        if a.sortOrder != b.sortOrder { return a.sortOrder < b.sortOrder }
        return a.createdAt < b.createdAt
    }
}

/// One recorded value of a goal's metric, kept as history.
@Model
final class GoalProgressEntry {
    var id: UUID = UUID()
    var value: Double = 0
    var note: String = ""
    var recordedAt: Date = Date()
    var goal: Goal?

    init(value: Double, note: String = "", recordedAt: Date = .nowMillis, id: UUID = UUID()) {
        self.id = id
        self.value = value
        self.note = note
        self.recordedAt = recordedAt
    }
}
