import Foundation

/// Prompts for the optional AI features and tolerant parsers for the
/// replies. Every reply becomes an editable preview; nothing is written
/// until the user accepts it.
public enum PlannerPrompts {
    public static let system = """
    You are a planning assistant inside \(Brand.appName), a personal operating system for one calendar year. \
    The user's life is organized in five areas: body, business, brain, bank, being. \
    Be concrete and action-oriented: every item should be something a person can start this week. \
    Answer with a single JSON object that matches the requested shape exactly, with no commentary and no Markdown.
    """

    // MARK: Onboarding draft

    public static func onboardingDraft(answers: OnboardingAnswers, year: Int) -> String {
        let headline = answers.fiveBiggest.enumerated()
            .filter { !$0.element.trimmingCharacters(in: .whitespaces).isEmpty }
            .map { "\($0.offset + 1). \($0.element)" }
            .joined(separator: "\n")
        return """
        Build the first draft of my \(year) plan from my answers.

        Who I am becoming by December 31, \(year):
        \(answers.identity)

        My five biggest accomplishments for \(year) (numbered; refer to them by number):
        \(headline.isEmpty ? "(none given)" : headline)

        Spiritual: \(answers.spiritual)
        Mental: \(answers.mental)
        Physical: \(answers.physical)
        Emotional: \(answers.emotional)
        Leaving behind in \(year - 1): \(answers.leavingBehind)
        Current routine. Health: \(answers.health). Fitness: \(answers.fitness). Nutrition: \(answers.nutrition). Sleep: \(answers.sleep).
        Business or career goals: \(answers.careerGoals)\(answers.revenueTarget.map { " (revenue target \(NSDecimalNumber(decimal: $0).stringValue))" } ?? "")

        Return this JSON shape:
        {
          "quarterlyGoals": [ { "goal": <number 1-5 of the accomplishment it serves>, "quarter": <1-4>, "title": string, "area": "body|business|brain|bank|being" } ],
          "monthlyObjectives": [ { "month": <1-12>, "title": string, "area": "body|business|brain|bank|being", "goal": <number 1-5 or null> } ],
          "weeklyPriorities": [ { "title": string, "area": "body|business|brain|bank|being", "goal": <number 1-5 or null> } ]
        }
        Give one quarterly goal per accomplishment per quarter, two or three monthly objectives per month, and at most five weekly priorities for the first week.
        """
    }

    struct OnboardingReply: Decodable {
        struct Quarterly: Decodable {
            var goal: Int?
            var quarter: Int?
            var title: String
            var area: String?
        }
        struct Objective: Decodable {
            var month: Int?
            var title: String
            var area: String?
            var goal: Int?
        }
        struct Priority: Decodable {
            var title: String
            var area: String?
            var goal: Int?
        }
        var quarterlyGoals: [Quarterly]?
        var monthlyObjectives: [Objective]?
        var weeklyPriorities: [Priority]?
    }

    /// Merges an AI reply into a template draft: headline goals, budget and
    /// funding stay from the template; quarterly goals, objectives and
    /// priorities come from the AI where it gave them.
    public static func applyOnboardingReply(_ text: String, to base: PlanDraft, weekStart: Date) throws -> PlanDraft {
        let reply: OnboardingReply = try decodeReply(text)
        var draft = base
        let headline = base.headlineGoals
        func goalID(_ number: Int?) -> UUID? {
            guard let n = number, n >= 1, n <= headline.count else { return nil }
            return headline[n - 1].id
        }
        func area(_ raw: String?, goal: Int?) -> LifeArea {
            if let raw, let a = LifeArea(loose: raw) { return a }
            if let n = goal, n >= 1, n <= headline.count { return headline[n - 1].area }
            return .being
        }
        if let quarterly = reply.quarterlyGoals, !quarterly.isEmpty {
            draft.quarterlyGoals = quarterly.enumerated().compactMap { i, q in
                let title = q.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { return nil }
                return GoalDraft(title: title, area: area(q.area, goal: q.goal), horizon: .quarterly,
                                 quarter: min(max(q.quarter ?? 1, 1), 4), parentID: goalID(q.goal), sortOrder: i)
            }
        }
        if let objectives = reply.monthlyObjectives, !objectives.isEmpty {
            draft.monthlyObjectives = objectives.enumerated().compactMap { i, o in
                let title = o.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { return nil }
                let month = min(max(o.month ?? 1, 1), 12)
                let parent = goalID(o.goal)
                let quarterly = draft.quarterlyGoals.first {
                    $0.parentID == parent && $0.quarter == PlanCalendar.quarter(ofMonth: month)
                }
                return ObjectiveDraft(title: title, month: month, area: area(o.area, goal: o.goal),
                                      goalID: quarterly?.id ?? parent, sortOrder: i)
            }
        }
        if let priorities = reply.weeklyPriorities, !priorities.isEmpty {
            draft.weeklyPriorities = priorities.prefix(5).enumerated().compactMap { i, p in
                let title = p.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty else { return nil }
                return PriorityDraft(title: title, area: area(p.area, goal: p.goal), goalID: goalID(p.goal),
                                     weekStart: weekStart, sortOrder: i)
            }
            let priorityIDs = Set(draft.weeklyPriorities.map(\.id))
            draft.dailyActions.removeAll { $0.priorityID != nil && !priorityIDs.contains($0.priorityID!) }
        }
        return draft
    }

    // MARK: Suggestions

    public struct Suggestion: Sendable, Hashable, Identifiable {
        public var id = UUID()
        public var title: String
        public var detail: String
        public var area: LifeArea
        public var goalTitle: String?
    }

    struct SuggestionReply: Decodable {
        struct Item: Decodable {
            var title: String
            var detail: String?
            var area: String?
            var goal: String?
        }
        var items: [Item]
    }

    public static func weeklyPriorities(goals: [(title: String, area: LifeArea, progress: Double)], weekLabel: String, unfinished: [String]) -> String {
        """
        Suggest up to five priorities for the week of \(weekLabel).

        My active goals (with progress 0-100%):
        \(goals.map { "- [\($0.area.rawValue)] \($0.title) (\(Int($0.progress * 100))%)" }.joined(separator: "\n"))

        Unfinished from last week:
        \(unfinished.isEmpty ? "(nothing)" : unfinished.map { "- \($0)" }.joined(separator: "\n"))

        Return: { "items": [ { "title": string, "detail": string, "area": "body|business|brain|bank|being", "goal": <exact goal title or null> } ] }
        """
    }

    public static func monthlyObjectives(goals: [(title: String, area: LifeArea)], month: Int, year: Int) -> String {
        """
        Suggest three to six objectives for \(PlanCalendar.monthName(month)) \(year).

        Goals for this quarter and year:
        \(goals.map { "- [\($0.area.rawValue)] \($0.title)" }.joined(separator: "\n"))

        Return: { "items": [ { "title": string, "detail": string, "area": "body|business|brain|bank|being", "goal": <exact goal title or null> } ] }
        """
    }

    public static func parseSuggestions(_ text: String) throws -> [Suggestion] {
        let reply: SuggestionReply = try decodeReply(text)
        return reply.items.compactMap { item in
            let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return nil }
            return Suggestion(title: title, detail: item.detail ?? "",
                              area: item.area.flatMap(LifeArea.init(loose:)) ?? .being,
                              goalTitle: item.goal)
        }
    }

    // MARK: Budget estimate

    public struct BudgetEstimate: Sendable, Hashable, Identifiable {
        public var id = UUID()
        public var name: String
        public var category: BudgetCategory
        public var kind: BudgetKind
        public var monthlyAmount: Decimal
        public var notes: String
    }

    struct BudgetReply: Decodable {
        struct Item: Decodable {
            var name: String
            var category: BudgetCategory?
            var kind: BudgetKind?
            var monthlyAmount: Money?
            var notes: String?
        }
        var items: [Item]
    }

    public static func budgetEstimate(description: String, currencyCode: String, location: String) -> String {
        """
        Price this dream life as monthly budget lines in \(currencyCode)\(location.isEmpty ? "" : " for someone living in \(location)").

        The dream life:
        \(description)

        Return: { "items": [ { "name": string, "category": "housing|transport|food|health|business|education|travel|giving|savings|debt|lifestyle|other", "kind": "expense|savingsGoal|debtPayoff", "monthlyAmount": "<number as a string>", "notes": string } ] }
        Use realistic, middle-of-the-range prices. For yearly costs such as trips, give the yearly total divided by 12.
        """
    }

    public static func parseBudgetEstimate(_ text: String) throws -> [BudgetEstimate] {
        let reply: BudgetReply = try decodeReply(text)
        return reply.items.compactMap { item in
            let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            let amount = item.monthlyAmount?.value ?? 0
            return BudgetEstimate(name: name, category: item.category ?? .other,
                                  kind: item.kind == .income ? .expense : (item.kind ?? .expense),
                                  monthlyAmount: max(0, BudgetMath.rounded(amount)), notes: item.notes ?? "")
        }
    }

    // MARK: Review summary

    public struct ReviewSummary: Sendable, Hashable {
        public var summary: String
        public var wins: String
        public var lessons: String
        public var adjustments: String
    }

    struct ReviewReply: Decodable {
        var summary: String?
        var wins: [String]?
        var lessons: [String]?
        var adjustments: [String]?
    }

    public static func reviewSummary(kind: ReviewKind, periodLabel: String, completed: [String], missed: [String], notes: [String]) -> String {
        """
        Summarize my \(kind.displayName.lowercased()) review for \(periodLabel).

        Completed actions:
        \(completed.isEmpty ? "(none)" : completed.prefix(200).map { "- \($0)" }.joined(separator: "\n"))

        Planned but not done:
        \(missed.isEmpty ? "(none)" : missed.prefix(100).map { "- \($0)" }.joined(separator: "\n"))

        My notes:
        \(notes.isEmpty ? "(none)" : notes.map { "- \($0)" }.joined(separator: "\n"))

        Return: { "summary": "<three or four sentences>", "wins": [string], "lessons": [string], "adjustments": [string] }
        """
    }

    public static func parseReviewSummary(_ text: String) throws -> ReviewSummary {
        let reply: ReviewReply = try decodeReply(text)
        func lines(_ list: [String]?) -> String { (list ?? []).map { "• \($0)" }.joined(separator: "\n") }
        return ReviewSummary(summary: reply.summary ?? "", wins: lines(reply.wins),
                             lessons: lines(reply.lessons), adjustments: lines(reply.adjustments))
    }

    // MARK: Parsing

    public enum ReplyError: Error, LocalizedError, Equatable {
        case noJSON
        case unexpectedShape(String)

        public var errorDescription: String? {
            switch self {
            case .noJSON: "The AI's reply didn't contain JSON. Try again, or add the items by hand."
            case .unexpectedShape(let detail): "The AI's reply wasn't in the expected shape (\(detail)). Try again, or add the items by hand."
            }
        }
    }

    static func decodeReply<T: Decodable>(_ text: String) throws -> T {
        guard let json = JSONExtractor.firstObject(in: text), let data = json.data(using: .utf8) else {
            throw ReplyError.noJSON
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch let error as DecodingError {
            throw ReplyError.unexpectedShape(ArchiveCodec.describe(error))
        }
    }
}
