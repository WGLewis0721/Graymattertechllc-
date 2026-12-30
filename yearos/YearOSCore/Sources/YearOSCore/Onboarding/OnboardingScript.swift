import Foundation

/// Stable keys under which each answer is stored verbatim.
///
/// The earlier six-question script stored some answers under several keys
/// (`fiveBiggest.1`…`5`, `routine.health`…). Those keys are still read and
/// written, so saved plans keep every word.
public enum AnswerKey {
    // Kept from the six-question script.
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

    // Added with the twenty-question script.
    /// Question 2 as one text, one accomplishment per line. Stored as `fiveBiggest.1`…`5`.
    public static let fiveBiggest = "fiveBiggest"
    public static let visionWhy = "vision.why"
    public static let standing = "standing"
    public static let identityWords = "identity.words"
    public static let identityBelief = "identity.belief"
    public static let standards = "standards"
    public static let currentWork = "career.current"
    public static let brand = "brand"
    public static let routine = "routine"
    public static let moneyNow = "bank.now"
    public static let priceTag = "bank.priceTag"
    public static let funding = "bank.funding"
    public static let tuesday = "tuesday"
    public static let comeback = "comeback"

    /// Keys whose text lives only in `OnboardingAnswers.extra`.
    public static let extraKeys: [String] = [
        visionWhy, standing, identityWords, identityBelief, standards, currentWork, brand, routine,
        moneyNow, priceTag, funding, tuesday, comeback
    ]

    /// Every key that is stored as its own answer.
    public static var all: [String] {
        [identity] + (1...5).map(biggest) + [spiritual, mental, physical, emotional, leavingBehind,
                                            health, fitness, nutrition, sleep, career, revenueTarget] + extraKeys
    }

    // Planner pages keep their editable text as answers too.
    public static func pillarTarget(_ area: LifeArea) -> String { "pillar.\(area.rawValue).target" }
    public static func pillarStandard(_ area: LifeArea) -> String { "pillar.\(area.rawValue).standard" }
    public static func pillarNow(_ area: LifeArea) -> String { "pillar.\(area.rawValue).now" }
    public static let tuesdaySchedule = "tuesday.schedule"
    public static func quarterTheme(_ quarter: Int) -> String { "quarter.\(quarter).theme" }
}

public struct OnboardingField: Sendable, Hashable, Identifiable {
    public var key: String
    public var label: String
    public var placeholder: String
    public var id: String { key }

    public init(key: String, label: String, placeholder: String) {
        self.key = key
        self.label = label
        self.placeholder = placeholder
    }
}

/// One onboarding screen: a section label, a serif question, a helper line
/// and one open answer, beside a photograph.
public struct OnboardingQuestion: Sendable, Hashable, Identifiable {
    public enum AnswerFace: Sendable, Hashable {
        /// 16 pt sans: most answers.
        case sans
        /// 18 pt serif: answers about identity.
        case serif
    }

    public var number: Int
    /// The answer key this screen writes.
    public var key: String
    /// The section label shown above the question, such as "The Vision".
    public var section: String
    public var prompt: String
    public var helper: String
    /// Text the answer starts with, such as "I want to become,". Empty uses `placeholder`.
    public var starter: String
    public var placeholder: String
    /// Name of the photograph shown beside the question.
    public var photo: String
    public var answerFace: AnswerFace
    /// An optional second, smaller field under the answer.
    public var amountField: OnboardingField?

    public var id: String { key }

    /// The first value to put in the field when nothing has been written yet.
    public var initialText: String { starter.isEmpty ? "" : starter + " " }

    /// Whether `text` says anything beyond the starter phrase.
    public func isMeaningful(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return false }
        return trimmed != starter.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// The twenty questions, in order. The year is interpolated from the plan.
public enum OnboardingScript {
    public static let questionCount = 20

    public static func questions(year: Int, neutralWording: Bool) -> [OnboardingQuestion] {
        let who = neutralWording ? "the person" : "the woman"
        let she = neutralWording ? "you" : "she"
        let prior = year - 1
        func q(_ number: Int, _ key: String, _ section: String, _ prompt: String, _ helper: String,
               starter: String = "", placeholder: String = "Write freely. A few honest lines are enough.",
               photo: String, face: OnboardingQuestion.AnswerFace = .sans,
               amount: OnboardingField? = nil) -> OnboardingQuestion {
            OnboardingQuestion(number: number, key: key, section: section, prompt: prompt, helper: helper,
                               starter: starter, placeholder: placeholder, photo: photo, answerFace: face,
                               amountField: amount)
        }
        return [
            q(1, AnswerKey.identity, "The Vision",
              "Describe \(who) you want to become by December 31, \(year).",
              neutralWording ? "How do you live, think, work and carry yourself?"
                             : "How does she live, think, work and carry herself?",
              starter: "I want to become,", photo: "q01-vision", face: .serif),
            q(2, AnswerKey.fiveBiggest, "The Vision",
              "What are the five biggest things you want to accomplish in \(year)?",
              "One per line works well. Big, small, private: all of it counts.",
              photo: "q02-five"),
            q(3, AnswerKey.visionWhy, "The Vision",
              "Why does \(year) have to be different?",
              "Name what changes, for you and for the people you love, when you keep these promises.",
              starter: "\(year) has to be different because", photo: "q03-why"),
            q(4, AnswerKey.leavingBehind, "The Expiration List",
              "What are you leaving behind in \(prior)?",
              "Habits, excuses, behaviors, beliefs or situations.",
              starter: "In \(prior) I'm leaving behind", photo: "q04-leaving"),
            q(5, AnswerKey.standing, "The Expiration List",
              "What has been standing between you and that life?",
              "Be honest and kind. Name it, so you can plan around it.",
              placeholder: "Time, money, fear, people, habits. One per line.", photo: "q05-standing"),
            q(6, AnswerKey.identityWords, "Identity",
              "Which three words describe \(who) you are becoming?",
              "Say them out loud. If they feel a size too big, they fit.",
              placeholder: "Disciplined. Radiant. Generous.", photo: "q06-identity", face: .serif),
            q(7, AnswerKey.identityBelief, "Identity",
              neutralWording ? "What will you believe about yourself in December that you are still learning to believe?"
                             : "What does she believe about herself that you are still learning to believe?",
              "Write it as a sentence you could read every morning.",
              starter: "I am", photo: "q06-identity", face: .serif),
            q(8, AnswerKey.standards, "The Standard",
              "What standards will you keep, no matter how the week goes?",
              "Small, specific, non-negotiable. Each one becomes a pillar's standard.",
              placeholder: "I pray before I touch my phone.\nI never miss two workouts in a row.", photo: "q08-standards"),
            q(9, AnswerKey.currentWork, "Business",
              "What do you currently do for a living?",
              "Include the skills, expertise, professional experience or knowledge you already have.",
              photo: "q09-business"),
            q(10, AnswerKey.career, "Business",
              "What do you want your work to look like by December 31, \(year)?",
              "Roles, launches, clients, revenue. Add a revenue target if you have one.",
              placeholder: "Lead my own firm. Sign ten clients. Ten-thousand-dollar months.", photo: "q10-work",
              amount: OnboardingField(key: AnswerKey.revenueTarget, label: "Revenue target for \(year), optional",
                                      placeholder: "120,000")),
            q(11, AnswerKey.brand, "Brand",
              "What do you want to be known for?",
              "Picture the room you walk into. What do they already know about you?",
              starter: "I want to be known for", photo: "q11-brand"),
            q(12, AnswerKey.routine, "Body",
              "What do your health, fitness, nutrition and sleep look like right now?",
              "Describe an honest week, not your best one. This is your starting line.",
              placeholder: "I walk on weekends, skip breakfast and sleep about six hours.", photo: "q12-body"),
            q(13, AnswerKey.physical, "Body",
              "What do you want your body to feel like, and be able to do, by December?",
              "Strength, energy, a race, a feeling. Numbers help, and so does joy.",
              placeholder: "Run a half marathon. Lift twice a week. Wake up rested.", photo: "q13-strength"),
            q(14, AnswerKey.mental, "Brain",
              "What do you want to learn, read or master in \(year)?",
              "Books, a language, a certification, a skill that pays.",
              placeholder: "Read 24 books. Finish my certification.", photo: "q14-brain"),
            q(15, AnswerKey.spiritual, "Being",
              "What are your spiritual and emotional goals for \(year)?",
              "Faith, prayer, therapy, rest, relationships: whatever keeps \(she == "she" ? "her" : "you") whole.",
              placeholder: "Pray every morning. Therapy twice a month. A real Sabbath.", photo: "q15-being"),
            q(16, AnswerKey.moneyNow, "Bank",
              "Where does your money stand today?",
              "Income, savings, debt. Round numbers are fine, and no one sees this but you.",
              placeholder: "About $6,000 a month coming in, $3,000 saved, $8,000 on cards.", photo: "q16-bank"),
            q(17, AnswerKey.priceTag, "Bank",
              "What does the life you want cost each month?",
              "Home, car, travel, giving, help at home. Price the life, not the wish.",
              placeholder: "Home $3,200\nCar $600\nTrips $500\nGiving $300", photo: "q17-pricetag"),
            q(18, AnswerKey.funding, "Bank",
              "Where will that money come from?",
              "Salary, clients, products, a raise, investments. Name each source.",
              placeholder: "My salary\nThree retainer clients\nA digital product in the spring", photo: "q18-funding"),
            q(19, AnswerKey.tuesday, "An Ordinary Tuesday",
              "Walk through an ordinary Tuesday in December \(year).",
              "Hour by hour, from waking to sleep. Ordinary days build the year.",
              placeholder: "5:30 Wake, pray, journal\n6:15 Pilates\n8:00 Deep work", photo: "q19-tuesday"),
            q(20, AnswerKey.comeback, "The Return",
              "When a week goes sideways, what brings you back?",
              "Plan the comeback now, while you're calm. A missed day is information, not a verdict.",
              starter: "When I fall off, I", photo: "q20-return")
        ]
    }

    /// The question text stored next to each verbatim answer.
    public static func questionText(forAnswerKey key: String, year: Int, neutralWording: Bool) -> String {
        let all = questions(year: year, neutralWording: neutralWording)
        if let question = all.first(where: { $0.key == key }) { return question.prompt }
        if key.hasPrefix("fiveBiggest."), let q = all.first(where: { $0.key == AnswerKey.fiveBiggest }) {
            return q.prompt
        }
        if key == AnswerKey.revenueTarget, let q = all.first(where: { $0.key == AnswerKey.career }),
           let field = q.amountField {
            return "\(q.prompt) — \(field.label)"
        }
        switch key {
        case AnswerKey.emotional: return "What are your emotional goals for \(year)?"
        case AnswerKey.health: return "Your current routine — Health"
        case AnswerKey.fitness: return "Your current routine — Fitness"
        case AnswerKey.nutrition: return "Your current routine — Nutrition"
        case AnswerKey.sleep: return "Your current routine — Sleep"
        default: return key
        }
    }

    // MARK: Resuming

    /// Steps saved by the twenty-question flow are offset by this, so a draft
    /// saved by the six-question flow (steps 0…7) can be told apart and mapped.
    public static let stepOffset = 100

    /// 0 is the cover, 1…20 the questions, 21 the ready screen.
    public static var readyStep: Int { questionCount + 1 }

    public static func storedValue(forStep step: Int) -> Int { stepOffset + step }

    /// The step to resume on from a saved value, mapping the six-question
    /// flow's steps onto the matching new questions.
    public static func resumeStep(fromStored stored: Int) -> Int {
        if stored >= stepOffset { return min(max(stored - stepOffset, 0), readyStep) }
        switch stored {
        case ..<1: return 0
        case 1: return 1     // identity
        case 2: return 2     // five biggest
        case 3: return 13    // inner goals → body goals
        case 4: return 4     // leaving behind
        case 5: return 12    // current routine
        case 6: return 10    // career
        default: return readyStep
        }
    }
}
