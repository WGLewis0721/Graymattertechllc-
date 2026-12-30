import Foundation

/// Turns onboarding answers into a complete plan without AI: headline goals
/// split across quarters, monthly objectives, first-week priorities, first
/// actions, a dream-life budget skeleton and a funding skeleton.
public enum PlanTemplateGenerator {
    static let phases: [(title: String, detail: String, share: Double)] = [
        ("Lay the foundation", "Decide the plan, set up the tools and take the first real steps.", 0.25),
        ("Build momentum", "Make it a routine and reach the halfway mark.", 0.5),
        ("Accelerate", "Push past three quarters and remove what slows you down.", 0.75),
        ("Finish strong", "Close it out and celebrate the finish.", 1.0)
    ]

    static let monthSteps = [
        "Plan the first steps for",
        "Keep the streak going on",
        "Review and hit this quarter's milestone for"
    ]

    static let fallbackAreas: [LifeArea] = [.business, .body, .bank, .brain, .being, .brand]

    public static func generate(
        from answers: OnboardingAnswers,
        year: Int,
        today: Date = Date(),
        calendar: PlanCalendar = .current
    ) -> PlanDraft {
        var draft = PlanDraft()

        // 1. Headline goals: the five biggest accomplishments.
        for (index, raw) in answers.fiveBiggest.enumerated() {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let area = AreaClassifier.infer(text) ?? fallbackAreas[index % fallbackAreas.count]
            let target = TargetExtractor.extract(text, ignoringYear: year)
            draft.headlineGoals.append(GoalDraft(
                title: TextShortener.short(text, limit: 120),
                detail: text.count > 120 ? text : "",
                area: area,
                horizon: .annual,
                targetMetric: target == nil ? "" : TextShortener.short(text, limit: 60),
                targetValue: target?.value,
                unit: target?.unit ?? "",
                isHeadline: true,
                sourceKey: AnswerKey.biggest(index + 1),
                sortOrder: index
            ))
        }

        // 2. Area goals from spiritual, mental, physical, emotional and career answers.
        let inner: [(String, LifeArea, String)] = [
            (answers.spiritual, .being, AnswerKey.spiritual),
            (answers.mental, .brain, AnswerKey.mental),
            (answers.physical, .body, AnswerKey.physical),
            (answers.emotional, .being, AnswerKey.emotional)
        ]
        var areaOrder = 0
        for (raw, area, key) in inner {
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { continue }
            let target = TargetExtractor.extract(text, ignoringYear: year)
            draft.areaGoals.append(GoalDraft(
                title: TextShortener.short(text, limit: 120),
                detail: text.count > 120 ? text : "",
                area: area, horizon: .annual,
                targetMetric: target == nil ? "" : TextShortener.short(text, limit: 60),
                targetValue: target?.value, unit: target?.unit ?? "",
                sourceKey: key, sortOrder: 100 + areaOrder
            ))
            areaOrder += 1
        }
        let career = answers.careerGoals.trimmingCharacters(in: .whitespacesAndNewlines)
        if !career.isEmpty || answers.revenueTarget != nil {
            let revenue = answers.revenueTarget.map { NSDecimalNumber(decimal: $0).doubleValue }
            let title = career.isEmpty
                ? "Reach \(formatWhole(answers.revenueTarget ?? 0)) in revenue"
                : TextShortener.short(career, limit: 120)
            draft.areaGoals.append(GoalDraft(
                title: title,
                detail: career.count > 120 ? career : "",
                area: .business, horizon: .annual,
                targetMetric: revenue == nil ? "" : "Revenue",
                targetValue: revenue, unit: revenue == nil ? "" : "$",
                sourceKey: AnswerKey.career, sortOrder: 100 + areaOrder
            ))
        }

        let brandText = answers.text(AnswerKey.brand).trimmingCharacters(in: .whitespacesAndNewlines)
        if brandText.count > 3 {
            let cleaned = brandText.replacingOccurrences(of: "I want to be known for", with: "Be known for")
            draft.areaGoals.append(GoalDraft(
                title: TextShortener.short(cleaned, limit: 120),
                detail: brandText.count > 120 ? brandText : "",
                area: .brand, horizon: .annual,
                sourceKey: AnswerKey.brand, sortOrder: 100 + areaOrder + 1
            ))
        }

        // 3. Quarterly goals for every headline goal.
        for goal in draft.headlineGoals {
            let short = TextShortener.short(goal.title)
            for (q, phase) in phases.enumerated() {
                draft.quarterlyGoals.append(GoalDraft(
                    title: "\(phase.title): \(short)",
                    detail: phase.detail,
                    area: goal.area,
                    horizon: .quarterly,
                    quarter: q + 1,
                    parentID: goal.id,
                    targetMetric: goal.targetMetric,
                    targetValue: goal.targetValue.map { ($0 * phase.share).rounded() },
                    unit: goal.unit,
                    sortOrder: goal.sortOrder * 10 + q
                ))
            }
        }

        // 4. Monthly objectives: one per headline goal per month, linked to
        //    that quarter's goal. With no headline goals, one placeholder per
        //    area per month so the calendar is never blank.
        for month in 1...12 {
            let quarter = PlanCalendar.quarter(ofMonth: month)
            let step = monthSteps[(month - 1) % 3]
            if draft.headlineGoals.isEmpty {
                for (i, area) in LifeArea.allCases.enumerated() {
                    draft.monthlyObjectives.append(ObjectiveDraft(
                        title: "Choose one \(area.displayName) objective for \(PlanCalendar.monthName(month))",
                        month: month, area: area, sortOrder: i
                    ))
                }
            } else {
                for (i, goal) in draft.headlineGoals.enumerated() {
                    let quarterly = draft.quarterlyGoals.first { $0.parentID == goal.id && $0.quarter == quarter }
                    draft.monthlyObjectives.append(ObjectiveDraft(
                        title: "\(step) \(TextShortener.short(goal.title, limit: 50))",
                        month: month, area: goal.area, goalID: quarterly?.id ?? goal.id, sortOrder: i
                    ))
                }
            }
        }

        // 5. First-week priorities and first-day actions.
        let startDay = calendar.planStartDay(year: year, today: today)
        let weekStart = calendar.weekStart(of: startDay)
        for (i, goal) in draft.headlineGoals.prefix(5).enumerated() {
            draft.weeklyPriorities.append(PriorityDraft(
                title: "Kick off: \(TextShortener.short(goal.title, limit: 50))",
                area: goal.area, goalID: goal.id, weekStart: weekStart, sortOrder: i
            ))
        }
        if draft.weeklyPriorities.count < 3 {
            draft.weeklyPriorities.append(PriorityDraft(
                title: "Read my identity statement every morning",
                area: .being, weekStart: weekStart, sortOrder: draft.weeklyPriorities.count
            ))
        }
        for (i, priority) in draft.weeklyPriorities.enumerated() {
            draft.dailyActions.append(ActionDraft(
                title: priority.goalID == nil
                    ? "Read my identity statement out loud"
                    : "First step: \(priority.title.replacingOccurrences(of: "Kick off: ", with: ""))",
                area: priority.area, date: startDay, priorityID: priority.id, goalID: priority.goalID,
                estimatedMinutes: priority.goalID == nil ? 5 : 30, sortOrder: i
            ))
        }
        let todayStart = calendar.startOfDay(today)
        if todayStart < calendar.yearRange(year).lowerBound {
            let prep = [
                ("Read my identity statement out loud", LifeArea.being, 5),
                ("Pick my top priority for the first week of \(year)", LifeArea.business, 15),
                ("Block an hour on January 1 to plan the month", LifeArea.brain, 10)
            ]
            for (i, item) in prep.enumerated() {
                draft.dailyActions.append(ActionDraft(
                    title: item.0, area: item.1, date: todayStart, estimatedMinutes: item.2, sortOrder: 100 + i
                ))
            }
        }

        // 6. Budget skeleton: dream-life categories at zero, ready to price.
        let budget: [(String, BudgetCategory, BudgetKind, String)] = [
            ("Dream home (rent or mortgage)", .housing, .expense, "Where do you live in your dream year?"),
            ("Car and getting around", .transport, .expense, ""),
            ("Groceries and dining out", .food, .expense, ""),
            ("Wellness: gym, therapy, skincare", .health, .expense, ""),
            ("Business tools and help", .business, .expense, ""),
            ("Courses and coaching", .education, .expense, ""),
            ("Trips", .travel, .expense, "Total for the year ÷ 12"),
            ("Giving", .giving, .expense, ""),
            ("Savings and investing", .savings, .savingsGoal, ""),
            ("Debt payoff", .debt, .debtPayoff, ""),
            ("Wardrobe, beauty and fun", .lifestyle, .expense, "")
        ]
        draft.budgetItems = budget.enumerated().map { i, row in
            BudgetDraft(name: row.0, category: row.1, kind: row.2, monthlyAmount: 0, isDreamLife: true,
                        notes: row.3, sortOrder: i)
        }

        // 6b. Price the life from question 17, where it names amounts.
        let priced = PriceTagParser.items(from: answers.text(AnswerKey.priceTag))
        if !priced.isEmpty {
            let covered = Set(priced.map(\.category))
            var kept = draft.budgetItems.filter { !covered.contains($0.category) }
            for (i, item) in priced.enumerated() {
                kept.insert(BudgetDraft(name: item.name, category: item.category,
                                        kind: item.category == .savings ? .savingsGoal : (item.category == .debt ? .debtPayoff : .expense),
                                        monthlyAmount: item.amount, isDreamLife: true, notes: "", sortOrder: i), at: min(i, kept.count))
            }
            draft.budgetItems = kept.enumerated().map { i, item in
                var copy = item
                copy.sortOrder = i
                return copy
            }
        }

        // 7. Funding: the sources named in question 18, or a skeleton.
        let named = FundingParser.sources(from: answers.text(AnswerKey.funding))
        if named.isEmpty {
            draft.fundingSources.append(FundingDraft(name: "Primary income", kind: .salary, sortOrder: 0))
        } else {
            for (i, source) in named.enumerated() {
                draft.fundingSources.append(FundingDraft(name: source.name, kind: source.kind, targetMonthly: source.amount ?? 0,
                                                         sortOrder: i))
            }
        }
        if let revenue = answers.revenueTarget, revenue > 0 {
            let careerGoal = draft.areaGoals.first { $0.sourceKey == AnswerKey.career }
            draft.fundingSources.append(FundingDraft(
                name: "Business revenue", kind: .businessRevenue,
                targetMonthly: BudgetMath.rounded(revenue / 12),
                notes: "From your \(year) revenue target of \(formatWhole(revenue)).",
                goalID: careerGoal?.id, sortOrder: draft.fundingSources.count
            ))
        }

        // 8. The six pillars: now, December, and a standard.
        let standards = OnboardingAnswers.leavingBehindItems(answers.text(AnswerKey.standards))
        var standardByArea: [LifeArea: String] = [:]
        for line in standards {
            if let area = AreaClassifier.infer(line), standardByArea[area] == nil { standardByArea[area] = line }
        }
        let nowByArea: [LifeArea: String] = [
            .body: answers.routineText,
            .business: answers.text(AnswerKey.currentWork),
            .bank: answers.text(AnswerKey.moneyNow)
        ]
        let goals = draft.headlineGoals + draft.areaGoals
        for area in LifeArea.allCases {
            let target = goals.first { $0.area == area }?.title ?? ""
            draft.pillars.append(PillarDraft(
                area: area,
                now: TextShortener.short(nowByArea[area]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "", limit: 160),
                target: target,
                standard: standardByArea[area] ?? area.defaultStandard
            ))
        }

        // 9. An ordinary Tuesday, from question 19's times or a calm default.
        let parsedDay = OrdinaryDay.parse(answers.text(AnswerKey.tuesday))
        draft.ordinaryDay = parsedDay.rows.count >= 3 ? parsedDay : OrdinaryDay.starting(from: answers)

        // 10. What's standing, one item per line.
        draft.standing = OnboardingAnswers.leavingBehindItems(answers.text(AnswerKey.standing))
        return draft
    }

    static func formatWhole(_ value: Decimal) -> String {
        let whole = NSDecimalNumber(decimal: BudgetMath.rounded(value, scale: 0)).intValue
        var digits = String(abs(whole))
        var groups: [String] = []
        while digits.count > 3 {
            groups.insert(String(digits.suffix(3)), at: 0)
            digits.removeLast(3)
        }
        groups.insert(digits, at: 0)
        return "$" + groups.joined(separator: ",")
    }
}

/// Reads "Home $3,200", "Car: 600", "Trips $500/mo" lines into budget items.
public enum PriceTagParser {
    public struct Item: Sendable, Equatable {
        public var name: String
        public var category: BudgetCategory
        public var amount: Decimal
    }

    static let categoryWords: [(BudgetCategory, [String])] = [
        (.housing, ["home", "rent", "mortgage", "house", "apartment", "condo", "penthouse"]),
        (.transport, ["car", "uber", "gas", "transport", "driver", "lease"]),
        (.food, ["food", "groceries", "dining", "restaurants", "chef", "meals"]),
        (.health, ["gym", "pilates", "therapy", "wellness", "skincare", "beauty", "trainer", "health", "spa"]),
        (.business, ["business", "assistant", "va", "software", "tools", "team", "office"]),
        (.education, ["course", "courses", "coaching", "coach", "school", "tuition", "books"]),
        (.travel, ["trip", "trips", "travel", "vacation", "flights", "hotel"]),
        (.giving, ["giving", "tithe", "tithing", "church", "charity", "donation", "donations", "offering"]),
        (.savings, ["savings", "save", "invest", "investing", "retirement", "emergency"]),
        (.debt, ["debt", "loan", "loans", "credit", "card", "cards"]),
        (.lifestyle, ["wardrobe", "clothes", "shopping", "fun", "nails", "hair", "help", "housekeeper", "nanny", "cleaning"])
    ]

    public static func items(from text: String) -> [Item] {
        var items: [Item] = []
        let pieces = text.split(whereSeparator: { $0.isNewline || $0 == ";" })
        for raw in pieces {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard let range = line.range(of: #"\$?\s?\d[\d,]*(\.\d+)?\s?[kK]?"#, options: .regularExpression) else { continue }
            let amountText = String(line[range])
            guard let amount = OnboardingAnswers.parseAmount(amountText), amount > 0 else { continue }
            var name = line.replacingCharacters(in: range, with: "")
                .replacingOccurrences(of: "/mo", with: "")
                .replacingOccurrences(of: "a month", with: "")
                .replacingOccurrences(of: "per month", with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: " :-–—.,\t"))
            if name.isEmpty { name = "Monthly cost" }
            let lower = name.lowercased()
            let words = Set(lower.split(whereSeparator: { !$0.isLetter }).map(String.init))
            let category = categoryWords.first { !words.isDisjoint(with: $0.1) }?.0 ?? .other
            items.append(Item(name: name.prefix(1).uppercased() + name.dropFirst(), category: category, amount: amount))
        }
        return items
    }
}

/// Reads question 18's lines into funding sources.
public enum FundingParser {
    public struct Source: Sendable, Equatable {
        public var name: String
        public var kind: FundingKind
        public var amount: Decimal?
    }

    public static func sources(from text: String) -> [Source] {
        OnboardingAnswers.leavingBehindItems(text).prefix(8).map { line in
            let lower = line.lowercased()
            let kind: FundingKind
            if lower.contains("salary") || lower.contains("job") || lower.contains("raise") || lower.contains("paycheck") {
                kind = .salary
            } else if lower.contains("client") || lower.contains("retainer") || lower.contains("consult") || lower.contains("freelance") {
                kind = .freelance
            } else if lower.contains("product") || lower.contains("course") || lower.contains("book") || lower.contains("shop") {
                kind = .product
            } else if lower.contains("invest") || lower.contains("dividend") || lower.contains("rental") || lower.contains("property") {
                kind = .investment
            } else if lower.contains("business") || lower.contains("revenue") || lower.contains("company") || lower.contains("firm") {
                kind = .businessRevenue
            } else {
                kind = .other
            }
            var amount: Decimal?
            if let range = line.range(of: #"\$\s?\d[\d,]*(\.\d+)?\s?[kK]?"#, options: .regularExpression) {
                amount = OnboardingAnswers.parseAmount(String(line[range]))
            }
            return Source(name: TextShortener.short(line, limit: 60), kind: kind, amount: amount)
        }
    }
}
