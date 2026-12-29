import XCTest
@testable import YearOSCore

final class CalendarTests: XCTestCase {
    let utc = PlanCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let newYork = PlanCalendar(timeZone: TimeZone(identifier: "America/New_York")!)

    func testISOWeeksAcrossYearBoundaries() {
        // Jan 1, 2027 is a Friday: it belongs to ISO week 53 of 2026.
        XCTAssertEqual(utc.isoWeek(of: utc.date(year: 2027, month: 1, day: 1)), ISOWeek(year: 2026, week: 53))
        XCTAssertEqual(utc.isoWeek(of: utc.date(year: 2027, month: 1, day: 4)), ISOWeek(year: 2027, week: 1))
        // Dec 31, 2024 is a Tuesday in ISO week 1 of 2025.
        XCTAssertEqual(utc.isoWeek(of: utc.date(year: 2024, month: 12, day: 31)), ISOWeek(year: 2025, week: 1))
        XCTAssertEqual(utc.isoWeek(of: utc.date(year: 2027, month: 12, day: 31)), ISOWeek(year: 2027, week: 52))
    }

    func testWeekStartIsMonday() {
        let friday = utc.date(year: 2027, month: 1, day: 1)
        XCTAssertEqual(utc.weekStart(of: friday), utc.date(year: 2026, month: 12, day: 28))
        let sunday = utc.date(year: 2027, month: 1, day: 10)
        XCTAssertEqual(utc.weekStart(of: sunday), utc.date(year: 2027, month: 1, day: 4))
        let monday = utc.date(year: 2027, month: 1, day: 4)
        XCTAssertEqual(utc.weekStart(of: monday), monday)
    }

    func testWeekStartOfISOWeekRoundTrips() {
        for year in 2024...2030 {
            for week in [1, 2, 26, 52] {
                let start = utc.weekStart(of: ISOWeek(year: year, week: week))
                XCTAssertEqual(utc.isoWeek(of: start), ISOWeek(year: year, week: week))
                XCTAssertEqual(utc.weekday(of: start), 2)
            }
        }
        XCTAssertEqual(utc.weekStart(of: ISOWeek(year: 2026, week: 53)), utc.date(year: 2026, month: 12, day: 28))
    }

    func testWeekStartsOverlappingYear() {
        let weeks = utc.weekStarts(overlappingYear: 2027)
        XCTAssertEqual(weeks.first, utc.date(year: 2026, month: 12, day: 28))
        XCTAssertEqual(weeks.last, utc.date(year: 2027, month: 12, day: 27))
        XCTAssertEqual(weeks.count, 53)
    }

    func testDaylightSavingDaysStayWhole() {
        // US clocks spring forward on March 14, 2027 and fall back on November 7, 2027.
        let beforeSpring = newYork.date(year: 2027, month: 3, day: 13)
        let afterSpring = newYork.addingDays(1, to: beforeSpring)
        XCTAssertEqual(newYork.dayOfMonth(of: afterSpring), 14)
        XCTAssertEqual(newYork.addingDays(2, to: beforeSpring), newYork.date(year: 2027, month: 3, day: 15))
        XCTAssertEqual(newYork.daysBetween(beforeSpring, newYork.date(year: 2027, month: 3, day: 16)), 3)
        let beforeFall = newYork.date(year: 2027, month: 11, day: 6)
        XCTAssertEqual(newYork.addingDays(1, to: beforeFall), newYork.date(year: 2027, month: 11, day: 7))
        XCTAssertEqual(newYork.addingDays(2, to: beforeFall), newYork.date(year: 2027, month: 11, day: 8))
        // A week containing a DST change still has seven distinct calendar days.
        let days = newYork.weekDays(startingAt: newYork.date(year: 2027, month: 3, day: 8))
        XCTAssertEqual(days.map { newYork.dayOfMonth(of: $0) }, [8, 9, 10, 11, 12, 13, 14])
        let nextWeek = newYork.weekDays(startingAt: newYork.date(year: 2027, month: 3, day: 15))
        XCTAssertEqual(nextWeek.map { newYork.dayOfMonth(of: $0) }, [15, 16, 17, 18, 19, 20, 21])
        XCTAssertEqual(newYork.dayRange(newYork.date(year: 2027, month: 3, day: 14)).upperBound,
                       newYork.date(year: 2027, month: 3, day: 15))
    }

    func testMonthGridAlignment() {
        // March 2027 starts on a Monday and has 31 days.
        let march = utc.monthGrid(year: 2027, month: 3)
        XCTAssertNotNil(march[0])
        XCTAssertEqual(march.count, 35)
        // February 2027 starts on a Monday, has 28 days: exactly 4 weeks.
        XCTAssertEqual(utc.monthGrid(year: 2027, month: 2).count, 28)
        // January 2027 starts on a Friday: four leading blanks.
        let jan = utc.monthGrid(year: 2027, month: 1)
        XCTAssertEqual(jan.prefix(4).filter { $0 == nil }.count, 4)
        XCTAssertNotNil(jan[4])
        XCTAssertEqual(jan.count % 7, 0)
        XCTAssertEqual(utc.numberOfDays(year: 2028, month: 2), 29)
    }

    func testQuarters() {
        XCTAssertEqual(PlanCalendar.quarter(ofMonth: 1), 1)
        XCTAssertEqual(PlanCalendar.quarter(ofMonth: 3), 1)
        XCTAssertEqual(PlanCalendar.quarter(ofMonth: 4), 2)
        XCTAssertEqual(PlanCalendar.quarter(ofMonth: 12), 4)
        XCTAssertEqual(PlanCalendar.months(inQuarter: 3), [7, 8, 9])
        let q4 = utc.quarterRange(year: 2027, quarter: 4)
        XCTAssertEqual(q4.lowerBound, utc.date(year: 2027, month: 10, day: 1))
        XCTAssertEqual(q4.upperBound, utc.date(year: 2028, month: 1, day: 1))
    }

    func testPlanStartDay() {
        let dec29 = utc.date(year: 2026, month: 12, day: 29, hour: 15)
        XCTAssertEqual(utc.planStartDay(year: 2027, today: dec29), utc.date(year: 2027, month: 1, day: 1))
        let june = utc.date(year: 2027, month: 6, day: 2, hour: 9)
        XCTAssertEqual(utc.planStartDay(year: 2027, today: june), utc.date(year: 2027, month: 6, day: 2))
    }

    func testCombineDayAndTime() {
        let day = newYork.date(year: 2027, month: 3, day: 14)
        let time = newYork.date(year: 2000, month: 1, day: 1, hour: 7, minute: 30)
        let combined = newYork.combine(day: day, time: time)
        XCTAssertEqual(newYork.hourMinute(of: combined).hour, 7)
        XCTAssertEqual(newYork.hourMinute(of: combined).minute, 30)
        XCTAssertEqual(newYork.dayOfMonth(of: combined), 14)
    }
}

final class ISO8601MillisTests: XCTestCase {
    func testRoundTripIsExactForNormalizedDates() {
        for _ in 0..<500 {
            let raw = Date(timeIntervalSince1970: Double.random(in: 0...4_000_000_000))
            let normalized = ISO8601Millis.normalized(raw)
            let text = ISO8601Millis.string(from: normalized)
            XCTAssertEqual(ISO8601Millis.date(from: text), normalized, text)
        }
    }

    func testKnownValues() {
        XCTAssertEqual(ISO8601Millis.string(from: Date(timeIntervalSince1970: 0)), "1970-01-01T00:00:00.000Z")
        XCTAssertEqual(ISO8601Millis.string(from: Date(timeIntervalSince1970: 1_798_761_600.25)), "2027-01-01T00:00:00.250Z")
        XCTAssertEqual(ISO8601Millis.date(from: "2027-01-01T00:00:00Z"), Date(timeIntervalSince1970: 1_798_761_600))
        XCTAssertEqual(ISO8601Millis.date(from: "2027-01-01"), Date(timeIntervalSince1970: 1_798_761_600))
        XCTAssertEqual(ISO8601Millis.date(from: "2027-01-01T05:00:00+05:00"), Date(timeIntervalSince1970: 1_798_761_600))
        XCTAssertEqual(ISO8601Millis.date(from: "2026-12-31T19:00:00.5-05:00"), Date(timeIntervalSince1970: 1_798_761_600.5))
        XCTAssertNil(ISO8601Millis.date(from: "not a date"))
        XCTAssertNil(ISO8601Millis.date(from: "2027-13-01"))
        XCTAssertNil(ISO8601Millis.date(from: "2027-01-01T00:00:00Zjunk"))
    }

    func testCalendarDaysRoundTrip() {
        let cal = PlanCalendar(timeZone: TimeZone(identifier: "America/Los_Angeles")!)
        let day = cal.date(year: 2027, month: 11, day: 7)
        XCTAssertEqual(ISO8601Millis.date(from: ISO8601Millis.string(from: day)), day)
    }
}

final class RecurrenceTests: XCTestCase {
    let cal = PlanCalendar(timeZone: TimeZone(identifier: "America/New_York")!)

    func testDailyOccurrences() {
        let start = cal.date(year: 2027, month: 3, day: 12)
        let days = RecurrenceEngine.occurrences(of: .daily, seriesStart: start,
                                                from: cal.date(year: 2027, month: 3, day: 10),
                                                through: cal.date(year: 2027, month: 3, day: 16), calendar: cal)
        XCTAssertEqual(days.map { cal.dayOfMonth(of: $0) }, [12, 13, 14, 15, 16])
    }

    func testWeeklyOnChosenWeekdays() {
        let rule = RecurrenceRule.weekly([2, 4, 6]) // Mon, Wed, Fri
        let start = cal.date(year: 2027, month: 1, day: 4)
        let days = RecurrenceEngine.occurrences(of: rule, seriesStart: start, from: start,
                                                through: cal.date(year: 2027, month: 1, day: 17), calendar: cal)
        XCTAssertEqual(days.map { cal.dayOfMonth(of: $0) }, [4, 6, 8, 11, 13, 15])
        XCTAssertEqual(rule.summary, "Every Mon, Wed and Fri")
    }

    func testWeeklyWithoutWeekdaysUsesStartWeekday() {
        let rule = RecurrenceRule(frequency: .weekly)
        let start = cal.date(year: 2027, month: 1, day: 6) // Wednesday
        let days = RecurrenceEngine.occurrences(of: rule, seriesStart: start, from: start,
                                                through: cal.date(year: 2027, month: 1, day: 31), calendar: cal)
        XCTAssertEqual(days.count, 4)
        XCTAssertTrue(days.allSatisfy { cal.weekday(of: $0) == 4 })
    }

    func testUntilEndsSeries() {
        let start = cal.date(year: 2027, month: 1, day: 1)
        let rule = RecurrenceRule(frequency: .daily, until: cal.date(year: 2027, month: 1, day: 3))
        let days = RecurrenceEngine.occurrences(of: rule, seriesStart: start, from: start,
                                                through: cal.date(year: 2027, month: 1, day: 10), calendar: cal)
        XCTAssertEqual(days.count, 3)
    }

    func testMissingInstancesSkipTemplateAndExisting() {
        let start = cal.date(year: 2027, month: 3, day: 12)
        let existing: Set<Date> = [cal.date(year: 2027, month: 3, day: 14)]
        let missing = RecurrenceEngine.missingInstanceDays(rule: .daily, seriesStart: start, existingDays: existing,
                                                           from: start, through: cal.date(year: 2027, month: 3, day: 16),
                                                           calendar: cal)
        XCTAssertEqual(missing.map { cal.dayOfMonth(of: $0) }, [13, 15, 16])
    }

    func testOccurrencesAcrossDaylightSaving() {
        let start = cal.date(year: 2027, month: 3, day: 13)
        let days = RecurrenceEngine.occurrences(of: .daily, seriesStart: start, from: start,
                                                through: cal.date(year: 2027, month: 3, day: 15), calendar: cal)
        XCTAssertEqual(days, [start, cal.date(year: 2027, month: 3, day: 14), cal.date(year: 2027, month: 3, day: 15)])
    }

    func testStorageRoundTrip() {
        let rules: [RecurrenceRule] = [
            .daily,
            .weekly([1, 7]),
            .weekdaysOnly,
            RecurrenceRule(frequency: .daily, until: ISO8601Millis.normalized(Date(timeIntervalSince1970: 1_800_000_000)))
        ]
        for rule in rules {
            XCTAssertEqual(RecurrenceRule(storageString: rule.storageString), rule, rule.storageString)
        }
        XCTAssertNil(RecurrenceRule(storageString: "monthly"))
        XCTAssertEqual(RecurrenceRule.weekdaysOnly.summary, "Every weekday")
        XCTAssertEqual(RecurrenceRule.daily.summary, "Every day")
    }

    func testInvalidWeekdaysDropped() {
        XCTAssertEqual(RecurrenceRule.weekly([0, 2, 2, 9, 3]).weekdays, [2, 3])
    }
}
