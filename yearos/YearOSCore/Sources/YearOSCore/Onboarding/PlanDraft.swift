import Foundation

/// A complete, editable plan structure produced from onboarding answers by
/// the template generator or by AI. Nothing here touches the database: the
/// app shows it as a preview and writes the items the user keeps.
public struct PlanDraft: Codable, Sendable, Hashable {
    public var headlineGoals: [GoalDraft] = []
    public var areaGoals: [GoalDraft] = []
    public var quarterlyGoals: [GoalDraft] = []
    public var monthlyObjectives: [ObjectiveDraft] = []
    public var weeklyPriorities: [PriorityDraft] = []
    public var dailyActions: [ActionDraft] = []
    public var budgetItems: [BudgetDraft] = []
    public var fundingSources: [FundingDraft] = []
    /// Each pillar's current reality, December target and standard.
    public var pillars: [PillarDraft] = []
    /// The ideal ordinary day.
    public var ordinaryDay = OrdinaryDay()
    /// What has been standing in the way, one item per line.
    public var standing: [String] = []

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case headlineGoals, areaGoals, quarterlyGoals, monthlyObjectives, weeklyPriorities, dailyActions,
             budgetItems, fundingSources, pillars, ordinaryDay, standing
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        headlineGoals = try c.decodeIfPresent([GoalDraft].self, forKey: .headlineGoals) ?? []
        areaGoals = try c.decodeIfPresent([GoalDraft].self, forKey: .areaGoals) ?? []
        quarterlyGoals = try c.decodeIfPresent([GoalDraft].self, forKey: .quarterlyGoals) ?? []
        monthlyObjectives = try c.decodeIfPresent([ObjectiveDraft].self, forKey: .monthlyObjectives) ?? []
        weeklyPriorities = try c.decodeIfPresent([PriorityDraft].self, forKey: .weeklyPriorities) ?? []
        dailyActions = try c.decodeIfPresent([ActionDraft].self, forKey: .dailyActions) ?? []
        budgetItems = try c.decodeIfPresent([BudgetDraft].self, forKey: .budgetItems) ?? []
        fundingSources = try c.decodeIfPresent([FundingDraft].self, forKey: .fundingSources) ?? []
        pillars = try c.decodeIfPresent([PillarDraft].self, forKey: .pillars) ?? []
        ordinaryDay = try c.decodeIfPresent(OrdinaryDay.self, forKey: .ordinaryDay) ?? OrdinaryDay()
        standing = try c.decodeIfPresent([String].self, forKey: .standing) ?? []
    }

    public var allGoals: [GoalDraft] { headlineGoals + areaGoals + quarterlyGoals }

    public var itemCount: Int {
        allGoals.count + monthlyObjectives.count + weeklyPriorities.count + dailyActions.count
            + budgetItems.count + fundingSources.count
    }
}

public struct GoalDraft: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var area: LifeArea
    public var horizon: GoalHorizon
    public var quarter: Int?
    public var month: Int?
    public var parentID: UUID?
    public var targetMetric: String
    public var targetValue: Double?
    public var unit: String
    public var isHeadline: Bool
    public var sourceKey: String?
    public var sortOrder: Int

    public init(
        id: UUID = UUID(), title: String, detail: String = "", area: LifeArea, horizon: GoalHorizon,
        quarter: Int? = nil, month: Int? = nil, parentID: UUID? = nil, targetMetric: String = "",
        targetValue: Double? = nil, unit: String = "", isHeadline: Bool = false, sourceKey: String? = nil,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.area = area
        self.horizon = horizon
        self.quarter = quarter
        self.month = month
        self.parentID = parentID
        self.targetMetric = targetMetric
        self.targetValue = targetValue
        self.unit = unit
        self.isHeadline = isHeadline
        self.sourceKey = sourceKey
        self.sortOrder = sortOrder
    }
}

public struct ObjectiveDraft: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var month: Int
    public var area: LifeArea?
    public var goalID: UUID?
    public var sortOrder: Int

    public init(id: UUID = UUID(), title: String, detail: String = "", month: Int, area: LifeArea? = nil,
                goalID: UUID? = nil, sortOrder: Int = 0) {
        self.id = id
        self.title = title
        self.detail = detail
        self.month = month
        self.area = area
        self.goalID = goalID
        self.sortOrder = sortOrder
    }
}

public struct PriorityDraft: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var detail: String
    public var area: LifeArea
    public var goalID: UUID?
    public var weekStart: Date
    public var sortOrder: Int

    public init(id: UUID = UUID(), title: String, detail: String = "", area: LifeArea, goalID: UUID? = nil,
                weekStart: Date, sortOrder: Int = 0) {
        self.id = id
        self.title = title
        self.detail = detail
        self.area = area
        self.goalID = goalID
        self.weekStart = weekStart
        self.sortOrder = sortOrder
    }
}

public struct ActionDraft: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var area: LifeArea
    public var date: Date
    public var priorityID: UUID?
    public var goalID: UUID?
    public var estimatedMinutes: Int?
    public var sortOrder: Int

    public init(id: UUID = UUID(), title: String, area: LifeArea, date: Date, priorityID: UUID? = nil,
                goalID: UUID? = nil, estimatedMinutes: Int? = nil, sortOrder: Int = 0) {
        self.id = id
        self.title = title
        self.area = area
        self.date = date
        self.priorityID = priorityID
        self.goalID = goalID
        self.estimatedMinutes = estimatedMinutes
        self.sortOrder = sortOrder
    }
}

public struct BudgetDraft: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var category: BudgetCategory
    public var kind: BudgetKind
    public var monthlyAmount: Decimal
    public var isDreamLife: Bool
    public var notes: String
    public var sortOrder: Int

    public init(id: UUID = UUID(), name: String, category: BudgetCategory, kind: BudgetKind = .expense,
                monthlyAmount: Decimal = 0, isDreamLife: Bool = true, notes: String = "", sortOrder: Int = 0) {
        self.id = id
        self.name = name
        self.category = category
        self.kind = kind
        self.monthlyAmount = monthlyAmount
        self.isDreamLife = isDreamLife
        self.notes = notes
        self.sortOrder = sortOrder
    }
}

public struct FundingDraft: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: FundingKind
    public var currentMonthly: Decimal
    public var targetMonthly: Decimal
    public var notes: String
    public var goalID: UUID?
    public var sortOrder: Int

    public init(id: UUID = UUID(), name: String, kind: FundingKind, currentMonthly: Decimal = 0,
                targetMonthly: Decimal = 0, notes: String = "", goalID: UUID? = nil, sortOrder: Int = 0) {
        self.id = id
        self.name = name
        self.kind = kind
        self.currentMonthly = currentMonthly
        self.targetMonthly = targetMonthly
        self.notes = notes
        self.goalID = goalID
        self.sortOrder = sortOrder
    }
}

/// One pillar's page: where it stands now, where it will be on December 31, and the standard kept daily.
public struct PillarDraft: Codable, Sendable, Hashable, Identifiable {
    public var area: LifeArea
    public var now: String
    public var target: String
    public var standard: String
    public var id: String { area.rawValue }

    public init(area: LifeArea, now: String = "", target: String = "", standard: String = "") {
        self.area = area
        self.now = now
        self.target = target
        self.standard = standard
    }
}
