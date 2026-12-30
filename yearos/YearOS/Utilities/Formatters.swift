import Foundation
import YearOSCore

/// Display formatting. Money is always formatted from `Decimal`.
enum Formatters {
    static func money(_ value: Decimal, code: String, cents: Bool = false) -> String {
        value.formatted(.currency(code: code).precision(.fractionLength(cents ? 2 : 0)))
    }

    static func currencySymbol(_ code: String) -> String {
        let locale = Locale.current
        if locale.currency?.identifier == code, let symbol = locale.currencySymbol { return symbol }
        let formatted = Decimal(0).formatted(.currency(code: code).precision(.fractionLength(0)))
        let symbol = formatted.filter { !$0.isNumber && !$0.isWhitespace && $0 != "," && $0 != "." }
        return symbol.isEmpty ? code : symbol
    }

    static func percent(_ fraction: Double) -> String {
        guard fraction.isFinite else { return "0%" }
        return "\(Int((fraction * 100).rounded()))%"
    }

    static func number(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...2)))
    }

    static func metric(_ value: Double, unit: String) -> String {
        if unit == "$" { return "$" + number(value) }
        if unit == "%" { return number(value) + "%" }
        return unit.isEmpty ? number(value) : "\(number(value)) \(unit)"
    }

    static func day(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    static func shortDay(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    static func monthDay(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }

    static func weekRange(_ start: Date, calendar: PlanCalendar) -> String {
        let end = calendar.addingDays(6, to: start)
        return "\(monthDay(start)) – \(monthDay(end))"
    }

    static func minutes(_ total: Int) -> String {
        if total < 60 { return "\(total) min" }
        let h = total / 60, m = total % 60
        return m == 0 ? "\(h) h" : "\(h) h \(m) min"
    }

    static func double(_ value: Decimal) -> Double {
        NSDecimalNumber(decimal: value).doubleValue
    }

    /// Common currency codes for the plan's currency picker.
    static let currencyCodes = ["USD", "CAD", "GBP", "EUR", "AUD", "NZD", "JPY", "CHF", "SEK", "NOK", "DKK",
                                "MXN", "BRL", "ZAR", "NGN", "GHS", "KES", "INR", "SGD", "HKD", "AED", "PHP"]
}

/// The calendar the app uses for every day, week and month: the user's
/// time zone, ISO weeks starting on Monday. Refreshed if the time zone changes.
@MainActor
enum AppCalendar {
    private(set) static var current = PlanCalendar()

    static func refresh() { current = PlanCalendar() }

    static var today: Date { current.startOfDay(Date()) }
}
