import Foundation
import SwiftData
import YearOSCore

/// One budget row. Money is `Decimal`, never `Double`.
@Model
final class BudgetItem {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var name: String = ""
    var categoryRaw: String = "other"
    var kindRaw: String = "expense"
    var monthlyAmount: Decimal = 0
    var startMonth: Int = 1
    var endMonth: Int = 12
    var notes: String = ""
    /// True when the row prices the dream life rather than life today.
    var isDreamLife: Bool = true
    var sortOrder: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?

    init(name: String, category: BudgetCategory, kind: BudgetKind = .expense, monthlyAmount: Decimal = 0,
         isDreamLife: Bool = true, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.name = name
        self.categoryRaw = category.rawValue
        self.kindRaw = kind.rawValue
        self.monthlyAmount = monthlyAmount
        self.isDreamLife = isDreamLife
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var category: BudgetCategory {
        get { BudgetCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var kind: BudgetKind {
        get { BudgetKind(rawValue: kindRaw) ?? .expense }
        set { kindRaw = newValue.rawValue }
    }

    var line: BudgetLine {
        BudgetLine(id: id, name: name, category: category, kind: kind, monthlyAmount: monthlyAmount,
                   startMonth: startMonth, endMonth: endMonth, isDreamLife: isDreamLife)
    }

    /// Computed from the monthly amount and active months; never stored.
    var annualAmount: Decimal { line.annualAmount }

    func touch() { updatedAt = .nowMillis }
}

/// Where the money for the dream life comes from.
@Model
final class FundingSource {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var name: String = ""
    var kindRaw: String = "salary"
    var currentMonthly: Decimal = 0
    var targetMonthly: Decimal = 0
    var growthNotes: String = ""
    var sortOrder: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    var linkedGoal: Goal?

    init(name: String, kind: FundingKind, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.name = name
        self.kindRaw = kind.rawValue
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var kind: FundingKind {
        get { FundingKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }

    var line: FundingLine {
        FundingLine(id: id, name: name, kind: kind, currentMonthly: currentMonthly, targetMonthly: targetMonthly)
    }

    func touch() { updatedAt = .nowMillis }
}

/// A weekly, monthly, quarterly or annual review.
@Model
final class Review {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var kindRaw: String = "weekly"
    var periodStart: Date = Date()
    var periodEnd: Date = Date()
    var wins: String = ""
    var lessons: String = ""
    var adjustments: String = ""
    var energyScore: Int? = nil
    var summary: String = ""
    var identityReflection: String = ""
    var leavingBehindChecked: [String] = []
    /// Annual review: a 1–10 score per headline goal, keyed by goal id.
    var headlineScores: [String: Int] = [:]
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    @Relationship(deleteRule: .nullify, inverse: \DailyNote.review) var dailyNotes: [DailyNote]? = []

    init(kind: ReviewKind, periodStart: Date, periodEnd: Date, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.kindRaw = kind.rawValue
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var kind: ReviewKind {
        get { ReviewKind(rawValue: kindRaw) ?? .weekly }
        set { kindRaw = newValue.rawValue }
    }

    var sortedNotes: [DailyNote] { (dailyNotes ?? []).sorted { $0.date < $1.date } }

    func touch() { updatedAt = .nowMillis }
}

/// The end-of-day check-in, attached to that week's review.
@Model
final class DailyNote {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var date: Date = Date()
    var wins: String = ""
    var lesson: String = ""
    var tomorrowTopAction: String = ""
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    var review: Review?

    init(date: Date, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.date = date
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    func touch() { updatedAt = .nowMillis }
}

/// An onboarding answer, stored verbatim with the question it answered.
@Model
final class PromptAnswer {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var questionKey: String = ""
    var questionText: String = ""
    var answerText: String = ""
    var answeredAt: Date = Date()

    var plan: YearPlan?

    init(questionKey: String, questionText: String, answerText: String, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.questionKey = questionKey
        self.questionText = questionText
        self.answerText = answerText
        self.answeredAt = .nowMillis
    }
}

/// A file the user added, such as a photo on the Define page. The file
/// lives in the app's container; only its relative path is stored here.
@Model
final class Attachment {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var kind: String = "identityPhoto"
    var relativePath: String = ""
    var originalFilename: String = ""
    var createdAt: Date = Date()

    var plan: YearPlan?

    init(kind: String, relativePath: String, originalFilename: String, plan: YearPlan, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.kind = kind
        self.relativePath = relativePath
        self.originalFilename = originalFilename
        self.createdAt = .nowMillis
    }
}
