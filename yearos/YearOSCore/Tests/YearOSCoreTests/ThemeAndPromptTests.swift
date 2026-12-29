import XCTest
@testable import YearOSCore

final class ThemeTests: XCTestCase {
    func testEveryPresetMeetsContrastInBothAppearances() {
        for preset in ThemeSpec.presets {
            let failures = preset.contrastReport().filter { !$0.passes }
            XCTAssertTrue(failures.isEmpty, "\(preset.name): " + failures.map { "\($0.id) \(String(format: "%.2f", $0.ratio))" }.joined(separator: ", "))
        }
    }

    func testPresetIDsAreUnique() {
        XCTAssertEqual(Set(ThemeSpec.presets.map(\.id)).count, ThemeSpec.presets.count)
    }

    func testRoundTrip() throws {
        for preset in ThemeSpec.presets {
            let data = try JSONEncoder().encode(preset)
            XCTAssertEqual(try JSONDecoder().decode(ThemeSpec.self, from: data), preset, preset.name)
        }
    }

    func testPartialThemeFromAIFallsBackToDefaults() throws {
        let reply = """
        Here's your theme! 💖
        ```json
        {
          "name": "Strawberry Milk",
          "light": { "accent": "#c2185b", "background": "#FFF0F5", "areas": { "being": "#9C27B0" } },
          "typography": { "displayDesign": "Rounded", "textScale": "1.1", "italicDisplay": "true" },
          "shape": { "cornerRadius": 99, "cardStyle": "filled" },
          "decorations": {
            "pattern": "polka dots",
            "patternOpacity": 0.9,
            "stickers": [ { "emoji": "🍓", "placement": "top right", "size": 500 }, { "nonsense": true }, { "symbol": "heart.fill" } ],
            "celebration": "hearts",
            "checkboxStyle": "heart"
          },
          "copy": { "greeting": "Hi gorgeous" }
        }
        ```
        Enjoy!
        """
        let (theme, fixes) = try ThemeSpec.parse(fromText: reply)
        XCTAssertEqual(theme.name, "Strawberry Milk")
        XCTAssertEqual(theme.light.accent, "#C2185B")
        XCTAssertEqual(theme.light.background, "#FFF0F5")
        XCTAssertEqual(theme.light.ink, ThemeSpec.default.light.ink)
        XCTAssertEqual(theme.light.areas.being, "#9C27B0")
        XCTAssertEqual(theme.light.areas.body, ThemeSpec.default.light.areas.body)
        XCTAssertEqual(theme.typography.displayDesign, .rounded)
        XCTAssertEqual(theme.typography.textScale, 1.1, accuracy: 0.0001)
        XCTAssertTrue(theme.typography.italicDisplay)
        XCTAssertEqual(theme.shape.cornerRadius, 32)
        XCTAssertEqual(theme.shape.cardStyle, .filled)
        XCTAssertEqual(theme.decorations.pattern, .dots)
        XCTAssertEqual(theme.decorations.patternOpacity, 0.5)
        XCTAssertEqual(theme.decorations.stickers.count, 2)
        XCTAssertEqual(theme.decorations.stickers[0].content, "🍓")
        XCTAssertEqual(theme.decorations.stickers[0].placement, .topTrailing)
        XCTAssertEqual(theme.decorations.stickers[0].size, 200)
        XCTAssertEqual(theme.decorations.stickers[1].symbolName, "heart.fill")
        XCTAssertEqual(theme.decorations.celebration, .hearts)
        XCTAssertEqual(theme.decorations.checkboxStyle, .heart)
        XCTAssertEqual(theme.copy.greeting, "Hi gorgeous")
        // Dark was left out, so it is derived from light.
        XCTAssertNotEqual(theme.dark.accent, ThemeSpec.default.dark.accent)
        XCTAssertEqual(theme.dark.background, ThemeSpec.default.dark.background)
        XCTAssertFalse(fixes.isEmpty)
    }

    func testInvalidColorsAreReplacedAndReported() throws {
        let (theme, fixes) = try ThemeSpec.parse(fromText: ##"{"light":{"accent":"hot pink","ink":"#12"}}"##)
        XCTAssertEqual(theme.light.accent, ThemeSpec.default.light.accent)
        XCTAssertEqual(theme.light.ink, ThemeSpec.default.light.ink)
        XCTAssertEqual(fixes.count, 2)
    }

    func testNoJSON() {
        XCTAssertThrowsError(try ThemeSpec.parse(fromText: "Sorry, I can't do that.")) {
            XCTAssertEqual($0 as? ThemeParseError, .noJSON)
        }
    }

    func testColorMath() {
        XCTAssertEqual(ColorMath.normalizedHex("#abc"), "#AABBCC")
        XCTAssertEqual(ColorMath.normalizedHex("C2185B"), "#C2185B")
        XCTAssertEqual(ColorMath.normalizedHex("#C2185B80"), "#C2185B80")
        XCTAssertNil(ColorMath.normalizedHex("#GGGGGG"))
        XCTAssertNil(ColorMath.normalizedHex("#12345"))
        XCTAssertEqual(ColorMath.contrast("#000000", "#FFFFFF"), 21, accuracy: 0.01)
        XCTAssertEqual(ColorMath.contrast("#777777", "#777777"), 1, accuracy: 0.001)
        XCTAssertEqual(ColorMath.mix("#000000", "#FFFFFF", amount: 0.5), "#808080")
        XCTAssertEqual(ColorMath.readableInk(on: "#C2185B"), "#FFFFFF")
        XCTAssertEqual(ColorMath.readableInk(on: "#FFF0F5"), "#111111")
    }

    func testStickerSections() {
        let s = ThemeSticker(content: "🎀", sections: ["today"])
        XCTAssertTrue(s.appears(in: "today"))
        XCTAssertFalse(s.appears(in: "budget"))
        XCTAssertTrue(ThemeSticker(content: "🎀").appears(in: "budget"))
    }

    func testAreaSymbolOverride() {
        var theme = ThemeSpec.default
        theme.areaSymbols = ["body": "heart.fill"]
        XCTAssertEqual(theme.symbol(for: .body), "heart.fill")
        XCTAssertEqual(theme.symbol(for: .bank), LifeArea.bank.defaultSymbol)
    }
}

final class PromptTests: XCTestCase {
    func testChatThemePromptIsSelfContained() {
        let prompt = CustomizationPrompts.chatThemePrompt(vibe: "Pink and gold with bows", current: .default)
        XCTAssertTrue(prompt.contains("Pink and gold with bows"))
        XCTAssertTrue(prompt.contains("\"checkboxStyle\""))
        XCTAssertTrue(prompt.contains("4.5:1"))
        XCTAssertTrue(prompt.contains(ThemeSpec.default.light.accent))
        XCTAssertTrue(prompt.contains("ONLY the JSON"))
        XCTAssertTrue(CustomizationPrompts.chatThemePrompt(vibe: "", current: .default).contains("Surprise me"))
    }

    func testCodingAgentPromptPointsAtAgentsFile() {
        let prompt = CustomizationPrompts.codingAgentPrompt(request: "Add a water tracker to Today")
        XCTAssertTrue(prompt.contains("yearos/AGENTS.md"))
        XCTAssertTrue(prompt.contains("Add a water tracker to Today"))
        XCTAssertTrue(prompt.contains("swift test"))
    }

    func testJSONExtractor() {
        XCTAssertEqual(JSONExtractor.firstObject(in: "x {\"a\": \"}{\", \"b\": {\"c\": 1}} y"), "{\"a\": \"}{\", \"b\": {\"c\": 1}}")
        XCTAssertEqual(JSONExtractor.firstObject(in: "{\"q\": \"\\\"}\"}"), "{\"q\": \"\\\"}\"}")
        XCTAssertNil(JSONExtractor.firstObject(in: "no json { here"))
        XCTAssertEqual(JSONExtractor.firstArray(in: "[1, [2]] tail"), "[1, [2]]")
    }

    func testOnboardingReplyMergesIntoTemplate() throws {
        var answers = OnboardingAnswers()
        answers.fiveBiggest = ["Save $10,000", "Run a marathon", "", "", ""]
        let cal = PlanCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let base = PlanTemplateGenerator.generate(from: answers, year: 2027, today: cal.date(year: 2027, month: 1, day: 5), calendar: cal)
        let week = cal.weekStart(of: cal.date(year: 2027, month: 1, day: 5))
        let reply = """
        {"quarterlyGoals":[{"goal":1,"quarter":1,"title":"Save $2,500","area":"money"},{"goal":2,"quarter":5,"title":"Build a base","area":"body"},{"goal":9,"quarter":2,"title":"Orphan"}],
         "monthlyObjectives":[{"month":1,"title":"Open savings account","area":"bank","goal":1},{"month":13,"title":"Clamp me"}],
         "weeklyPriorities":[{"title":"Automate transfers","area":"bank","goal":1},{"title":"  "}]}
        """
        let draft = try PlannerPrompts.applyOnboardingReply(reply, to: base, weekStart: week)
        XCTAssertEqual(draft.headlineGoals, base.headlineGoals)
        XCTAssertEqual(draft.quarterlyGoals.count, 3)
        XCTAssertEqual(draft.quarterlyGoals[0].area, .bank)
        XCTAssertEqual(draft.quarterlyGoals[0].parentID, base.headlineGoals[0].id)
        XCTAssertEqual(draft.quarterlyGoals[1].quarter, 4)
        XCTAssertNil(draft.quarterlyGoals[2].parentID)
        XCTAssertEqual(draft.monthlyObjectives.count, 2)
        XCTAssertEqual(draft.monthlyObjectives[0].goalID, draft.quarterlyGoals[0].id)
        XCTAssertEqual(draft.monthlyObjectives[1].month, 12)
        XCTAssertEqual(draft.weeklyPriorities.map(\.title), ["Automate transfers"])
        XCTAssertTrue(draft.dailyActions.allSatisfy { $0.priorityID == nil || draft.weeklyPriorities.map(\.id).contains($0.priorityID!) })
    }

    func testBadRepliesGivePlainErrors() {
        XCTAssertThrowsError(try PlannerPrompts.parseSuggestions("I can't help")) {
            XCTAssertEqual($0 as? PlannerPrompts.ReplyError, .noJSON)
        }
        XCTAssertThrowsError(try PlannerPrompts.parseSuggestions("{\"wrong\": []}")) { error in
            guard case .unexpectedShape = error as? PlannerPrompts.ReplyError else { return XCTFail("\(error)") }
        }
    }

    func testBudgetEstimateParsing() throws {
        let items = try PlannerPrompts.parseBudgetEstimate("""
        {"items":[{"name":"Loft","category":"rent","kind":"expense","monthlyAmount":"3200.555"},
                  {"name":"Pilates","category":"fitness","monthlyAmount":180},
                  {"name":"Salary","category":"other","kind":"income","monthlyAmount":"-5"}]}
        """)
        XCTAssertEqual(items.map(\.category), [.housing, .health, .other])
        XCTAssertEqual(items[0].monthlyAmount, Decimal(string: "3200.56"))
        XCTAssertEqual(items[1].monthlyAmount, 180)
        XCTAssertEqual(items[2].kind, .expense)
        XCTAssertEqual(items[2].monthlyAmount, 0)
    }

    func testReviewSummaryParsing() throws {
        let s = try PlannerPrompts.parseReviewSummary(#"{"summary":"Strong week.","wins":["Shipped"],"lessons":[],"adjustments":["Sleep earlier"]}"#)
        XCTAssertEqual(s.summary, "Strong week.")
        XCTAssertEqual(s.wins, "• Shipped")
        XCTAssertEqual(s.adjustments, "• Sleep earlier")
    }
}

final class QuickAddAndStatsTests: XCTestCase {
    let cal = PlanCalendar(timeZone: TimeZone(identifier: "UTC")!)

    func testQuickAddParsesTokens() {
        let ref = cal.date(year: 2027, month: 1, day: 6, hour: 9) // Wednesday
        let r = QuickAddParser.parse("Run 3 miles #body tomorrow 7am 30m", reference: ref, calendar: cal)
        XCTAssertEqual(r.title, "Run 3 miles")
        XCTAssertEqual(r.area, .body)
        XCTAssertEqual(r.day, cal.date(year: 2027, month: 1, day: 7))
        XCTAssertEqual(r.hour, 7)
        XCTAssertEqual(r.minute, 0)
        XCTAssertEqual(r.minutes, 30)
        XCTAssertNil(r.kind)

        let g = QuickAddParser.parse("goal: Save $10,000 #money", reference: ref, calendar: cal)
        XCTAssertEqual(g.kind, .goal)
        XCTAssertEqual(g.title, "Save $10,000")
        XCTAssertEqual(g.area, .bank)

        let p = QuickAddParser.parse("Call Mom friday 7:30pm 1.5h", reference: ref, calendar: cal)
        XCTAssertEqual(p.title, "Call Mom")
        XCTAssertEqual(p.day, cal.date(year: 2027, month: 1, day: 8))
        XCTAssertEqual(p.hour, 19)
        XCTAssertEqual(p.minute, 30)
        XCTAssertEqual(p.minutes, 90)

        let plain = QuickAddParser.parse("Sit in the sun for a minute #nothing", reference: ref, calendar: cal)
        XCTAssertEqual(plain.title, "Sit in the sun for a minute #nothing")
        XCTAssertNil(plain.day)
        XCTAssertNil(plain.area)

        let wednesday = QuickAddParser.parse("Pitch wednesday", reference: ref, calendar: cal)
        XCTAssertEqual(wednesday.day, cal.date(year: 2027, month: 1, day: 6))
        XCTAssertEqual(QuickAddParser.parse("Lunch 12pm", reference: ref, calendar: cal).hour, 12)
        XCTAssertEqual(QuickAddParser.parse("Wake 12am", reference: ref, calendar: cal).hour, 0)
        XCTAssertEqual(QuickAddParser.parse("Standup 19:00", reference: ref, calendar: cal).hour, 19)
    }

    func testCompletionIgnoresMovedActions() {
        let day = cal.date(year: 2027, month: 1, day: 4)
        let facts = [
            ActionFact(day: day, area: .body, status: .done),
            ActionFact(day: day, area: .body, status: .pending),
            ActionFact(day: day, area: .bank, status: .moved),
            ActionFact(day: day, area: .bank, status: .skipped)
        ]
        let c = CompletionStats.completion(facts)
        XCTAssertEqual(c.done, 1)
        XCTAssertEqual(c.planned, 3)
        let byArea = CompletionStats.byArea(facts)
        XCTAssertEqual(byArea.first { $0.area == .body }?.rate, 0.5)
        XCTAssertEqual(byArea.first { $0.area == .bank }?.planned, 1)
        XCTAssertEqual(CompletionStats.completion([]).rate, 0)
    }

    func testStreak() {
        let today = cal.date(year: 2027, month: 1, day: 10)
        let days: Set<Date> = [cal.date(year: 2027, month: 1, day: 9), cal.date(year: 2027, month: 1, day: 8),
                               cal.date(year: 2027, month: 1, day: 6)]
        XCTAssertEqual(CompletionStats.streak(daysWithCompletion: days, today: today, calendar: cal), 2)
        XCTAssertEqual(CompletionStats.streak(daysWithCompletion: days.union([today]), today: today, calendar: cal), 3)
        XCTAssertEqual(CompletionStats.streak(daysWithCompletion: [], today: today, calendar: cal), 0)
    }

    func testWeeklyBuckets() {
        let w1 = cal.date(year: 2027, month: 1, day: 4)
        let w2 = cal.date(year: 2027, month: 1, day: 11)
        let facts = [
            ActionFact(day: cal.date(year: 2027, month: 1, day: 5), area: .body, status: .done),
            ActionFact(day: cal.date(year: 2027, month: 1, day: 10), area: .body, status: .pending),
            ActionFact(day: cal.date(year: 2027, month: 1, day: 12), area: .body, status: .done)
        ]
        let weeks = CompletionStats.weekly(facts, weekStarts: [w1, w2], calendar: cal)
        XCTAssertEqual(weeks.map(\.planned), [2, 1])
        XCTAssertEqual(weeks.map(\.rate), [0.5, 1])
    }

    func testGoalProgress() {
        XCTAssertEqual(GoalProgressMath.fraction(currentValue: 2500, targetValue: 10000, status: .inProgress), 0.25)
        XCTAssertEqual(GoalProgressMath.fraction(currentValue: 20000, targetValue: 10000, status: .inProgress), 1)
        XCTAssertEqual(GoalProgressMath.fraction(currentValue: 0, targetValue: nil, status: .done), 1)
        XCTAssertEqual(GoalProgressMath.fraction(currentValue: 5, targetValue: 10, status: .dropped), 0)
        XCTAssertEqual(GoalProgressMath.fraction(currentValue: 0, targetValue: nil, status: .notStarted, childFractions: [1, 0.5]), 0.75)
        XCTAssertEqual(GoalProgressMath.fraction(currentValue: 0, targetValue: nil, status: .inProgress), 0.5)
    }

    func testWidgetSnapshotRoundTrip() throws {
        let snapshot = WidgetSnapshot.placeholder
        XCTAssertEqual(try WidgetSnapshot.decode(snapshot.encoded()).actions.map(\.title), snapshot.actions.map(\.title))
        XCTAssertEqual(snapshot.doneCount, 1)
        XCTAssertEqual(snapshot.completion, 1.0 / 3.0, accuracy: 0.0001)
    }
}
