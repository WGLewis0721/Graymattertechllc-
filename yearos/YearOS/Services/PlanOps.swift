import Foundation
import SwiftData
import YearOSCore

/// Every change to a plan goes through here, so the rules (sort order,
/// timestamps, soft delete, history) live in one place.
@MainActor
enum PlanOps {
    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            NSLog("YearOS: save failed: \(error.localizedDescription)")
        }
    }

    // MARK: Daily actions

    static func actions(on day: Date, in plan: YearPlan) -> [DailyAction] {
        let cal = AppCalendar.current
        let start = cal.startOfDay(day)
        return plan.liveActions.filter { $0.date == start }.sorted(by: DailyAction.ordering)
    }

    static func nextActionOrder(on day: Date, in plan: YearPlan) -> Int {
        (actions(on: day, in: plan).map(\.sortOrder).max() ?? -1) + 1
    }

    @discardableResult
    static func addAction(
        _ title: String, area: LifeArea, on day: Date, plan: YearPlan, context: ModelContext,
        priority: WeeklyPriority? = nil, goal: Goal? = nil, minutes: Int? = nil, time: Date? = nil,
        recurrence: RecurrenceRule? = nil, detail: String = ""
    ) -> DailyAction {
        let cal = AppCalendar.current
        let action = DailyAction(title: title, date: day, area: area, plan: plan, calendar: cal)
        action.detail = detail
        action.sortOrder = nextActionOrder(on: day, in: plan)
        action.estimatedMinutes = minutes
        action.scheduledTime = time.map { cal.combine(day: day, time: $0) }
        action.recurrence = recurrence
        context.insert(action)
        action.plan = plan
        action.linkedPriority = priority
        action.linkedGoal = goal ?? priority?.linkedGoal
        plan.touch()
        save(context)
        return action
    }

    /// Adds an action from quick-add shorthand ("Run #body tomorrow 7am 30m").
    @discardableResult
    static func addAction(fromShorthand text: String, defaultDay: Date, defaultArea: LifeArea,
                          plan: YearPlan, context: ModelContext, priority: WeeklyPriority? = nil) -> DailyAction? {
        let cal = AppCalendar.current
        let parsed = QuickAddParser.parse(text, reference: defaultDay, calendar: cal)
        let title = parsed.title.isEmpty ? text : parsed.title
        let day = parsed.day ?? defaultDay
        var time: Date?
        if let h = parsed.hour {
            time = cal.date(year: cal.year(of: day), month: cal.month(of: day), day: cal.dayOfMonth(of: day),
                            hour: h, minute: parsed.minute ?? 0)
        }
        return addAction(title, area: parsed.area ?? priority?.area ?? defaultArea, on: day, plan: plan,
                         context: context, priority: priority, minutes: parsed.minutes, time: time)
    }

    static func setStatus(_ action: DailyAction, _ status: ActionStatus, context: ModelContext) {
        action.status = status
        action.completedAt = status == .done ? .nowMillis : nil
        action.touch()
        save(context)
    }

    /// Done ↔ to do. Returns the new status.
    @discardableResult
    static func toggle(_ action: DailyAction, context: ModelContext) -> ActionStatus {
        let next: ActionStatus = action.status == .done ? .pending : .done
        setStatus(action, next, context: context)
        return next
    }

    /// "Move to tomorrow": the original stays on its day marked moved, so
    /// history shows what happened, and a copy is created on the new day.
    @discardableResult
    static func move(_ action: DailyAction, to day: Date, plan: YearPlan, context: ModelContext) -> DailyAction {
        let copy = addAction(action.title, area: action.area, on: day, plan: plan, context: context,
                             priority: action.linkedPriority, goal: action.linkedGoal,
                             minutes: action.estimatedMinutes, time: action.scheduledTime, detail: action.detail)
        action.status = .moved
        action.completedAt = nil
        action.touch()
        save(context)
        return copy
    }

    /// Drag between days: reschedules in place.
    static func reschedule(_ action: DailyAction, to day: Date, plan: YearPlan, context: ModelContext) {
        let cal = AppCalendar.current
        let target = cal.startOfDay(day)
        guard action.date != target else { return }
        action.date = target
        if let time = action.scheduledTime { action.scheduledTime = cal.combine(day: target, time: time) }
        action.sortOrder = nextActionOrder(on: target, in: plan)
        if action.status == .moved { action.status = .pending }
        action.touch()
        save(context)
    }

    static func trash(_ action: DailyAction, context: ModelContext) {
        action.deletedAt = .nowMillis
        action.touch()
        save(context)
    }

    static func restore(_ action: DailyAction, context: ModelContext) {
        action.deletedAt = nil
        action.touch()
        save(context)
    }

    static func purge(_ action: DailyAction, context: ModelContext) {
        context.delete(action)
        save(context)
    }

    /// Permanently removes actions that have been in the trash for 30 days.
    static func purgeOldTrash(plan: YearPlan, context: ModelContext, days: Int = 30) {
        let cutoff = Date().addingTimeInterval(-Double(days) * 86_400)
        let old = plan.trashedActions.filter { ($0.deletedAt ?? .distantFuture) < cutoff }
        guard !old.isEmpty else { return }
        old.forEach { context.delete($0) }
        save(context)
    }

    /// Applies a List move to the given ordered actions.
    static func reorder(_ ordered: [DailyAction], from source: IndexSet, to destination: Int, context: ModelContext) {
        var list = ordered
        list.move(fromOffsets: source, toOffset: destination)
        for (index, action) in list.enumerated() where action.sortOrder != index {
            action.sortOrder = index
            action.touch()
        }
        save(context)
    }

    // MARK: Goals

    @discardableResult
    static func addGoal(_ title: String, area: LifeArea, horizon: GoalHorizon, plan: YearPlan, context: ModelContext,
                        parent: Goal? = nil, quarter: Int? = nil, month: Int? = nil) -> Goal {
        let goal = Goal(title: title, area: area, horizon: horizon, plan: plan)
        goal.quarter = horizon == .annual ? nil : (quarter ?? month.map(PlanCalendar.quarter(ofMonth:)) ?? 1)
        goal.month = horizon == .monthly ? (month ?? 1) : nil
        let siblings = plan.goals(horizon: horizon, area: area)
        goal.sortOrder = (siblings.map(\.sortOrder).max() ?? -1) + 1
        if horizon == .annual {
            goal.deadline = AppCalendar.current.date(year: plan.year, month: 12, day: 31)
        }
        context.insert(goal)
        goal.plan = plan
        goal.parentGoal = parent
        plan.touch()
        save(context)
        return goal
    }

    /// Deletes a goal and every goal nested under it. Linked objectives,
    /// priorities and actions are kept and simply unlinked.
    static func delete(_ goal: Goal, context: ModelContext) {
        for child in goal.childGoals ?? [] { delete(child, context: context) }
        context.delete(goal)
        save(context)
    }

    static func descendantCount(_ goal: Goal) -> Int {
        (goal.childGoals ?? []).reduce(0) { $0 + 1 + descendantCount($1) }
    }

    /// Records a new current value and keeps the old one as history.
    static func logProgress(_ goal: Goal, value: Double, note: String = "", context: ModelContext) {
        let entry = GoalProgressEntry(value: value, note: note)
        context.insert(entry)
        entry.goal = goal
        goal.currentValue = value
        if goal.status == .notStarted, value > 0 { goal.status = .inProgress }
        if let target = goal.targetValue, target > 0, value >= target { goal.status = .done }
        goal.touch()
        save(context)
    }

    static func move(_ goal: Goal, to area: LifeArea, context: ModelContext) {
        guard goal.area != area else { return }
        goal.area = area
        if let plan = goal.plan {
            goal.sortOrder = (plan.goals(horizon: goal.horizon, area: area).filter { $0.id != goal.id }.map(\.sortOrder).max() ?? -1) + 1
        }
        goal.touch()
        save(context)
    }

    static func move(_ goal: Goal, toQuarter quarter: Int, context: ModelContext) {
        guard goal.horizon != .annual, goal.quarter != quarter else { return }
        goal.quarter = min(max(quarter, 1), 4)
        if goal.horizon == .monthly, let m = goal.month, PlanCalendar.quarter(ofMonth: m) != quarter {
            goal.month = PlanCalendar.months(inQuarter: quarter)[0]
        }
        goal.touch()
        save(context)
    }

    /// Places `moving` just before `target` in target's list.
    static func reorder(_ moving: Goal, before target: Goal, in list: [Goal], context: ModelContext) {
        guard moving.id != target.id else { return }
        var ordered = list.filter { $0.id != moving.id }
        let index = ordered.firstIndex { $0.id == target.id } ?? ordered.count
        ordered.insert(moving, at: index)
        for (i, goal) in ordered.enumerated() where goal.sortOrder != i {
            goal.sortOrder = i
            goal.touch()
        }
        save(context)
    }

    // MARK: Objectives and priorities

    @discardableResult
    static func addObjective(_ title: String, month: Int, plan: YearPlan, context: ModelContext,
                             area: LifeArea? = nil, goal: Goal? = nil) -> Objective {
        let objective = Objective(title: title, month: month, plan: plan, area: area ?? goal?.area)
        objective.sortOrder = (plan.objectives(month: month).map(\.sortOrder).max() ?? -1) + 1
        context.insert(objective)
        objective.plan = plan
        objective.goal = goal
        plan.touch()
        save(context)
        return objective
    }

    static func priorities(weekOf day: Date, in plan: YearPlan) -> [WeeklyPriority] {
        let start = AppCalendar.current.weekStart(of: day)
        return (plan.priorities ?? []).filter { $0.weekStartDate == start }
            .sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
    }

    @discardableResult
    static func addPriority(_ title: String, area: LifeArea, weekOf day: Date, plan: YearPlan, context: ModelContext,
                            goal: Goal? = nil) -> WeeklyPriority {
        let priority = WeeklyPriority(title: title, area: area, weekStart: day, plan: plan, calendar: AppCalendar.current)
        priority.sortOrder = (priorities(weekOf: day, in: plan).map(\.sortOrder).max() ?? -1) + 1
        context.insert(priority)
        priority.plan = plan
        priority.linkedGoal = goal
        plan.touch()
        save(context)
        return priority
    }

    /// The soft cap from the planner: more than five priorities a week is allowed, with a warning.
    static let priorityCap = 5

    static func setStatus(_ objective: Objective, _ status: GoalStatus, context: ModelContext) {
        objective.status = status
        objective.touch()
        save(context)
    }

    static func setStatus(_ priority: WeeklyPriority, _ status: GoalStatus, context: ModelContext) {
        priority.status = status
        priority.touch()
        save(context)
    }

    // MARK: Budget

    @discardableResult
    static func addBudgetItem(_ name: String, category: BudgetCategory, plan: YearPlan, context: ModelContext,
                              kind: BudgetKind = .expense, amount: Decimal = 0, isDreamLife: Bool = true,
                              notes: String = "") -> BudgetItem {
        let item = BudgetItem(name: name, category: category, kind: kind, monthlyAmount: amount,
                              isDreamLife: isDreamLife, plan: plan)
        item.notes = notes
        item.sortOrder = (plan.sortedBudgetItems.map(\.sortOrder).max() ?? -1) + 1
        context.insert(item)
        item.plan = plan
        plan.touch()
        save(context)
        return item
    }

    @discardableResult
    static func addFundingSource(_ name: String, kind: FundingKind, plan: YearPlan, context: ModelContext) -> FundingSource {
        let source = FundingSource(name: name, kind: kind, plan: plan)
        source.sortOrder = (plan.sortedFundingSources.map(\.sortOrder).max() ?? -1) + 1
        context.insert(source)
        source.plan = plan
        plan.touch()
        save(context)
        return source
    }

    // MARK: Reviews

    static func period(for kind: ReviewKind, containing day: Date, plan: YearPlan) -> Range<Date> {
        let cal = AppCalendar.current
        switch kind {
        case .weekly:
            let start = cal.weekStart(of: day)
            return start..<cal.addingDays(7, to: start)
        case .monthly:
            return cal.monthRange(year: cal.year(of: day), month: cal.month(of: day))
        case .quarterly:
            return cal.quarterRange(year: cal.year(of: day), quarter: PlanCalendar.quarter(ofMonth: cal.month(of: day)))
        case .annual:
            return cal.yearRange(plan.year)
        }
    }

    static func review(_ kind: ReviewKind, containing day: Date, plan: YearPlan) -> Review? {
        let range = period(for: kind, containing: day, plan: plan)
        return (plan.reviews ?? []).first { $0.kind == kind && $0.periodStart == range.lowerBound }
    }

    @discardableResult
    static func openReview(_ kind: ReviewKind, containing day: Date, plan: YearPlan, context: ModelContext) -> Review {
        if let existing = review(kind, containing: day, plan: plan) { return existing }
        let range = period(for: kind, containing: day, plan: plan)
        let cal = AppCalendar.current
        let review = Review(kind: kind, periodStart: range.lowerBound,
                            periodEnd: cal.addingDays(-1, to: range.upperBound), plan: plan)
        context.insert(review)
        review.plan = plan
        save(context)
        return review
    }

    /// Saves the end-of-day check-in on that week's review and adds
    /// tomorrow's top action to tomorrow, first in the list.
    static func saveDailyNote(day: Date, wins: String, lesson: String, tomorrowTop: String,
                              plan: YearPlan, context: ModelContext) {
        let cal = AppCalendar.current
        let start = cal.startOfDay(day)
        let weekly = openReview(.weekly, containing: start, plan: plan, context: context)
        let note = (plan.dailyNotes ?? []).first { $0.date == start } ?? {
            let n = DailyNote(date: start, plan: plan)
            context.insert(n)
            n.plan = plan
            return n
        }()
        note.wins = wins
        note.lesson = lesson
        note.tomorrowTopAction = tomorrowTop
        note.review = weekly
        note.touch()
        let top = tomorrowTop.trimmingCharacters(in: .whitespacesAndNewlines)
        if !top.isEmpty {
            let tomorrow = cal.addingDays(1, to: start)
            let existing = actions(on: tomorrow, in: plan)
            if !existing.contains(where: { $0.title == top }) {
                let action = addAction(top, area: .being, on: tomorrow, plan: plan, context: context)
                for a in existing { a.sortOrder += 1 }
                action.sortOrder = 0
            }
        }
        save(context)
    }

    // MARK: Plans

    static func deletePlan(_ plan: YearPlan, context: ModelContext) {
        for attachment in plan.attachments ?? [] {
            AttachmentStore.delete(relativePath: attachment.relativePath)
        }
        context.delete(plan)
        save(context)
    }
}
