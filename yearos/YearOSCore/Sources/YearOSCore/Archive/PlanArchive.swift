import Foundation

/// A Decimal that is written to JSON as a string, so money never passes
/// through a floating-point number. Reading also accepts a plain number.
public struct Money: Codable, Hashable, Sendable, ExpressibleByIntegerLiteral {
    public var value: Decimal

    public init(_ value: Decimal) { self.value = value }
    public init(integerLiteral value: Int) { self.value = Decimal(value) }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            guard let parsed = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "\"\(text)\" is not an amount")
            }
            value = parsed
        } else if let int = try? container.decode(Int.self) {
            value = Decimal(int)
        } else {
            let double = try container.decode(Double.self)
            value = Decimal(string: String(double), locale: Locale(identifier: "en_US_POSIX")) ?? Decimal(double)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(NSDecimalNumber(decimal: value).stringValue)
    }
}

/// The full graph of one year plan, as exported to and imported from JSON.
/// Records reference each other by UUID. See `README.md` → Data schema.
public struct PlanArchive: Codable, Sendable, Hashable {
    public static let currentSchemaVersion = 1
    public static let format = "yearos.plan"

    public var format: String
    public var schemaVersion: Int
    public var exportedAt: Date
    public var appName: String
    public var plan: PlanRecord
    public var goals: [GoalRecord]
    public var goalProgress: [GoalProgressRecord]
    public var objectives: [ObjectiveRecord]
    public var priorities: [PriorityRecord]
    public var actions: [ActionRecord]
    public var budgetItems: [BudgetItemRecord]
    public var fundingSources: [FundingSourceRecord]
    public var reviews: [ReviewRecord]
    public var dailyNotes: [DailyNoteRecord]
    public var promptAnswers: [PromptAnswerRecord]
    public var attachments: [AttachmentRecord]

    public init(
        exportedAt: Date = .nowMillis, plan: PlanRecord, goals: [GoalRecord] = [], goalProgress: [GoalProgressRecord] = [],
        objectives: [ObjectiveRecord] = [], priorities: [PriorityRecord] = [], actions: [ActionRecord] = [],
        budgetItems: [BudgetItemRecord] = [], fundingSources: [FundingSourceRecord] = [], reviews: [ReviewRecord] = [],
        dailyNotes: [DailyNoteRecord] = [], promptAnswers: [PromptAnswerRecord] = [], attachments: [AttachmentRecord] = []
    ) {
        format = PlanArchive.format
        schemaVersion = PlanArchive.currentSchemaVersion
        self.exportedAt = exportedAt
        appName = Brand.appName
        self.plan = plan
        self.goals = goals
        self.goalProgress = goalProgress
        self.objectives = objectives
        self.priorities = priorities
        self.actions = actions
        self.budgetItems = budgetItems
        self.fundingSources = fundingSources
        self.reviews = reviews
        self.dailyNotes = dailyNotes
        self.promptAnswers = promptAnswers
        self.attachments = attachments
    }

    /// Sorts every collection by id so two archives of the same data compare equal.
    public func canonicalized() -> PlanArchive {
        var copy = self
        copy.goals.sort { $0.id.uuidString < $1.id.uuidString }
        copy.goalProgress.sort { $0.id.uuidString < $1.id.uuidString }
        copy.objectives.sort { $0.id.uuidString < $1.id.uuidString }
        copy.priorities.sort { $0.id.uuidString < $1.id.uuidString }
        copy.actions.sort { $0.id.uuidString < $1.id.uuidString }
        copy.budgetItems.sort { $0.id.uuidString < $1.id.uuidString }
        copy.fundingSources.sort { $0.id.uuidString < $1.id.uuidString }
        copy.reviews.sort { $0.id.uuidString < $1.id.uuidString }
        copy.dailyNotes.sort { $0.id.uuidString < $1.id.uuidString }
        copy.promptAnswers.sort { $0.id.uuidString < $1.id.uuidString }
        copy.attachments.sort { $0.id.uuidString < $1.id.uuidString }
        return copy
    }
}

public struct PlanRecord: Codable, Sendable, Hashable {
    public var id: UUID
    public var year: Int
    public var title: String
    public var status: PlanStatus
    public var identityStatement: String
    public var leavingBehind: String
    public var spiritualGoal: String
    public var mentalGoal: String
    public var physicalGoal: String
    public var emotionalGoal: String
    public var careerGoals: String
    public var revenueTarget: Money?
    public var routineHealth: String
    public var routineFitness: String
    public var routineNutrition: String
    public var routineSleep: String
    public var onboardingCompletedAt: Date?
    public var onboardingStep: Int
    public var themeAccent: String
    public var isDemo: Bool
    public var monthlyGrowthPercent: Money
    public var currencyCode: String
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(), year: Int, title: String, status: PlanStatus = .active, identityStatement: String = "",
        leavingBehind: String = "", spiritualGoal: String = "", mentalGoal: String = "", physicalGoal: String = "",
        emotionalGoal: String = "", careerGoals: String = "", revenueTarget: Money? = nil, routineHealth: String = "",
        routineFitness: String = "", routineNutrition: String = "", routineSleep: String = "",
        onboardingCompletedAt: Date? = nil, onboardingStep: Int = 0, themeAccent: String = "", isDemo: Bool = false,
        monthlyGrowthPercent: Money = 0, currencyCode: String = "USD", createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis
    ) {
        self.id = id
        self.year = year
        self.title = title
        self.status = status
        self.identityStatement = identityStatement
        self.leavingBehind = leavingBehind
        self.spiritualGoal = spiritualGoal
        self.mentalGoal = mentalGoal
        self.physicalGoal = physicalGoal
        self.emotionalGoal = emotionalGoal
        self.careerGoals = careerGoals
        self.revenueTarget = revenueTarget
        self.routineHealth = routineHealth
        self.routineFitness = routineFitness
        self.routineNutrition = routineNutrition
        self.routineSleep = routineSleep
        self.onboardingCompletedAt = onboardingCompletedAt
        self.onboardingStep = onboardingStep
        self.themeAccent = themeAccent
        self.isDemo = isDemo
        self.monthlyGrowthPercent = monthlyGrowthPercent
        self.currencyCode = currencyCode
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct GoalRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var area: LifeArea
    public var horizon: GoalHorizon
    public var year: Int
    public var quarter: Int?
    public var month: Int?
    public var parentID: UUID?
    public var targetMetric: String
    public var targetValue: Double?
    public var currentValue: Double
    public var unit: String
    public var deadline: Date?
    public var status: GoalStatus
    public var isHeadline: Bool
    public var sortOrder: Int
    public var notes: String
    public var sourceKey: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(), title: String, detail: String = "", area: LifeArea, horizon: GoalHorizon = .annual,
        year: Int, quarter: Int? = nil, month: Int? = nil, parentID: UUID? = nil, targetMetric: String = "",
        targetValue: Double? = nil, currentValue: Double = 0, unit: String = "", deadline: Date? = nil,
        status: GoalStatus = .notStarted, isHeadline: Bool = false, sortOrder: Int = 0, notes: String = "",
        sourceKey: String? = nil, createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.area = area
        self.horizon = horizon
        self.year = year
        self.quarter = quarter
        self.month = month
        self.parentID = parentID
        self.targetMetric = targetMetric
        self.targetValue = targetValue
        self.currentValue = currentValue
        self.unit = unit
        self.deadline = deadline
        self.status = status
        self.isHeadline = isHeadline
        self.sortOrder = sortOrder
        self.notes = notes
        self.sourceKey = sourceKey
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct GoalProgressRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var goalID: UUID
    public var value: Double
    public var note: String
    public var recordedAt: Date

    public init(id: UUID = UUID(), goalID: UUID, value: Double, note: String = "", recordedAt: Date = .nowMillis) {
        self.id = id
        self.goalID = goalID
        self.value = value
        self.note = note
        self.recordedAt = recordedAt
    }
}

public struct ObjectiveRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var month: Int
    public var year: Int
    public var status: GoalStatus
    public var area: LifeArea?
    public var goalID: UUID?
    public var sortOrder: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), title: String, detail: String = "", month: Int, year: Int,
                status: GoalStatus = .notStarted, area: LifeArea? = nil, goalID: UUID? = nil, sortOrder: Int = 0,
                createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.title = title
        self.detail = detail
        self.month = month
        self.year = year
        self.status = status
        self.area = area
        self.goalID = goalID
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct PriorityRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var isoYear: Int
    public var weekNumber: Int
    public var weekStartDate: Date
    public var area: LifeArea
    public var status: GoalStatus
    public var goalID: UUID?
    public var sortOrder: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), title: String, detail: String = "", isoYear: Int, weekNumber: Int,
                weekStartDate: Date, area: LifeArea, status: GoalStatus = .notStarted, goalID: UUID? = nil,
                sortOrder: Int = 0, createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.title = title
        self.detail = detail
        self.isoYear = isoYear
        self.weekNumber = weekNumber
        self.weekStartDate = weekStartDate
        self.area = area
        self.status = status
        self.goalID = goalID
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct ActionRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var date: Date
    public var area: LifeArea
    public var priorityID: UUID?
    public var goalID: UUID?
    public var estimatedMinutes: Int?
    public var scheduledTime: Date?
    public var status: ActionStatus
    public var completedAt: Date?
    public var sortOrder: Int
    /// `RecurrenceRule.storageString`, set on the series' template action.
    public var recurrence: String?
    /// The template action an instance was generated from.
    public var seriesID: UUID?
    public var deletedAt: Date?
    public var calendarEventID: String?
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), title: String, detail: String = "", date: Date, area: LifeArea,
                priorityID: UUID? = nil, goalID: UUID? = nil, estimatedMinutes: Int? = nil, scheduledTime: Date? = nil,
                status: ActionStatus = .pending, completedAt: Date? = nil, sortOrder: Int = 0, recurrence: String? = nil,
                seriesID: UUID? = nil, deletedAt: Date? = nil, calendarEventID: String? = nil,
                createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.title = title
        self.detail = detail
        self.date = date
        self.area = area
        self.priorityID = priorityID
        self.goalID = goalID
        self.estimatedMinutes = estimatedMinutes
        self.scheduledTime = scheduledTime
        self.status = status
        self.completedAt = completedAt
        self.sortOrder = sortOrder
        self.recurrence = recurrence
        self.seriesID = seriesID
        self.deletedAt = deletedAt
        self.calendarEventID = calendarEventID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct BudgetItemRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var category: BudgetCategory
    public var kind: BudgetKind
    public var monthlyAmount: Money
    public var startMonth: Int
    public var endMonth: Int
    public var notes: String
    public var isDreamLife: Bool
    public var sortOrder: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), name: String, category: BudgetCategory, kind: BudgetKind = .expense,
                monthlyAmount: Money = 0, startMonth: Int = 1, endMonth: Int = 12, notes: String = "",
                isDreamLife: Bool = true, sortOrder: Int = 0, createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.name = name
        self.category = category
        self.kind = kind
        self.monthlyAmount = monthlyAmount
        self.startMonth = startMonth
        self.endMonth = endMonth
        self.notes = notes
        self.isDreamLife = isDreamLife
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct FundingSourceRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: FundingKind
    public var currentMonthly: Money
    public var targetMonthly: Money
    public var growthNotes: String
    public var goalID: UUID?
    public var sortOrder: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), name: String, kind: FundingKind = .salary, currentMonthly: Money = 0,
                targetMonthly: Money = 0, growthNotes: String = "", goalID: UUID? = nil, sortOrder: Int = 0,
                createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.name = name
        self.kind = kind
        self.currentMonthly = currentMonthly
        self.targetMonthly = targetMonthly
        self.growthNotes = growthNotes
        self.goalID = goalID
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct ReviewRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var kind: ReviewKind
    public var periodStart: Date
    public var periodEnd: Date
    public var wins: String
    public var lessons: String
    public var adjustments: String
    public var energyScore: Int?
    public var summary: String
    public var identityReflection: String
    public var leavingBehindChecked: [String]
    /// Annual review: score 1...10 per headline goal, keyed by goal UUID string.
    public var headlineScores: [String: Int]
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), kind: ReviewKind, periodStart: Date, periodEnd: Date, wins: String = "",
                lessons: String = "", adjustments: String = "", energyScore: Int? = nil, summary: String = "",
                identityReflection: String = "", leavingBehindChecked: [String] = [], headlineScores: [String: Int] = [:],
                createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.kind = kind
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.wins = wins
        self.lessons = lessons
        self.adjustments = adjustments
        self.energyScore = energyScore
        self.summary = summary
        self.identityReflection = identityReflection
        self.leavingBehindChecked = leavingBehindChecked
        self.headlineScores = headlineScores
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct DailyNoteRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var date: Date
    public var wins: String
    public var lesson: String
    public var tomorrowTopAction: String
    public var reviewID: UUID?
    public var createdAt: Date
    public var updatedAt: Date

    public init(id: UUID = UUID(), date: Date, wins: String = "", lesson: String = "", tomorrowTopAction: String = "",
                reviewID: UUID? = nil, createdAt: Date = .nowMillis, updatedAt: Date = .nowMillis) {
        self.id = id
        self.date = date
        self.wins = wins
        self.lesson = lesson
        self.tomorrowTopAction = tomorrowTopAction
        self.reviewID = reviewID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct PromptAnswerRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var questionKey: String
    public var questionText: String
    public var answerText: String
    public var answeredAt: Date

    public init(id: UUID = UUID(), questionKey: String, questionText: String, answerText: String, answeredAt: Date = .nowMillis) {
        self.id = id
        self.questionKey = questionKey
        self.questionText = questionText
        self.answerText = answerText
        self.answeredAt = answeredAt
    }
}

public struct AttachmentRecord: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var kind: String
    public var relativePath: String
    public var originalFilename: String
    public var createdAt: Date
    /// The file's bytes, base64-encoded, so a JSON export is self-contained.
    public var dataBase64: String?

    public init(id: UUID = UUID(), kind: String = "identityPhoto", relativePath: String, originalFilename: String,
                createdAt: Date = .nowMillis, dataBase64: String? = nil) {
        self.id = id
        self.kind = kind
        self.relativePath = relativePath
        self.originalFilename = originalFilename
        self.createdAt = createdAt
        self.dataBase64 = dataBase64
    }
}
