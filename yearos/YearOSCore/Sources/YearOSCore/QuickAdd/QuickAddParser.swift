import Foundation

public enum QuickAddKind: String, CaseIterable, Sendable, Codable, Identifiable {
    case action, priority, objective, goal

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .action: "Daily action"
        case .priority: "Weekly priority"
        case .objective: "Monthly objective"
        case .goal: "Annual goal"
        }
    }

    public var symbol: String {
        switch self {
        case .action: "checkmark.circle"
        case .priority: "flag"
        case .objective: "calendar"
        case .goal: "target"
        }
    }
}

public struct QuickAddResult: Sendable, Equatable {
    public var title: String
    public var kind: QuickAddKind?
    public var area: LifeArea?
    /// Start of the day the item is for, when the text named one.
    public var day: Date?
    public var hour: Int?
    public var minute: Int?
    public var minutes: Int?
}

/// Reads shorthand typed into quick add and inline add fields:
///
///     Run 3 miles #body tomorrow 7am 30m
///     goal: Save $10,000 #bank
///     priority: Ship the website #business
///
/// Area tags (`#body`, `#money`, …), `today`, `tomorrow`, weekday names,
/// times (`7am`, `7:30pm`, `19:00`), durations (`30m`, `1h`, `1.5h`) and a
/// leading `goal:`, `objective:`, `priority:` or `action:` are taken out of
/// the title. Anything it doesn't recognize stays in the title.
public enum QuickAddParser {
    public static func parse(_ text: String, reference: Date = Date(), calendar: PlanCalendar = .current) -> QuickAddResult {
        var result = QuickAddResult(title: "")
        var working = text.trimmingCharacters(in: .whitespacesAndNewlines)

        let prefixes: [(String, QuickAddKind)] = [
            ("goal:", .goal), ("objective:", .objective), ("priority:", .priority), ("action:", .action),
            ("g:", .goal), ("o:", .objective), ("p:", .priority), ("a:", .action)
        ]
        for (prefix, kind) in prefixes where working.lowercased().hasPrefix(prefix) {
            result.kind = kind
            working = String(working.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
            break
        }

        var kept: [String] = []
        let today = calendar.startOfDay(reference)
        for word in working.split(separator: " ", omittingEmptySubsequences: true).map(String.init) {
            let lower = word.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ",.;"))
            if lower.hasPrefix("#"), lower.count > 1, let area = LifeArea(loose: String(lower.dropFirst())) {
                result.area = area
                continue
            }
            if result.day == nil, let day = dayWord(lower, today: today, calendar: calendar) {
                result.day = day
                continue
            }
            if result.hour == nil, let time = timeWord(lower) {
                result.hour = time.0
                result.minute = time.1
                continue
            }
            if result.minutes == nil, let minutes = durationWord(lower) {
                result.minutes = minutes
                continue
            }
            kept.append(word)
        }
        result.title = kept.joined(separator: " ")
        return result
    }

    static func dayWord(_ word: String, today: Date, calendar: PlanCalendar) -> Date? {
        switch word {
        case "today", "tonight": return today
        case "tomorrow", "tmrw", "tmr": return calendar.addingDays(1, to: today)
        default: break
        }
        let names = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
        // Full names only: "sun", "sat" and "wed" are too often ordinary words.
        for (index, name) in names.enumerated() {
            if word == name {
                let target = index + 1
                let current = calendar.weekday(of: today)
                let delta = (target - current + 7) % 7
                return calendar.addingDays(delta, to: today)
            }
        }
        return nil
    }

    static func timeWord(_ word: String) -> (Int, Int)? {
        var w = word
        var meridiem: String?
        for suffix in ["am", "pm", "a", "p"] where w.hasSuffix(suffix) {
            meridiem = suffix.hasPrefix("a") ? "am" : "pm"
            w = String(w.dropLast(suffix.count))
            break
        }
        let parts = w.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count <= 2, let hour = Int(parts[0]) else { return nil }
        var minute = 0
        if parts.count == 2 {
            guard parts[1].count == 2, let m = Int(parts[1]), (0..<60).contains(m) else { return nil }
            minute = m
        } else if meridiem == nil {
            return nil // a bare number is not a time
        }
        var h = hour
        if let meridiem {
            guard (1...12).contains(h) else { return nil }
            if meridiem == "pm", h != 12 { h += 12 }
            if meridiem == "am", h == 12 { h = 0 }
        } else {
            guard (0..<24).contains(h) else { return nil }
        }
        return (h, minute)
    }

    static func durationWord(_ word: String) -> Int? {
        let units: [(String, Double)] = [("mins", 1), ("min", 1), ("m", 1), ("hrs", 60), ("hr", 60), ("h", 60)]
        for (suffix, factor) in units where word.hasSuffix(suffix) {
            let number = String(word.dropLast(suffix.count))
            guard !number.isEmpty, let value = Double(number), value > 0, value <= 24 * 60 else { continue }
            return Int((value * factor).rounded())
        }
        return nil
    }
}
