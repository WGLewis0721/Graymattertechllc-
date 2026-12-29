import Foundation
import SwiftData
import YearOSCore

/// One calendar year's operating system. Every other record belongs to a
/// plan, so 2027 can be archived and 2028 started without losing history.
@Model
final class YearPlan {
    var id: UUID = UUID()
    var year: Int = 2027
    var title: String = ""
    var statusRaw: String = "draft"

    // Define
    var identityStatement: String = ""
    var leavingBehind: String = ""
    var spiritualGoal: String = ""
    var mentalGoal: String = ""
    var physicalGoal: String = ""
    var emotionalGoal: String = ""
    var careerGoals: String = ""
    var revenueTarget: Decimal? = nil
    var routineHealth: String = ""
    var routineFitness: String = ""
    var routineNutrition: String = ""
    var routineSleep: String = ""

    // Onboarding
    var onboardingCompletedAt: Date? = nil
    var onboardingStep: Int = 0

    // Settings
    /// Optional per-plan accent hex that overrides the theme's accent.
    var themeAccent: String = ""
    var isDemo: Bool = false
    /// Monthly income growth rate, in percent, for the funding strategy.
    var monthlyGrowthPercent: Decimal = 0
    var currencyCode: String = "USD"

    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \Goal.plan) var goals: [Goal]? = []
    @Relationship(deleteRule: .cascade, inverse: \Objective.plan) var objectives: [Objective]? = []
    @Relationship(deleteRule: .cascade, inverse: \WeeklyPriority.plan) var priorities: [WeeklyPriority]? = []
    @Relationship(deleteRule: .cascade, inverse: \DailyAction.plan) var actions: [DailyAction]? = []
    @Relationship(deleteRule: .cascade, inverse: \BudgetItem.plan) var budgetItems: [BudgetItem]? = []
    @Relationship(deleteRule: .cascade, inverse: \FundingSource.plan) var fundingSources: [FundingSource]? = []
    @Relationship(deleteRule: .cascade, inverse: \Review.plan) var reviews: [Review]? = []
    @Relationship(deleteRule: .cascade, inverse: \DailyNote.plan) var dailyNotes: [DailyNote]? = []
    @Relationship(deleteRule: .cascade, inverse: \PromptAnswer.plan) var promptAnswers: [PromptAnswer]? = []
    @Relationship(deleteRule: .cascade, inverse: \Attachment.plan) var attachments: [Attachment]? = []

    init(year: Int, title: String? = nil, id: UUID = UUID()) {
        self.id = id
        self.year = year
        self.title = title ?? Brand.defaultPlanTitle(year: year)
        self.statusRaw = PlanStatus.draft.rawValue
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var status: PlanStatus {
        get { PlanStatus(rawValue: statusRaw) ?? .draft }
        set { statusRaw = newValue.rawValue }
    }

    var isOnboarded: Bool { onboardingCompletedAt != nil }

    func touch() { updatedAt = .nowMillis }

    // MARK: Sorted views of relationships

    var allGoals: [Goal] { (goals ?? []).sorted(by: Goal.ordering) }

    /// The five biggest accomplishments, stored as headline annual goals.
    var headlineGoals: [Goal] {
        allGoals.filter { $0.isHeadline && $0.horizon == .annual }
    }

    var annualGoals: [Goal] { allGoals.filter { $0.horizon == .annual } }

    func goals(horizon: GoalHorizon, area: LifeArea? = nil) -> [Goal] {
        allGoals.filter { $0.horizon == horizon && (area == nil || $0.area == area) }
    }

    func goal(sourceKey: String) -> Goal? {
        (goals ?? []).first { $0.sourceKey == sourceKey }
    }

    var sortedObjectives: [Objective] {
        (objectives ?? []).sorted { ($0.month, $0.sortOrder, $0.createdAt) < ($1.month, $1.sortOrder, $1.createdAt) }
    }

    func objectives(month: Int) -> [Objective] {
        sortedObjectives.filter { $0.month == month }
    }

    var liveActions: [DailyAction] { (actions ?? []).filter { $0.deletedAt == nil } }

    var trashedActions: [DailyAction] {
        (actions ?? []).filter { $0.deletedAt != nil }.sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    var sortedBudgetItems: [BudgetItem] {
        (budgetItems ?? []).sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
    }

    var sortedFundingSources: [FundingSource] {
        (fundingSources ?? []).sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
    }

    var sortedReviews: [Review] {
        (reviews ?? []).sorted { $0.periodStart > $1.periodStart }
    }

    func answer(for key: String) -> PromptAnswer? {
        (promptAnswers ?? []).first { $0.questionKey == key }
    }

    var identityPhoto: Attachment? {
        (attachments ?? []).first { $0.kind == "identityPhoto" }
    }

    var budgetLines: [BudgetLine] { sortedBudgetItems.map(\.line) }

    var fundingLines: [FundingLine] { sortedFundingSources.map(\.line) }

    /// The plan's text answers as an `OnboardingAnswers` value.
    var answers: OnboardingAnswers {
        var a = OnboardingAnswers()
        a.identity = identityStatement
        let headline = headlineGoals
        for i in 0..<5 {
            a.fiveBiggest[i] = answer(for: AnswerKey.biggest(i + 1))?.answerText
                ?? (i < headline.count ? headline[i].title : "")
        }
        a.spiritual = spiritualGoal
        a.mental = mentalGoal
        a.physical = physicalGoal
        a.emotional = emotionalGoal
        a.leavingBehind = leavingBehind
        a.health = routineHealth
        a.fitness = routineFitness
        a.nutrition = routineNutrition
        a.sleep = routineSleep
        a.careerGoals = careerGoals
        a.revenueTarget = revenueTarget
        for key in AnswerKey.extraKeys {
            if let text = answer(for: key)?.answerText { a.extra[key] = text }
        }
        return a
    }

    var displayTitle: String {
        isDemo ? "\(title) (demo)" : title
    }
}
