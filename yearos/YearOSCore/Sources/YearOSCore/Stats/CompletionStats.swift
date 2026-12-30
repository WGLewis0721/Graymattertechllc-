import Foundation

/// The minimum about one daily action needed for progress math.
public struct ActionFact: Sendable, Hashable {
    public var day: Date
    public var area: LifeArea
    public var status: ActionStatus

    public init(day: Date, area: LifeArea, status: ActionStatus) {
        self.day = day
        self.area = area
        self.status = status
    }
}

public struct AreaCompletion: Sendable, Hashable, Identifiable {
    public var area: LifeArea
    public var done: Int
    public var planned: Int
    public var id: String { area.rawValue }
    public var rate: Double { CompletionStats.rate(done: done, planned: planned) }
}

public struct PeriodCompletion: Sendable, Hashable, Identifiable {
    public var start: Date
    public var done: Int
    public var planned: Int
    public var id: Date { start }
    public var rate: Double { CompletionStats.rate(done: done, planned: planned) }
}

public enum CompletionStats {
    public static func rate(done: Int, planned: Int) -> Double {
        planned > 0 ? Double(done) / Double(planned) : 0
    }

    /// Done ÷ planned for a set of actions. Moved actions are left out:
    /// they count on the day they moved to.
    public static func completion(_ facts: [ActionFact]) -> (done: Int, planned: Int, rate: Double) {
        let planned = facts.filter { $0.status.countsTowardPlan }
        let done = planned.filter { $0.status == .done }.count
        return (done, planned.count, rate(done: done, planned: planned.count))
    }

    public static func byArea(_ facts: [ActionFact]) -> [AreaCompletion] {
        LifeArea.allCases.map { area in
            let c = completion(facts.filter { $0.area == area })
            return AreaCompletion(area: area, done: c.done, planned: c.planned)
        }
    }

    /// Completion for each week starting at the given Mondays.
    public static func weekly(_ facts: [ActionFact], weekStarts: [Date], calendar: PlanCalendar) -> [PeriodCompletion] {
        var buckets: [Date: [ActionFact]] = [:]
        for fact in facts {
            buckets[calendar.weekStart(of: fact.day), default: []].append(fact)
        }
        return weekStarts.map { start in
            let c = completion(buckets[calendar.weekStart(of: start)] ?? [])
            return PeriodCompletion(start: start, done: c.done, planned: c.planned)
        }
    }

    /// Consecutive days, ending today, on which at least one action was
    /// completed. If nothing is done yet today, the streak counts back from
    /// yesterday so it isn't lost before the day is over.
    public static func streak(daysWithCompletion: Set<Date>, today: Date, calendar: PlanCalendar) -> Int {
        let days = Set(daysWithCompletion.map { calendar.startOfDay($0) })
        var cursor = calendar.startOfDay(today)
        if !days.contains(cursor) { cursor = calendar.addingDays(-1, to: cursor) }
        var count = 0
        while days.contains(cursor), count < 3700 {
            count += 1
            cursor = calendar.addingDays(-1, to: cursor)
        }
        return count
    }
}

public enum GoalProgressMath {
    /// 0...1. Done is complete and dropped is zero. A numeric target uses
    /// current ÷ target. Otherwise the average of child goals, and with no
    /// children: 0 not started, 0.5 in progress.
    public static func fraction(currentValue: Double, targetValue: Double?, status: GoalStatus, childFractions: [Double] = []) -> Double {
        switch status {
        case .done: return 1
        case .dropped: return 0
        default: break
        }
        if let target = targetValue, target > 0 {
            return min(max(currentValue / target, 0), 1)
        }
        if !childFractions.isEmpty {
            return childFractions.reduce(0, +) / Double(childFractions.count)
        }
        return status == .inProgress ? 0.5 : 0
    }
}
