import Foundation

/// Everything the user typed during onboarding, verbatim.
public struct OnboardingAnswers: Codable, Sendable, Hashable {
    public var identity: String = ""
    public var fiveBiggest: [String] = Array(repeating: "", count: 5)
    public var spiritual: String = ""
    public var mental: String = ""
    public var physical: String = ""
    public var emotional: String = ""
    public var leavingBehind: String = ""
    public var health: String = ""
    public var fitness: String = ""
    public var nutrition: String = ""
    public var sleep: String = ""
    public var careerGoals: String = ""
    public var revenueTarget: Decimal?
    /// Answers to the questions added with the twenty-question script, by `AnswerKey`.
    public var extra: [String: String] = [:]

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case identity, fiveBiggest, spiritual, mental, physical, emotional, leavingBehind, health, fitness,
             nutrition, sleep, careerGoals, revenueTarget, extra
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        identity = try c.decodeIfPresent(String.self, forKey: .identity) ?? ""
        fiveBiggest = try c.decodeIfPresent([String].self, forKey: .fiveBiggest) ?? Array(repeating: "", count: 5)
        spiritual = try c.decodeIfPresent(String.self, forKey: .spiritual) ?? ""
        mental = try c.decodeIfPresent(String.self, forKey: .mental) ?? ""
        physical = try c.decodeIfPresent(String.self, forKey: .physical) ?? ""
        emotional = try c.decodeIfPresent(String.self, forKey: .emotional) ?? ""
        leavingBehind = try c.decodeIfPresent(String.self, forKey: .leavingBehind) ?? ""
        health = try c.decodeIfPresent(String.self, forKey: .health) ?? ""
        fitness = try c.decodeIfPresent(String.self, forKey: .fitness) ?? ""
        nutrition = try c.decodeIfPresent(String.self, forKey: .nutrition) ?? ""
        sleep = try c.decodeIfPresent(String.self, forKey: .sleep) ?? ""
        careerGoals = try c.decodeIfPresent(String.self, forKey: .careerGoals) ?? ""
        revenueTarget = try c.decodeIfPresent(Decimal.self, forKey: .revenueTarget)
        extra = try c.decodeIfPresent([String: String].self, forKey: .extra) ?? [:]
    }

    /// Question 2 as one text, one accomplishment per line.
    public var fiveBiggestText: String {
        get {
            var lines = fiveBiggest
            while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty { lines.removeLast() }
            return lines.joined(separator: "\n")
        }
        set {
            var lines = newValue.components(separatedBy: "\n")
            if lines.count > 5 {
                // Keep every word: extra lines join the fifth accomplishment.
                let rest = lines[4...].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                lines = Array(lines[0..<4]) + [rest.joined(separator: "; ")]
            }
            while lines.count < 5 { lines.append("") }
            fiveBiggest = lines
        }
    }

    /// Question 12's text, falling back to the four routine answers of the earlier script.
    public var routineText: String {
        let current = extra[AnswerKey.routine] ?? ""
        if !current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return current }
        let legacy: [(String, String)] = [("Health", health), ("Fitness", fitness), ("Nutrition", nutrition), ("Sleep", sleep)]
        return legacy.filter { !$0.1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { "\($0.0): \($0.1)" }
            .joined(separator: "\n")
    }

    /// Fills the new questions from answers saved by the earlier script, so
    /// nothing written before is lost. Questions with no earlier answer stay empty.
    public func migratedToTwentyQuestions() -> OnboardingAnswers {
        var next = self
        if (next.extra[AnswerKey.routine] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let joined = routineText
            if !joined.isEmpty { next.extra[AnswerKey.routine] = joined }
        }
        return next
    }

    public func text(_ key: String) -> String { value(forKey: key) }

    public func value(forKey key: String) -> String {
        switch key {
        case AnswerKey.identity: return identity
        case AnswerKey.spiritual: return spiritual
        case AnswerKey.mental: return mental
        case AnswerKey.physical: return physical
        case AnswerKey.emotional: return emotional
        case AnswerKey.leavingBehind: return leavingBehind
        case AnswerKey.health: return health
        case AnswerKey.fitness: return fitness
        case AnswerKey.nutrition: return nutrition
        case AnswerKey.sleep: return sleep
        case AnswerKey.career: return careerGoals
        case AnswerKey.revenueTarget:
            return revenueTarget.map { NSDecimalNumber(decimal: $0).stringValue } ?? ""
        case AnswerKey.fiveBiggest: return fiveBiggestText
        default:
            if let value = extra[key] { return value }
            if key.hasPrefix("fiveBiggest."), let index = Int(key.dropFirst("fiveBiggest.".count)),
               (1...5).contains(index) {
                return index <= fiveBiggest.count ? fiveBiggest[index - 1] : ""
            }
            return ""
        }
    }

    public mutating func setValue(_ value: String, forKey key: String) {
        switch key {
        case AnswerKey.identity: identity = value
        case AnswerKey.spiritual: spiritual = value
        case AnswerKey.mental: mental = value
        case AnswerKey.physical: physical = value
        case AnswerKey.emotional: emotional = value
        case AnswerKey.leavingBehind: leavingBehind = value
        case AnswerKey.health: health = value
        case AnswerKey.fitness: fitness = value
        case AnswerKey.nutrition: nutrition = value
        case AnswerKey.sleep: sleep = value
        case AnswerKey.career: careerGoals = value
        case AnswerKey.revenueTarget: revenueTarget = OnboardingAnswers.parseAmount(value)
        case AnswerKey.fiveBiggest: fiveBiggestText = value
        default:
            if AnswerKey.extraKeys.contains(key) {
                extra[key] = value
                return
            }
            if key.hasPrefix("fiveBiggest."), let index = Int(key.dropFirst("fiveBiggest.".count)),
               (1...5).contains(index) {
                while fiveBiggest.count < 5 { fiveBiggest.append("") }
                fiveBiggest[index - 1] = value
            }
        }
    }

    /// Reads "$120,000", "120k", "1.5m" or "120000" as a Decimal.
    public static func parseAmount(_ text: String) -> Decimal? {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        s = s.replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard !s.isEmpty else { return nil }
        var multiplier = Decimal(1)
        if s.hasSuffix("k") {
            multiplier = 1000
            s.removeLast()
        } else if s.hasSuffix("m") {
            multiplier = 1_000_000
            s.removeLast()
        }
        guard let value = Decimal(string: s, locale: Locale(identifier: "en_US_POSIX")), value >= 0 else { return nil }
        return value * multiplier
    }

    /// Whether a question has an answer beyond its starter phrase.
    public func isAnswered(_ question: OnboardingQuestion) -> Bool {
        if question.key == AnswerKey.fiveBiggest {
            return fiveBiggest.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        if question.key == AnswerKey.career, revenueTarget != nil { return true }
        if question.key == AnswerKey.routine { return question.isMeaningful(routineText) }
        return question.isMeaningful(value(forKey: question.key))
    }

    /// The answers carried into next year's onboarding as editable starting points.
    public var carryForward: OnboardingAnswers {
        var next = OnboardingAnswers()
        next.identity = identity
        next.leavingBehind = leavingBehind
        return next
    }

    /// The non-empty leaving-behind lines, used as a checklist in the annual review.
    public static func leavingBehindItems(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .map { line in
                var l = line
                for bullet in ["- ", "• ", "* ", "– "] where l.hasPrefix(bullet) {
                    l = String(l.dropFirst(bullet.count))
                }
                return l.trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty }
    }
}
