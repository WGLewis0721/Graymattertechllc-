import Foundation

/// ISO 8601 timestamps with millisecond precision, written and read with
/// integer arithmetic so that a date survives a JSON round trip exactly.
///
/// Timestamps the app creates go through `Date.nowMillis`, which already
/// sits on a whole millisecond, so export followed by import is lossless.
public enum ISO8601Millis {
    public static func milliseconds(of date: Date) -> Int64 {
        Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    public static func date(milliseconds: Int64) -> Date {
        Date(timeIntervalSince1970: Double(milliseconds) / 1000)
    }

    /// The same instant, rounded to the nearest millisecond.
    public static func normalized(_ date: Date) -> Date {
        self.date(milliseconds: milliseconds(of: date))
    }

    public static func string(from date: Date) -> String {
        let total = milliseconds(of: date)
        let secs = floorDiv(total, 1000)
        let ms = Int(total - secs * 1000)
        let days = floorDiv(secs, 86_400)
        let secondOfDay = Int(secs - days * 86_400)
        let (y, m, d) = civilFromDays(Int(days))
        let hh = secondOfDay / 3600
        let mm = (secondOfDay % 3600) / 60
        let ss = secondOfDay % 60
        return "\(pad(y, 4))-\(pad(m, 2))-\(pad(d, 2))T\(pad(hh, 2)):\(pad(mm, 2)):\(pad(ss, 2)).\(pad(ms, 3))Z"
    }

    /// Parses `YYYY-MM-DD`, `YYYY-MM-DDTHH:MM[:SS[.fff]]` with an optional
    /// `Z` or `±HH:MM` offset. A value with no offset is read as UTC.
    public static func date(from string: String) -> Date? {
        let chars = Array(string.trimmingCharacters(in: .whitespacesAndNewlines).utf8)
        var i = 0

        func digits(_ count: Int) -> Int? {
            guard i + count <= chars.count else { return nil }
            var value = 0
            for k in 0..<count {
                let c = chars[i + k]
                guard c >= 48, c <= 57 else { return nil }
                value = value * 10 + Int(c - 48)
            }
            i += count
            return value
        }
        func expect(_ c: UInt8) -> Bool {
            guard i < chars.count, chars[i] == c else { return false }
            i += 1
            return true
        }

        guard let year = digits(4), expect(45), let month = digits(2), expect(45), let day = digits(2) else {
            return nil
        }
        guard (1...12).contains(month), (1...31).contains(day) else { return nil }
        var hour = 0, minute = 0, second = 0, millis = 0, offsetSeconds = 0

        if i < chars.count, chars[i] == 84 || chars[i] == 32 { // "T" or space
            i += 1
            guard let h = digits(2), expect(58), let mi = digits(2) else { return nil }
            hour = h
            minute = mi
            if expect(58) {
                guard let s = digits(2) else { return nil }
                second = s
                if i < chars.count, chars[i] == 46 || chars[i] == 44 { // "." or ","
                    i += 1
                    var fraction = 0
                    var count = 0
                    while i < chars.count, chars[i] >= 48, chars[i] <= 57 {
                        if count < 3 {
                            fraction = fraction * 10 + Int(chars[i] - 48)
                            count += 1
                        }
                        i += 1
                    }
                    guard count > 0 else { return nil }
                    while count < 3 {
                        fraction *= 10
                        count += 1
                    }
                    millis = fraction
                }
            }
            guard hour < 24, minute < 60, second < 61 else { return nil }
            if i < chars.count {
                let c = chars[i]
                if c == 90 || c == 122 { // Z
                    i += 1
                } else if c == 43 || c == 45 { // + or -
                    let sign = c == 43 ? 1 : -1
                    i += 1
                    guard let oh = digits(2) else { return nil }
                    _ = expect(58)
                    let om = digits(2) ?? 0
                    offsetSeconds = sign * (oh * 3600 + om * 60)
                }
            }
        }
        guard i == chars.count else { return nil }

        let days = Int64(daysFromCivil(year, month, day))
        let secs = days * 86_400 + Int64(hour * 3600 + minute * 60 + second) - Int64(offsetSeconds)
        return date(milliseconds: secs * 1000 + Int64(millis))
    }

    // MARK: Civil calendar (proleptic Gregorian, UTC)

    static func daysFromCivil(_ year: Int, _ month: Int, _ day: Int) -> Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    static func civilFromDays(_ days: Int) -> (Int, Int, Int) {
        let z = days + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let doe = z - era * 146_097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146_096) / 365
        let y = yoe + era * 400
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        return (m <= 2 ? y + 1 : y, m, d)
    }

    private static func floorDiv(_ a: Int64, _ b: Int64) -> Int64 {
        let q = a / b
        return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q
    }

    private static func pad(_ value: Int, _ width: Int) -> String {
        let s = String(abs(value))
        let padded = s.count >= width ? s : String(repeating: "0", count: width - s.count) + s
        return value < 0 ? "-" + padded : padded
    }
}

extension Date {
    /// Now, rounded to a whole millisecond so it round-trips through JSON.
    public static var nowMillis: Date { ISO8601Millis.normalized(Date()) }
}
