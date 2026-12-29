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

    public init() {}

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
        default:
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
        default:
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

    public func isAnswered(_ question: OnboardingQuestionKey) -> Bool {
        func has(_ s: String) -> Bool { !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        switch question {
        case .identity: return has(identity)
        case .fiveBiggest: return fiveBiggest.contains(where: has)
        case .innerGoals: return [spiritual, mental, physical, emotional].contains(where: has)
        case .leavingBehind: return has(leavingBehind)
        case .currentRoutine: return [health, fitness, nutrition, sleep].contains(where: has)
        case .careerGoals: return has(careerGoals) || revenueTarget != nil
        }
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
