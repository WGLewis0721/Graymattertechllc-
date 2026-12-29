import Foundation
import SwiftData
import YearOSCore

/// A monthly objective: the "monthly calendars with objectives" layer.
@Model
final class Objective {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var title: String = ""
    var detail: String = ""
    var month: Int = 1
    var year: Int = 2027
    var statusRaw: String = "notStarted"
    /// Empty when the objective isn't tied to one area.
    var lifeAreaRaw: String = ""
    var sortOrder: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    var goal: Goal?

    init(title: String, month: Int, plan: YearPlan, area: LifeArea? = nil, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.title = title
        self.month = month
        self.year = plan.year
        self.lifeAreaRaw = area?.rawValue ?? ""
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var area: LifeArea? {
        get { LifeArea(rawValue: lifeAreaRaw) }
        set { lifeAreaRaw = newValue?.rawValue ?? "" }
    }

    var status: GoalStatus {
        get { GoalStatus(rawValue: statusRaw) ?? .notStarted }
        set { statusRaw = newValue.rawValue }
    }

    var isDone: Bool { status == .done }

    func touch() { updatedAt = .nowMillis }
}

/// One of up to five priorities for an ISO week.
@Model
final class WeeklyPriority {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var title: String = ""
    var detail: String = ""
    /// ISO week-numbering year (can differ from the calendar year near January 1).
    var isoYear: Int = 2027
    var weekNumber: Int = 1
    /// Monday that starts the week, at the start of the day.
    var weekStartDate: Date = Date()
    var lifeAreaRaw: String = "being"
    var statusRaw: String = "notStarted"
    var sortOrder: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    var linkedGoal: Goal?
    @Relationship(deleteRule: .nullify, inverse: \DailyAction.linkedPriority) var actions: [DailyAction]? = []

    init(title: String, area: LifeArea, weekStart: Date, plan: YearPlan, calendar: PlanCalendar = .current, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.title = title
        self.lifeAreaRaw = area.rawValue
        let start = calendar.weekStart(of: weekStart)
        let week = calendar.isoWeek(of: start)
        self.weekStartDate = start
        self.isoYear = week.year
        self.weekNumber = week.week
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var area: LifeArea {
        get { LifeArea(rawValue: lifeAreaRaw) ?? .being }
        set { lifeAreaRaw = newValue.rawValue }
    }

    var status: GoalStatus {
        get { GoalStatus(rawValue: statusRaw) ?? .notStarted }
        set { statusRaw = newValue.rawValue }
    }

    var isDone: Bool { status == .done }

    var liveActions: [DailyAction] { (actions ?? []).filter { $0.deletedAt == nil && $0.status.countsTowardPlan } }

    var linkedProgress: (done: Int, total: Int) {
        let list = liveActions
        return (list.filter { $0.status == .done }.count, list.count)
    }

    func touch() { updatedAt = .nowMillis }
}

/// One thing to do on one day. Recurring series keep a template action
/// (with `recurrenceRuleRaw`) and generate separate instances that point
/// back to it with `seriesID`, so editing one day never rewrites another.
@Model
final class DailyAction {
    var id: UUID = UUID()
    var planID: UUID = UUID()
    var title: String = ""
    var detail: String = ""
    /// Start of the calendar day in the user's time zone.
    var date: Date = Date()
    var lifeAreaRaw: String = "being"
    var estimatedMinutes: Int? = nil
    var scheduledTime: Date? = nil
    var statusRaw: String = "pending"
    var completedAt: Date? = nil
    var sortOrder: Int = 0
    var recurrenceRuleRaw: String? = nil
    var seriesID: UUID? = nil
    /// Set when the action is in the trash. Trashed actions are restorable.
    var deletedAt: Date? = nil
    var calendarEventID: String? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var plan: YearPlan?
    var linkedPriority: WeeklyPriority?
    var linkedGoal: Goal?

    init(title: String, date: Date, area: LifeArea, plan: YearPlan, calendar: PlanCalendar = .current, id: UUID = UUID()) {
        self.id = id
        self.planID = plan.id
        self.title = title
        self.date = calendar.startOfDay(date)
        self.lifeAreaRaw = area.rawValue
        let now = Date.nowMillis
        self.createdAt = now
        self.updatedAt = now
    }

    var area: LifeArea {
        get { LifeArea(rawValue: lifeAreaRaw) ?? .being }
        set { lifeAreaRaw = newValue.rawValue }
    }

    var status: ActionStatus {
        get { ActionStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    var recurrence: RecurrenceRule? {
        get { recurrenceRuleRaw.flatMap(RecurrenceRule.init(storageString:)) }
        set { recurrenceRuleRaw = newValue?.storageString }
    }

    var isDone: Bool { status == .done }
    var isRecurringTemplate: Bool { recurrenceRuleRaw != nil }
    var isRecurring: Bool { recurrenceRuleRaw != nil || seriesID != nil }

    var fact: ActionFact { ActionFact(day: date, area: area, status: status) }

    func touch() { updatedAt = .nowMillis }

    static func ordering(_ a: DailyAction, _ b: DailyAction) -> Bool {
        if a.sortOrder != b.sortOrder { return a.sortOrder < b.sortOrder }
        return a.createdAt < b.createdAt
    }

    /// Scheduled actions first by time, then the rest by their order.
    static func timeOrdering(_ a: DailyAction, _ b: DailyAction) -> Bool {
        switch (a.scheduledTime, b.scheduledTime) {
        case let (x?, y?): return x != y ? x < y : ordering(a, b)
        case (.some, .none): return true
        case (.none, .some): return false
        case (.none, .none): return ordering(a, b)
        }
    }
}
