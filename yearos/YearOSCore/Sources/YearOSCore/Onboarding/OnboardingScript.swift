import Foundation

public enum OnboardingQuestionKey: String, CaseIterable, Codable, Sendable, Identifiable {
    case identity, fiveBiggest, innerGoals, leavingBehind, currentRoutine, careerGoals
    public var id: String { rawValue }
}

/// Stable keys under which each answer is stored verbatim.
public enum AnswerKey {
    public static let identity = "identity"
    public static func biggest(_ index: Int) -> String { "fiveBiggest.\(index)" }
    public static let spiritual = "innerGoals.spiritual"
    public static let mental = "innerGoals.mental"
    public static let physical = "innerGoals.physical"
    public static let emotional = "innerGoals.emotional"
    public static let leavingBehind = "leavingBehind"
    public static let health = "routine.health"
    public static let fitness = "routine.fitness"
    public static let nutrition = "routine.nutrition"
    public static let sleep = "routine.sleep"
    public static let career = "career"
    public static let revenueTarget = "career.revenueTarget"

    public static var all: [String] {
        [identity] + (1...5).map(biggest) + [spiritual, mental, physical, emotional, leavingBehind,
                                            health, fitness, nutrition, sleep, career, revenueTarget]
    }

    public static func question(for answerKey: String) -> OnboardingQuestionKey {
        if answerKey.hasPrefix("fiveBiggest") { return .fiveBiggest }
        if answerKey.hasPrefix("innerGoals") { return .innerGoals }
        if answerKey.hasPrefix("routine") { return .currentRoutine }
        if answerKey.hasPrefix("career") { return .careerGoals }
        if answerKey == leavingBehind { return .leavingBehind }
        return .identity
    }
}

public struct OnboardingField: Sendable, Hashable, Identifiable {
    public var key: String
    public var label: String
    public var placeholder: String
    public var id: String { key }
}

public struct OnboardingQuestion: Sendable, Identifiable {
    public enum Layout: Sendable, Equatable {
        case longText
        case numbered
        case labeled
        case longTextWithAmount
    }

    public var key: OnboardingQuestionKey
    public var number: Int
    public var prompt: String
    public var helper: String
    public var layout: Layout
    public var fields: [OnboardingField]
    public var amountField: OnboardingField?

    public var id: String { key.rawValue }
}

/// The guided prompt sequence, in order. The year is interpolated from the
/// plan; the prior year appears in the "leaving behind" prompt.
public enum OnboardingScript {
    public static func questions(year: Int, neutralWording: Bool) -> [OnboardingQuestion] {
        let who = neutralWording ? "the person" : "the woman"
        return [
            OnboardingQuestion(
                key: .identity, number: 1,
                prompt: "Describe \(who) you want to become by December 31, \(year).",
                helper: "Write in the present tense, as if it is already true. How do you spend a morning? What do you decide quickly? What do you no longer tolerate?",
                layout: .longText,
                fields: [OnboardingField(key: AnswerKey.identity, label: "Who I am becoming",
                                         placeholder: "By December 31, \(year), I am…")]
            ),
            OnboardingQuestion(
                key: .fiveBiggest, number: 2,
                prompt: "What are the five biggest things you want to accomplish in \(year)?",
                helper: "Make each one concrete enough that you will know when it is done. Numbers help: “Save $10,000” beats “save more.”",
                layout: .numbered,
                fields: (1...5).map {
                    OnboardingField(key: AnswerKey.biggest($0), label: "Accomplishment \($0)",
                                    placeholder: placeholderForBiggest($0))
                }
            ),
            OnboardingQuestion(
                key: .innerGoals, number: 3,
                prompt: "What are your spiritual, mental, physical, and emotional goals for \(year)?",
                helper: "One honest goal for each. These become goals in Being, Brain and Body.",
                layout: .labeled,
                fields: [
                    OnboardingField(key: AnswerKey.spiritual, label: "Spiritual", placeholder: "Pray or meditate every morning"),
                    OnboardingField(key: AnswerKey.mental, label: "Mental", placeholder: "Read 24 books"),
                    OnboardingField(key: AnswerKey.physical, label: "Physical", placeholder: "Run a half marathon"),
                    OnboardingField(key: AnswerKey.emotional, label: "Emotional", placeholder: "Therapy twice a month and real boundaries")
                ]
            ),
            OnboardingQuestion(
                key: .leavingBehind, number: 4,
                prompt: "What are you leaving behind in \(year - 1)?",
                helper: "Habits, people, stories, spending. One per line works well: you can check them off in your annual review.",
                layout: .longText,
                fields: [OnboardingField(key: AnswerKey.leavingBehind, label: "Leaving behind",
                                         placeholder: "Snoozing my alarm\nSaying yes when I mean no\nImpulse spending")]
            ),
            OnboardingQuestion(
                key: .currentRoutine, number: 5,
                prompt: "What does your current health, fitness, nutrition, and sleep routine look like?",
                helper: "Describe what actually happens today, not what you wish happened. This is your starting line.",
                layout: .labeled,
                fields: [
                    OnboardingField(key: AnswerKey.health, label: "Health", placeholder: "Annual checkup, no supplements"),
                    OnboardingField(key: AnswerKey.fitness, label: "Fitness", placeholder: "Walks on weekends"),
                    OnboardingField(key: AnswerKey.nutrition, label: "Nutrition", placeholder: "Coffee for breakfast, takeout 3× a week"),
                    OnboardingField(key: AnswerKey.sleep, label: "Sleep", placeholder: "About 6 hours, phone in bed")
                ]
            ),
            OnboardingQuestion(
                key: .careerGoals, number: 6,
                prompt: "What are your business or career goals for \(year)?",
                helper: "Roles, launches, clients, revenue. Add a revenue target if you have one; it feeds your funding strategy.",
                layout: .longTextWithAmount,
                fields: [OnboardingField(key: AnswerKey.career, label: "Business or career goals",
                                         placeholder: "Launch my studio, sign 10 clients, get promoted")],
                amountField: OnboardingField(key: AnswerKey.revenueTarget, label: "Revenue target for \(year) (optional)",
                                             placeholder: "120000")
            )
        ]
    }

    /// The question text stored next to each verbatim answer.
    public static func questionText(forAnswerKey key: String, year: Int, neutralWording: Bool) -> String {
        let questionKey = AnswerKey.question(for: key)
        guard let question = questions(year: year, neutralWording: neutralWording).first(where: { $0.key == questionKey }) else {
            return key
        }
        let field = question.fields.first(where: { $0.key == key }) ?? question.amountField
        if question.fields.count > 1, let field {
            return "\(question.prompt) — \(field.label)"
        }
        if key == AnswerKey.revenueTarget, let field = question.amountField {
            return "\(question.prompt) — \(field.label)"
        }
        return question.prompt
    }

    static func placeholderForBiggest(_ index: Int) -> String {
        switch index {
        case 1: "Launch my business and sign 10 clients"
        case 2: "Save $10,000 for an emergency fund"
        case 3: "Run a half marathon"
        case 4: "Read 24 books"
        default: "Take a solo trip abroad"
        }
    }
}
