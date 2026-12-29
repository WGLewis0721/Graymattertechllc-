import Foundation

/// An ISO 8601 week: weeks start on Monday and week 1 is the week with the
/// year's first Thursday (equivalently, the week containing January 4).
public struct ISOWeek: Hashable, Codable, Sendable, Comparable, CustomStringConvertible {
    public var year: Int
    public var week: Int

    public init(year: Int, week: Int) {
        self.year = year
        self.week = week
    }

    public static func < (lhs: ISOWeek, rhs: ISOWeek) -> Bool {
        (lhs.year, lhs.week) < (rhs.year, rhs.week)
    }

    public var description: String {
        "\(year)-W\(week < 10 ? "0" : "")\(week)"
    }
}

/// Calendar-day arithmetic in the user's time zone. Every stored day is the
/// start of that day in this calendar; adding days goes through `Calendar`
/// so daylight saving changes never shift a day.
public struct PlanCalendar: Sendable {
    public let calendar: Calendar

    public init(timeZone: TimeZone = .current) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4
        cal.locale = Locale(identifier: "en_US_POSIX")
        calendar = cal
    }

    public static var current: PlanCalendar { PlanCalendar() }

    public var timeZone: TimeZone { calendar.timeZone }

    // MARK: Names

    public static let monthNames = [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    public static let shortMonthNames = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]
    /// Monday-first, matching the ISO week used throughout the app.
    public static let shortWeekdayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    /// Indexed by `Calendar` weekday number minus one (Sunday first).
    public static let calendarWeekdayNames = [
        "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"
    ]

    public static func monthName(_ month: Int, short: Bool = false) -> String {
        let index = min(max(month, 1), 12) - 1
        return short ? shortMonthNames[index] : monthNames[index]
    }

    // MARK: Building days

    public func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    public func date(year: Int, month: Int, day: Int, hour: Int = 0, minute: Int = 0) -> Date {
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = hour
        comps.minute = minute
        guard let date = calendar.date(from: comps) else {
            return Date(timeIntervalSince1970: 0)
        }
        return hour == 0 && minute == 0 ? startOfDay(date) : date
    }

    public func addingDays(_ days: Int, to date: Date) -> Date {
        let start = startOfDay(date)
        guard let moved = calendar.date(byAdding: .day, value: days, to: start) else { return start }
        return startOfDay(moved)
    }

    public func dayRange(_ date: Date) -> Range<Date> {
        let start = startOfDay(date)
        return start..<addingDays(1, to: start)
    }

    public func isSameDay(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }

    public func daysBetween(_ from: Date, _ to: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(from), to: startOfDay(to)).day ?? 0
    }

    /// Puts the hour and minute of `time` on the calendar day of `day`.
    public func combine(day: Date, time: Date) -> Date {
        let t = calendar.dateComponents([.hour, .minute], from: time)
        let d = calendar.dateComponents([.year, .month, .day], from: day)
        return date(year: d.year ?? 2000, month: d.month ?? 1, day: d.day ?? 1,
                    hour: t.hour ?? 0, minute: t.minute ?? 0)
    }

    public func hourMinute(of date: Date) -> (hour: Int, minute: Int) {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0, c.minute ?? 0)
    }

    // MARK: Components

    public func year(of date: Date) -> Int { calendar.component(.year, from: date) }
    public func month(of date: Date) -> Int { calendar.component(.month, from: date) }
    public func dayOfMonth(of date: Date) -> Int { calendar.component(.day, from: date) }
    /// `Calendar` weekday: 1 = Sunday … 7 = Saturday.
    public func weekday(of date: Date) -> Int { calendar.component(.weekday, from: date) }

    // MARK: Weeks

    public func isoWeek(of date: Date) -> ISOWeek {
        let c = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return ISOWeek(year: c.yearForWeekOfYear ?? year(of: date), week: c.weekOfYear ?? 1)
    }

    /// The Monday that starts the week containing `date`.
    public func weekStart(of date: Date) -> Date {
        let day = startOfDay(date)
        let offset = (weekday(of: day) + 5) % 7
        return addingDays(-offset, to: day)
    }

    /// The Monday that starts an ISO week. Week 1 always contains January 4.
    public func weekStart(of week: ISOWeek) -> Date {
        let jan4 = date(year: week.year, month: 1, day: 4)
        return addingDays((week.week - 1) * 7, to: weekStart(of: jan4))
    }

    public func weekDays(startingAt monday: Date) -> [Date] {
        let start = weekStart(of: monday)
        return (0..<7).map { addingDays($0, to: start) }
    }

    /// Week starts of every week that has at least one day in `year`.
    public func weekStarts(overlappingYear year: Int) -> [Date] {
        let first = weekStart(of: date(year: year, month: 1, day: 1))
        let last = date(year: year, month: 12, day: 31)
        var result: [Date] = []
        var cursor = first
        while cursor <= last {
            result.append(cursor)
            cursor = addingDays(7, to: cursor)
        }
        return result
    }

    // MARK: Months and quarters

    public func monthStart(year: Int, month: Int) -> Date {
        date(year: year, month: month, day: 1)
    }

    public func monthRange(year: Int, month: Int) -> Range<Date> {
        let start = monthStart(year: year, month: month)
        let next = month == 12 ? monthStart(year: year + 1, month: 1) : monthStart(year: year, month: month + 1)
        return start..<next
    }

    public func numberOfDays(year: Int, month: Int) -> Int {
        let range = monthRange(year: year, month: month)
        return daysBetween(range.lowerBound, range.upperBound)
    }

    public func daysInMonth(year: Int, month: Int) -> [Date] {
        let start = monthStart(year: year, month: month)
        return (0..<numberOfDays(year: year, month: month)).map { addingDays($0, to: start) }
    }

    /// A Monday-first grid for a month: leading and trailing `nil`s pad the
    /// month out to whole weeks.
    public func monthGrid(year: Int, month: Int) -> [Date?] {
        let days = daysInMonth(year: year, month: month)
        guard let first = days.first else { return [] }
        let leading = (weekday(of: first) + 5) % 7
        var grid: [Date?] = Array(repeating: nil, count: leading)
        grid.append(contentsOf: days.map { Optional($0) })
        while grid.count % 7 != 0 { grid.append(nil) }
        return grid
    }

    public static func quarter(ofMonth month: Int) -> Int {
        (min(max(month, 1), 12) - 1) / 3 + 1
    }

    public static func months(inQuarter quarter: Int) -> [Int] {
        let q = min(max(quarter, 1), 4)
        let start = (q - 1) * 3 + 1
        return [start, start + 1, start + 2]
    }

    public func quarterRange(year: Int, quarter: Int) -> Range<Date> {
        let months = PlanCalendar.months(inQuarter: quarter)
        return monthRange(year: year, month: months[0]).lowerBound..<monthRange(year: year, month: months[2]).upperBound
    }

    public func yearRange(_ year: Int) -> Range<Date> {
        monthStart(year: year, month: 1)..<monthStart(year: year + 1, month: 1)
    }

    /// The first day the plan should focus on: today when today falls in the
    /// plan year, otherwise January 1 of that year.
    public func planStartDay(year: Int, today: Date) -> Date {
        let range = yearRange(year)
        let day = startOfDay(today)
        if range.contains(day) { return day }
        return range.lowerBound
    }
}
