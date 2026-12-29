import Foundation

/// The ideal ordinary day, hour by hour.
public struct OrdinaryDay: Codable, Sendable, Hashable {
    public struct Row: Codable, Sendable, Hashable, Identifiable {
        public var id: UUID
        /// Minutes after midnight.
        public var minutes: Int
        public var activity: String

        public init(id: UUID = UUID(), minutes: Int, activity: String) {
            self.id = id
            self.minutes = minutes
            self.activity = activity
        }

        /// "5:30 am", "12:00 pm".
        public var timeLabel: String { OrdinaryDay.label(minutes) }
    }

    public var rows: [Row]

    public init(rows: [Row] = []) {
        self.rows = rows.sorted { $0.minutes < $1.minutes }
    }

    public static func label(_ minutes: Int) -> String {
        let m = ((minutes % 1440) + 1440) % 1440
        let hour24 = m / 60
        let minute = m % 60
        let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
        return String(format: "%d:%02d %@", hour12, minute, hour24 < 12 ? "am" : "pm")
    }

    // MARK: Text form

    /// One row per line: `05:30<TAB>Wake, pray, journal`. Stable and easy to read back.
    public var storedText: String {
        rows.map { String(format: "%02d:%02d\t", $0.minutes / 60, $0.minutes % 60) + $0.activity }
            .joined(separator: "\n")
    }

    /// Reads the stored form, or free text like "5:30 Wake", "6am — gym",
    /// "at 7:15 pm dinner". Lines without a time are skipped.
    public static func parse(_ text: String) -> OrdinaryDay {
        var rows: [Row] = []
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard let (minutes, rest) = leadingTime(line) else { continue }
            let activity = rest.trimmingCharacters(in: CharacterSet(charactersIn: " \t-–—:.,"))
            guard !activity.isEmpty else { continue }
            rows.append(Row(minutes: minutes, activity: activity))
        }
        return OrdinaryDay(rows: rows)
    }

    static func leadingTime(_ line: String) -> (Int, String)? {
        var s = Substring(line)
        for prefix in ["at ", "At ", "~"] where s.hasPrefix(prefix) { s = s.dropFirst(prefix.count) }
        var digits = ""
        while let c = s.first, c.isNumber, digits.count < 2 { digits.append(c); s = s.dropFirst() }
        guard let hour = Int(digits), (0...23).contains(hour) else { return nil }
        var minute = 0
        if let c = s.first, c == ":" || c == "." {
            let after = s.dropFirst()
            let mm = String(after.prefix(2))
            if mm.count == 2, let m = Int(mm), (0...59).contains(m) {
                minute = m
                s = after.dropFirst(2)
            }
        }
        var h = hour
        let lower = s.lowercased()
        let trimmed = lower.drop { $0 == " " }
        for (marker, isPM) in [("a.m.", false), ("p.m.", true), ("am", false), ("pm", true)] where trimmed.hasPrefix(marker) {
            let dropCount = (lower.count - trimmed.count) + marker.count
            s = s.dropFirst(dropCount)
            if isPM, h < 12 { h += 12 }
            if !isPM, h == 12 { h = 0 }
            break
        }
        // Must be followed by a separator, so "2027 goals" isn't read as a time.
        if let c = s.first, !(c == " " || c == "\t" || c == "-" || c == "–" || c == "—" || c == ":") { return nil }
        return (h * 60 + minute, String(s))
    }

    // MARK: A starting day

    /// A calm default day shaped by the answers, used when question 19 has no times.
    public static func starting(from answers: OnboardingAnswers) -> OrdinaryDay {
        func has(_ words: [String], in text: String) -> Bool {
            let t = text.lowercased()
            return words.contains { t.contains($0) }
        }
        let inner = answers.spiritual + " " + answers.emotional
        let faith = has(["pray", "god", "faith", "bible", "scripture", "church", "devotion"], in: inner)
        let movement = answers.physical.trimmingCharacters(in: .whitespacesAndNewlines)
        var rows: [Row] = [
            Row(minutes: 5 * 60 + 30, activity: faith ? "Wake. Prayer and scripture before the phone." : "Wake. Quiet time before the phone."),
            Row(minutes: 6 * 60 + 15, activity: movement.isEmpty ? "Move: walk, Pilates or strength." : "Move: \(TextShortener.short(movement, limit: 60))"),
            Row(minutes: 7 * 60 + 30, activity: "Breakfast. Read the identity statement out loud."),
            Row(minutes: 8 * 60 + 30, activity: "Deep work on the one thing that moves the business."),
            Row(minutes: 12 * 60 + 30, activity: "Lunch away from the desk, then a short walk."),
            Row(minutes: 13 * 60 + 30, activity: "Clients, calls and the work that pays."),
            Row(minutes: 16 * 60, activity: "Brand: create, post or reach out to one person."),
            Row(minutes: 18 * 60, activity: "Dinner with the people I love."),
            Row(minutes: 20 * 60, activity: "Read twenty pages. Plan tomorrow in five minutes."),
            Row(minutes: 21 * 60 + 30, activity: "Phone away. Gratitude. Lights out by ten.")
        ]
        rows = rows.map { Row(id: $0.id, minutes: $0.minutes, activity: $0.activity) }
        return OrdinaryDay(rows: rows)
    }
}
