import XCTest
@testable import YearOSCore

final class OnboardingTests: XCTestCase {
    let cal = PlanCalendar(timeZone: TimeZone(identifier: "UTC")!)

    func sampleAnswers() -> OnboardingAnswers {
        var a = OnboardingAnswers()
        a.identity = "She wakes at six, moves her body, and runs a studio that pays her well."
        a.fiveBiggest = ["Launch my design studio and sign 10 clients", "Save $10,000 for an emergency fund",
                         "Run a half marathon", "Read 24 books", ""]
        a.spiritual = "Pray every morning"
        a.mental = "Finish a UX certification"
        a.physical = "Lift weights 3x a week"
        a.emotional = "Therapy twice a month"
        a.leavingBehind = "- Snoozing\n• Overspending\n\nPeople pleasing"
        a.health = "Annual checkup"
        a.careerGoals = "Grow the studio to $10k months"
        a.revenueTarget = 120_000
        return a
    }

    func testQuestionsInOrderWithYearInterpolation() {
        let qs = OnboardingScript.questions(year: 2027, neutralWording: false)
        XCTAssertEqual(qs.count, 20)
        XCTAssertEqual(qs.map(\.number), Array(1...20))
        XCTAssertEqual(Set(qs.map(\.key)).count, 20, "Every question writes its own answer")
        XCTAssertEqual(qs[0].section, "The Vision")
        XCTAssertEqual(qs[0].prompt, "Describe the woman you want to become by December 31, 2027.")
        XCTAssertEqual(qs[0].helper, "How does she live, think, work and carry herself?")
        XCTAssertEqual(qs[0].starter, "I want to become,")
        XCTAssertEqual(qs[0].photo, "q01-vision")
        XCTAssertEqual(qs[1].prompt, "What are the five biggest things you want to accomplish in 2027?")
        XCTAssertEqual(qs[1].helper, "One per line works well. Big, small, private: all of it counts.")
        XCTAssertEqual(qs[1].placeholder, "Write freely. A few honest lines are enough.")
        XCTAssertEqual(qs[3].section, "The Expiration List")
        XCTAssertEqual(qs[3].prompt, "What are you leaving behind in 2026?")
        XCTAssertEqual(qs[3].helper, "Habits, excuses, behaviors, beliefs or situations.")
        XCTAssertEqual(qs[3].starter, "In 2026 I'm leaving behind")
        XCTAssertEqual(qs[8].section, "Business")
        XCTAssertEqual(qs[8].prompt, "What do you currently do for a living?")
        XCTAssertEqual(qs[8].helper, "Include the skills, expertise, professional experience or knowledge you already have.")
        XCTAssertEqual(qs[8].photo, "q09-business")
        XCTAssertNotNil(qs[9].amountField)
        XCTAssertTrue(qs.allSatisfy { !$0.helper.isEmpty && !$0.photo.isEmpty && !$0.section.isEmpty })
        let neutral = OnboardingScript.questions(year: 2030, neutralWording: true)
        XCTAssertEqual(neutral[0].prompt, "Describe the person you want to become by December 31, 2030.")
        XCTAssertEqual(neutral[3].prompt, "What are you leaving behind in 2029?")
    }

    func testStarterPhraseAloneIsNotAnAnswer() {
        let q = OnboardingScript.questions(year: 2027, neutralWording: false)[0]
        XCTAssertFalse(q.isMeaningful("I want to become, "))
        XCTAssertFalse(q.isMeaningful("   "))
        XCTAssertTrue(q.isMeaningful("I want to become, calm and rich."))
        var a = OnboardingAnswers()
        a.identity = q.initialText
        XCTAssertFalse(a.isAnswered(q))
    }

    func testResumeStepMapsTheSixQuestionFlow() {
        XCTAssertEqual(OnboardingScript.resumeStep(fromStored: 0), 0)
        XCTAssertEqual(OnboardingScript.resumeStep(fromStored: 1), 1)
        XCTAssertEqual(OnboardingScript.resumeStep(fromStored: 5), 12)
        XCTAssertEqual(OnboardingScript.resumeStep(fromStored: 7), 21)
        XCTAssertEqual(OnboardingScript.resumeStep(fromStored: OnboardingScript.storedValue(forStep: 9)), 9)
    }

    func testOldAnswersMigrateWithoutLoss() {
        var old = OnboardingAnswers()
        old.health = "Annual checkup"
        old.sleep = "Six hours"
        old.fiveBiggest = ["Save $10,000", "Run a half", "", "", ""]
        let next = old.migratedToTwentyQuestions()
        XCTAssertEqual(next.value(forKey: AnswerKey.routine), "Health: Annual checkup\nSleep: Six hours")
        XCTAssertEqual(next.health, "Annual checkup", "Earlier fields are kept")
        XCTAssertEqual(next.value(forKey: AnswerKey.fiveBiggest), "Save $10,000\nRun a half")
        var edited = next
        edited.setValue("One\nTwo\nThree\nFour\nFive\nSix", forKey: AnswerKey.fiveBiggest)
        XCTAssertEqual(edited.fiveBiggest, ["One", "Two", "Three", "Four", "Five; Six"])
        let data = try! JSONEncoder().encode(edited)
        XCTAssertEqual(try! JSONDecoder().decode(OnboardingAnswers.self, from: data), edited)
        let legacyJSON = #"{"identity":"Calm","fiveBiggest":["A","","","",""]}"#
        let legacy = try! JSONDecoder().decode(OnboardingAnswers.self, from: Data(legacyJSON.utf8))
        XCTAssertEqual(legacy.identity, "Calm")
        XCTAssertTrue(legacy.extra.isEmpty)
    }

    func testAnswerKeysRoundTrip() {
        var a = OnboardingAnswers()
        for (i, key) in AnswerKey.all.enumerated() where key != AnswerKey.revenueTarget {
            a.setValue("value \(i)", forKey: key)
        }
        for (i, key) in AnswerKey.all.enumerated() where key != AnswerKey.revenueTarget {
            XCTAssertEqual(a.value(forKey: key), "value \(i)", key)
        }
        a.setValue("$120,000", forKey: AnswerKey.revenueTarget)
        XCTAssertEqual(a.revenueTarget, 120_000)
        XCTAssertEqual(a.value(forKey: AnswerKey.revenueTarget), "120000")
        XCTAssertEqual(OnboardingAnswers.parseAmount("1.5m"), 1_500_000)
        XCTAssertEqual(OnboardingAnswers.parseAmount("85k"), 85_000)
        XCTAssertNil(OnboardingAnswers.parseAmount("lots"))
        XCTAssertNil(OnboardingAnswers.parseAmount(""))
    }

    func testQuestionTextForKeys() {
        XCTAssertEqual(OnboardingScript.questionText(forAnswerKey: AnswerKey.spiritual, year: 2027, neutralWording: false),
                       "What are your spiritual and emotional goals for 2027?")
        XCTAssertEqual(OnboardingScript.questionText(forAnswerKey: AnswerKey.identity, year: 2027, neutralWording: true),
                       "Describe the person you want to become by December 31, 2027.")
        XCTAssertEqual(OnboardingScript.questionText(forAnswerKey: AnswerKey.biggest(3), year: 2027, neutralWording: false),
                       "What are the five biggest things you want to accomplish in 2027?")
        XCTAssertEqual(OnboardingScript.questionText(forAnswerKey: AnswerKey.health, year: 2027, neutralWording: false),
                       "Your current routine — Health")
    }

    func testTemplateGeneratesCompletePlan() {
        let today = cal.date(year: 2026, month: 12, day: 29, hour: 10)
        let draft = PlanTemplateGenerator.generate(from: sampleAnswers(), year: 2027, today: today, calendar: cal)
        XCTAssertEqual(draft.headlineGoals.count, 4)
        XCTAssertTrue(draft.headlineGoals.allSatisfy(\.isHeadline))
        XCTAssertEqual(draft.headlineGoals.map(\.area), [.business, .bank, .body, .brain])
        XCTAssertEqual(draft.headlineGoals[1].targetValue, 10000)
        XCTAssertEqual(draft.headlineGoals[1].unit, "$")
        XCTAssertEqual(draft.headlineGoals[3].targetValue, 24)
        XCTAssertEqual(draft.headlineGoals[3].unit, "books")
        // Inner goals map to Being, Brain, Body, Being; career to Business with the revenue target.
        let areaBySource = Dictionary(uniqueKeysWithValues: draft.areaGoals.map { ($0.sourceKey ?? "", $0.area) })
        XCTAssertEqual(areaBySource[AnswerKey.spiritual], .being)
        XCTAssertEqual(areaBySource[AnswerKey.mental], .brain)
        XCTAssertEqual(areaBySource[AnswerKey.physical], .body)
        XCTAssertEqual(areaBySource[AnswerKey.emotional], .being)
        XCTAssertEqual(areaBySource[AnswerKey.career], .business)
        XCTAssertEqual(draft.areaGoals.first { $0.sourceKey == AnswerKey.career }?.targetValue, 120_000)
        // Four quarters per headline goal, with stepped targets.
        XCTAssertEqual(draft.quarterlyGoals.count, 16)
        let savingsQuarters = draft.quarterlyGoals.filter { $0.parentID == draft.headlineGoals[1].id }
        XCTAssertEqual(savingsQuarters.map(\.quarter), [1, 2, 3, 4])
        XCTAssertEqual(savingsQuarters.map(\.targetValue), [2500, 5000, 7500, 10000])
        // Objectives in every month, linked to that quarter's goal.
        XCTAssertEqual(Set(draft.monthlyObjectives.map(\.month)), Set(1...12))
        for objective in draft.monthlyObjectives {
            let goal = draft.quarterlyGoals.first { $0.id == objective.goalID }
            XCTAssertEqual(goal?.quarter, PlanCalendar.quarter(ofMonth: objective.month))
        }
        // First week = week containing Jan 1, 2027; actions on Jan 1 plus prep actions today.
        XCTAssertEqual(draft.weeklyPriorities.count, 4)
        XCTAssertTrue(draft.weeklyPriorities.allSatisfy { $0.weekStart == cal.date(year: 2026, month: 12, day: 28) })
        XCTAssertEqual(draft.dailyActions.filter { $0.date == cal.date(year: 2027, month: 1, day: 1) }.count, 4)
        XCTAssertEqual(draft.dailyActions.filter { $0.date == cal.date(year: 2026, month: 12, day: 29) }.count, 3)
        // Budget skeleton and funding with the revenue target spread monthly.
        XCTAssertEqual(draft.budgetItems.count, 11)
        XCTAssertTrue(draft.budgetItems.allSatisfy { $0.isDreamLife && $0.monthlyAmount == 0 })
        XCTAssertEqual(draft.fundingSources.count, 2)
        XCTAssertEqual(draft.fundingSources[1].targetMonthly, 10_000)
    }

    func testEmptyAnswersStillProduceAPlan() {
        let today = cal.date(year: 2027, month: 5, day: 3, hour: 9)
        let draft = PlanTemplateGenerator.generate(from: OnboardingAnswers(), year: 2027, today: today, calendar: cal)
        XCTAssertTrue(draft.headlineGoals.isEmpty)
        XCTAssertEqual(draft.monthlyObjectives.count, LifeArea.allCases.count * 12)
        XCTAssertEqual(draft.weeklyPriorities.count, 1)
        XCTAssertEqual(draft.dailyActions.count, 1)
        XCTAssertEqual(draft.dailyActions[0].date, cal.date(year: 2027, month: 5, day: 3))
        XCTAssertFalse(draft.budgetItems.isEmpty)
        XCTAssertEqual(draft.fundingSources.count, 1)
    }

    func testLeavingBehindItemsAndCarryForward() {
        let a = sampleAnswers()
        XCTAssertEqual(OnboardingAnswers.leavingBehindItems(a.leavingBehind), ["Snoozing", "Overspending", "People pleasing"])
        let next = a.carryForward
        XCTAssertEqual(next.identity, a.identity)
        XCTAssertEqual(next.leavingBehind, a.leavingBehind)
        XCTAssertEqual(next.fiveBiggest, ["", "", "", "", ""])
        let qs = OnboardingScript.questions(year: 2027, neutralWording: false)
        XCTAssertTrue(a.isAnswered(qs[1]))
        XCTAssertFalse(OnboardingAnswers().isAnswered(qs[0]))
    }

    func testAreaClassifierAndTargetExtractor() {
        XCTAssertEqual(AreaClassifier.infer("Pay off my credit card"), .bank)
        XCTAssertEqual(AreaClassifier.infer("Meditate and journal daily"), .being)
        XCTAssertEqual(AreaClassifier.infer("Get promoted to senior designer"), .business)
        XCTAssertNil(AreaClassifier.infer("Something vague"))
        XCTAssertEqual(TargetExtractor.extract("Save $10,000"), .init(value: 10000, unit: "$"))
        XCTAssertEqual(TargetExtractor.extract("Hit $5k months"), .init(value: 5000, unit: "$"))
        XCTAssertEqual(TargetExtractor.extract("Lose 15 lbs by summer"), .init(value: 15, unit: "lbs"))
        XCTAssertEqual(TargetExtractor.extract("Grow to 100% referrals"), .init(value: 100, unit: "%"))
        XCTAssertEqual(TargetExtractor.extract("In 2027 read 30 books", ignoringYear: 2027), .init(value: 30, unit: "books"))
        XCTAssertNil(TargetExtractor.extract("Run a half marathon"))
    }
}

final class SearchTests: XCTestCase {
    func docs() -> [SearchDocument] {
        [
            SearchDocument(id: UUID(), kind: .goal, title: "Save $10,000 for an emergency fund", area: .bank),
            SearchDocument(id: UUID(), kind: .action, title: "Transfer to savings", body: "high-yield account", area: .bank),
            SearchDocument(id: UUID(), kind: .objective, title: "Run 3 times a week", area: .body),
            SearchDocument(id: UUID(), kind: .answer, title: "Who I am becoming", body: "Elle crée un café à Montréal"),
            SearchDocument(id: UUID(), kind: .review, title: "Week 3 review", body: "Saved more than planned")
        ]
    }

    func testPrefixAndAllTermsMustMatch() {
        let index = SearchIndex(documents: docs())
        XCTAssertEqual(index.search("sav").map(\.document.kind).first, .goal)
        XCTAssertEqual(Set(index.search("sav").map(\.document.kind)), [.goal, .action, .review])
        XCTAssertEqual(index.search("save emergency").count, 1)
        XCTAssertTrue(index.search("save zebra").isEmpty)
        XCTAssertTrue(index.search("   ").isEmpty)
    }

    func testDiacriticAndCaseInsensitive() {
        let index = SearchIndex(documents: docs())
        XCTAssertEqual(index.search("MONTREAL").first?.document.kind, .answer)
        XCTAssertEqual(index.search("cree").first?.document.kind, .answer)
    }

    func testGroupedResultsFollowKindOrder() {
        let groups = SearchIndex(documents: docs()).groupedSearch("sav")
        XCTAssertEqual(groups.map(\.kind), [.goal, .action, .review])
    }

    func testSearchIsFastOnLargeData() {
        var documents: [SearchDocument] = []
        let words = ["run", "read", "save", "launch", "pray", "journal", "client", "pitch", "budget", "walk"]
        for i in 0..<12_000 {
            documents.append(SearchDocument(id: UUID(), kind: .action,
                                            title: "\(words[i % 10]) \(words[(i / 10) % 10]) task \(i)",
                                            body: "note for item \(i) about \(words[(i / 3) % 10])"))
        }
        let index = SearchIndex(documents: documents)
        let start = Date()
        let hits = index.search("lau pit")
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertFalse(hits.isEmpty)
        // Generous for unoptimized debug builds on shared CI machines; release builds are far faster.
        XCTAssertLessThan(elapsed, 0.5)
    }
}
