import Foundation

/// A simple repeat rule for daily actions: every day, or every week on
/// chosen weekdays, optionally until a last day.
public struct RecurrenceRule: Codable, Hashable, Sendable {
    public enum Frequency: String, Codable, Sendable, CaseIterable {
        case daily, weekly
    }

    public var frequency: Frequency
    /// `Calendar` weekday numbers, 1 = Sunday … 7 = Saturday. Weekly rules only.
    public var weekdays: [Int]
    public var until: Date?

    public init(frequency: Frequency, weekdays: [Int] = [], until: Date? = nil) {
        self.frequency = frequency
        self.weekdays = Array(Set(weekdays.filter { (1...7).contains($0) })).sorted()
        self.until = until
    }

    public static let daily = RecurrenceRule(frequency: .daily)

    public static func weekly(_ weekdays: [Int], until: Date? = nil) -> RecurrenceRule {
        RecurrenceRule(frequency: .weekly, weekdays: weekdays, until: until)
    }

    /// Monday to Friday.
    public static let weekdaysOnly = RecurrenceRule.weekly([2, 3, 4, 5, 6])

    /// Whether the series produces an instance on `day`.
    public func occurs(on day: Date, seriesStart: Date, calendar: PlanCalendar) -> Bool {
        let d = calendar.startOfDay(day)
        let start = calendar.startOfDay(seriesStart)
        guard d >= start else { return false }
        if let until, d > calendar.startOfDay(until) { return false }
        switch frequency {
        case .daily:
            return true
        case .weekly:
            let days = weekdays.isEmpty ? [calendar.weekday(of: start)] : weekdays
            return days.contains(calendar.weekday(of: d))
        }
    }

    // MARK: Storage

    /// Compact text stored on the action: `daily`, `weekly:2,4,6`, with an
    /// optional `;until=<ISO 8601>` suffix.
    public var storageString: String {
        var s: String
        switch frequency {
        case .daily: s = "daily"
        case .weekly: s = "weekly:" + weekdays.map(String.init).joined(separator: ",")
        }
        if let until {
            s += ";until=" + ISO8601Millis.string(from: until)
        }
        return s
    }

    public init?(storageString: String) {
        let parts = storageString.split(separator: ";").map(String.init)
        guard let head = parts.first else { return nil }
        var until: Date?
        for part in parts.dropFirst() where part.hasPrefix("until=") {
            until = ISO8601Millis.date(from: String(part.dropFirst(6)))
        }
        if head == "daily" {
            self.init(frequency: .daily, until: until)
        } else if head.hasPrefix("weekly") {
            let list = head.split(separator: ":").dropFirst().first.map(String.init) ?? ""
            let days = list.split(separator: ",").compactMap { Int($0) }
            self.init(frequency: .weekly, weekdays: days, until: until)
        } else {
            return nil
        }
    }

    /// Plain-English summary, e.g. "Every day" or "Every Mon, Wed and Fri".
    public var summary: String {
        switch frequency {
        case .daily:
            return "Every day"
        case .weekly:
            if weekdays == [2, 3, 4, 5, 6] { return "Every weekday" }
            if weekdays == [1, 7] { return "Every weekend" }
            if weekdays.isEmpty { return "Every week" }
            let order = [2, 3, 4, 5, 6, 7, 1]
            let names = order.filter { weekdays.contains($0) }.map {
                String(PlanCalendar.calendarWeekdayNames[$0 - 1].prefix(3))
            }
            if names.count == 1 { return "Every \(names[0])" }
            return "Every " + names.dropLast().joined(separator: ", ") + " and " + (names.last ?? "")
        }
    }
}

/// Generates recurring instances lazily, for whatever range is on screen.
public enum RecurrenceEngine {
    /// Every day in `from...through` (inclusive) on which the series occurs.
    public static func occurrences(
        of rule: RecurrenceRule,
        seriesStart: Date,
        from: Date,
        through: Date,
        calendar: PlanCalendar
    ) -> [Date] {
        var day = max(calendar.startOfDay(from), calendar.startOfDay(seriesStart))
        let last = calendar.startOfDay(through)
        var result: [Date] = []
        var guardCount = 0
        while day <= last, guardCount < 3700 {
            if rule.occurs(on: day, seriesStart: seriesStart, calendar: calendar) {
                result.append(day)
            }
            day = calendar.addingDays(1, to: day)
            guardCount += 1
        }
        return result
    }

    /// Days in the range that need a new instance. The series' own first day
    /// is held by the template action itself, and any day that already has
    /// an instance (including one the user deleted or edited) is skipped, so
    /// generation never rewrites history.
    public static func missingInstanceDays(
        rule: RecurrenceRule,
        seriesStart: Date,
        existingDays: Set<Date>,
        from: Date,
        through: Date,
        calendar: PlanCalendar
    ) -> [Date] {
        let templateDay = calendar.startOfDay(seriesStart)
        let existing = Set(existingDays.map { calendar.startOfDay($0) })
        return occurrences(of: rule, seriesStart: seriesStart, from: from, through: through, calendar: calendar)
            .filter { $0 != templateDay && !existing.contains($0) }
    }
}
