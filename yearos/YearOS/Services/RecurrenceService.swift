import Foundation
import SwiftData
import YearOSCore

/// Generates instances of repeating actions for the range on screen.
@MainActor
enum RecurrenceService {
    /// Creates the missing instances of every repeating series between
    /// `from` and `through` (inclusive). Returns how many were created.
    @discardableResult
    static func materialize(plan: YearPlan, from: Date, through: Date, context: ModelContext) -> Int {
        let cal = AppCalendar.current
        let start = cal.startOfDay(from)
        var end = cal.startOfDay(through)
        // Never generate more than about two months at once.
        if cal.daysBetween(start, end) > 62 { end = cal.addingDays(62, to: start) }

        let all = plan.actions ?? []
        let templates = all.filter { $0.recurrenceRuleRaw != nil && $0.deletedAt == nil }
        guard !templates.isEmpty else { return 0 }

        var existing: [UUID: Set<Date>] = [:]
        for action in all {
            if let series = action.seriesID {
                existing[series, default: []].insert(action.date)
            }
        }

        var created = 0
        for template in templates {
            guard let rule = template.recurrence else { continue }
            let days = RecurrenceEngine.missingInstanceDays(
                rule: rule, seriesStart: template.date, existingDays: existing[template.id] ?? [],
                from: start, through: end, calendar: cal
            )
            for day in days {
                let instance = DailyAction(title: template.title, date: day, area: template.area, plan: plan, calendar: cal)
                instance.detail = template.detail
                instance.estimatedMinutes = template.estimatedMinutes
                instance.scheduledTime = template.scheduledTime.map { cal.combine(day: day, time: $0) }
                instance.sortOrder = template.sortOrder
                instance.seriesID = template.id
                context.insert(instance)
                instance.plan = plan
                instance.linkedGoal = template.linkedGoal
                created += 1
            }
        }
        if created > 0 { PlanOps.save(context) }
        return created
    }

    /// Stops a series from the given day on: future instances that haven't
    /// been touched are trashed, past history stays.
    static func endSeries(_ template: DailyAction, after day: Date, plan: YearPlan, context: ModelContext) {
        let cal = AppCalendar.current
        let cutoff = cal.startOfDay(day)
        if var rule = template.recurrence {
            rule.until = cal.addingDays(-1, to: cutoff)
            template.recurrence = rule
        }
        for action in plan.actions ?? [] where action.seriesID == template.id && action.date >= cutoff
            && action.status == .pending && action.deletedAt == nil {
            action.deletedAt = .nowMillis
        }
        template.touch()
        PlanOps.save(context)
    }
}
