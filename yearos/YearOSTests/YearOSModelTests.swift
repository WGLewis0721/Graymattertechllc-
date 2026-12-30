import PDFKit
import SwiftData
import XCTest
@testable import YearOS
import YearOSCore

/// Tests run against an in-memory store; they never touch real data.
@MainActor
final class YearOSModelTests: XCTestCase {
    private func makeStore() -> (ModelContainer, ModelContext) {
        let container = Persistence.inMemoryContainer()
        return (container, container.mainContext)
    }

    private func count<T: PersistentModel>(_ type: T.Type, _ context: ModelContext) -> Int {
        (try? context.fetchCount(FetchDescriptor<T>())) ?? -1
    }

    // MARK: Relationships

    func testDeletingAPlanCascadesToEverything() throws {
        let (container, context) = makeStore()
        _ = container
        let plan = DemoData.createDemoPlan(year: 2027, context: context)
        XCTAssertGreaterThan(count(Goal.self, context), 0)
        XCTAssertGreaterThan(count(DailyAction.self, context), 0)
        XCTAssertGreaterThan(count(BudgetItem.self, context), 0)
        PlanOps.deletePlan(plan, context: context)
        XCTAssertEqual(count(YearPlan.self, context), 0)
        XCTAssertEqual(count(Goal.self, context), 0)
        XCTAssertEqual(count(GoalProgressEntry.self, context), 0)
        XCTAssertEqual(count(Objective.self, context), 0)
        XCTAssertEqual(count(WeeklyPriority.self, context), 0)
        XCTAssertEqual(count(DailyAction.self, context), 0)
        XCTAssertEqual(count(BudgetItem.self, context), 0)
        XCTAssertEqual(count(FundingSource.self, context), 0)
        XCTAssertEqual(count(Review.self, context), 0)
        XCTAssertEqual(count(PromptAnswer.self, context), 0)
    }

    func testDeletingAGoalRemovesNestedGoalsButKeepsLinkedWork() throws {
        let (container, context) = makeStore()
        _ = container
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        let annual = PlanOps.addGoal("Save $10,000", area: .bank, horizon: .annual, plan: plan, context: context)
        let quarter = PlanOps.addGoal("Save $2,500", area: .bank, horizon: .quarterly, plan: plan, context: context, parent: annual, quarter: 1)
        _ = PlanOps.addGoal("Open the account", area: .bank, horizon: .monthly, plan: plan, context: context, parent: quarter, month: 1)
        let action = PlanOps.addAction("Transfer $100", area: .bank, on: Date(), plan: plan, context: context, goal: annual)
        XCTAssertEqual(PlanOps.descendantCount(annual), 2)
        XCTAssertEqual(annual.sortedChildren.map(\.title), ["Save $2,500"])
        PlanOps.delete(annual, context: context)
        XCTAssertEqual(count(Goal.self, context), 0)
        XCTAssertEqual(count(DailyAction.self, context), 1)
        XCTAssertNil(action.linkedGoal)
    }

    func testGoalProgressHistoryAndStatus() {
        let (container, context) = makeStore()
        _ = container
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        let goal = PlanOps.addGoal("Read 24 books", area: .brain, horizon: .annual, plan: plan, context: context)
        goal.targetValue = 24
        PlanOps.logProgress(goal, value: 6, context: context)
        XCTAssertEqual(goal.status, .inProgress)
        XCTAssertEqual(goal.progress, 0.25, accuracy: 0.0001)
        PlanOps.logProgress(goal, value: 24, context: context)
        XCTAssertEqual(goal.status, .done)
        XCTAssertEqual(goal.sortedProgress.map(\.value), [6, 24])
    }

    // MARK: Onboarding

    func testOnboardingAnswersMapIntoThePlan() {
        let (container, context) = makeStore()
        _ = container
        let plan = PlanBuilder.startDraftPlan(year: 2027, carryForward: nil, context: context, neutralWording: false)
        var answers = DemoData.sampleAnswers()
        answers.fiveBiggest[4] = ""
        PlanBuilder.store(answers, in: plan, context: context, neutralWording: false)
        let draft = PlanTemplateGenerator.generate(from: answers, year: 2027, today: Date(), calendar: AppCalendar.current)
        PlanBuilder.finishOnboarding(plan: plan, draft: draft, context: context)

        XCTAssertTrue(plan.isOnboarded)
        XCTAssertEqual(plan.status, .active)
        XCTAssertEqual(plan.identityStatement, answers.identity)
        XCTAssertEqual(plan.spiritualGoal, answers.spiritual)
        XCTAssertEqual(plan.routineSleep, answers.sleep)
        XCTAssertEqual(plan.revenueTarget, 96_000)
        XCTAssertEqual(plan.headlineGoals.count, 4)
        XCTAssertEqual(plan.headlineGoals.first?.sourceKey, AnswerKey.biggest(1))
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.spiritual)?.area, .being)
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.mental)?.area, .brain)
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.physical)?.area, .body)
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.emotional)?.area, .being)
        XCTAssertEqual(plan.goals(horizon: .quarterly).count, 16)
        XCTAssertTrue(plan.goals(horizon: .quarterly).allSatisfy { $0.parentGoal?.isHeadline == true })
        XCTAssertFalse(plan.sortedObjectives.isEmpty)
        XCTAssertFalse(plan.sortedBudgetItems.isEmpty)
        let identity = plan.answer(for: AnswerKey.identity)
        XCTAssertEqual(identity?.answerText, answers.identity)
        XCTAssertEqual(identity?.questionText, "Describe the woman you want to become by December 31, 2027.")
        // The six pillar pages and the ordinary Tuesday are written too.
        for area in LifeArea.allCases {
            XCTAssertFalse(PlanBuilder.pageText(AnswerKey.pillarStandard(area), plan: plan).isEmpty, area.rawValue)
        }
        XCTAssertEqual(OrdinaryDay.parse(PlanBuilder.pageText(AnswerKey.tuesdaySchedule, plan: plan)).rows.count, 10)
        XCTAssertEqual(PlanBuilder.pageText(AnswerKey.standing, plan: plan), "Time after work\nFear of charging what I'm worth\nNo savings cushion")
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.brand)?.area, .brand)
    }

    func testPlansSavedBeforeSixPillarsUpgradeWithoutLosingAnything() {
        let (container, context) = makeStore()
        _ = container
        let plan = PlanBuilder.startDraftPlan(year: 2027, carryForward: nil, context: context, neutralWording: false)
        // A plan as the six-question version saved it: answers, goals, no pillar pages.
        PlanBuilder.setAnswer("Calm and solvent", key: AnswerKey.identity, plan: plan, context: context, neutralWording: false)
        PlanBuilder.setAnswer("Six hours", key: AnswerKey.sleep, plan: plan, context: context, neutralWording: false)
        let brand = PlanOps.addGoal("Grow my Instagram audience to 20k followers", area: .business, horizon: .annual, plan: plan, context: context)
        let business = PlanOps.addGoal("Sign ten clients", area: .business, horizon: .annual, plan: plan, context: context)
        plan.onboardingCompletedAt = .nowMillis
        PlanBuilder.upgradeToSixPillars(plan, context: context)

        XCTAssertEqual(brand.area, .brand)
        XCTAssertEqual(business.area, .business)
        XCTAssertEqual(plan.identityStatement, "Calm and solvent")
        XCTAssertEqual(plan.routineSleep, "Six hours")
        XCTAssertEqual(plan.answer(for: AnswerKey.routine)?.answerText, "Sleep: Six hours")
        XCTAssertEqual(PlanBuilder.pageText(AnswerKey.pillarTarget(.brand), plan: plan), brand.title)
        XCTAssertFalse(PlanBuilder.pageText(AnswerKey.tuesdaySchedule, plan: plan).isEmpty)
        // Running it again changes nothing.
        PlanBuilder.setPageText("My own standard", key: AnswerKey.pillarStandard(.body), plan: plan, context: context)
        PlanBuilder.upgradeToSixPillars(plan, context: context)
        XCTAssertEqual(PlanBuilder.pageText(AnswerKey.pillarStandard(.body), plan: plan), "My own standard")
    }

    func testEditingAnAnswerUpdatesThePlanAndHeadlineGoal() {
        let (container, context) = makeStore()
        _ = container
        let plan = DemoData.createDemoPlan(year: 2027, context: context)
        PlanBuilder.setAnswer("Run a full marathon", key: AnswerKey.biggest(3), plan: plan, context: context, neutralWording: false)
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.biggest(3))?.title, "Run a full marathon")
        XCTAssertEqual(plan.answer(for: AnswerKey.biggest(3))?.answerText, "Run a full marathon")
        PlanBuilder.setAnswer("Pray at sunrise", key: AnswerKey.spiritual, plan: plan, context: context, neutralWording: false)
        XCTAssertEqual(plan.spiritualGoal, "Pray at sunrise")
        XCTAssertEqual(plan.goal(sourceKey: AnswerKey.spiritual)?.title, "Pray at sunrise")
    }

    // MARK: Actions and recurrence

    func testRecurrenceMaterializesOnceAndNeverRewritesHistory() {
        let (container, context) = makeStore()
        _ = container
        let cal = AppCalendar.current
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        let start = cal.date(year: 2027, month: 3, day: 1)
        let template = PlanOps.addAction("Walk", area: .body, on: start, plan: plan, context: context, recurrence: .daily)
        let end = cal.addingDays(6, to: start)
        XCTAssertEqual(RecurrenceService.materialize(plan: plan, from: start, through: end, context: context), 6)
        XCTAssertEqual(RecurrenceService.materialize(plan: plan, from: start, through: end, context: context), 0)
        let instances = (plan.actions ?? []).filter { $0.seriesID == template.id }.sorted { $0.date < $1.date }
        XCTAssertEqual(instances.count, 6)
        // Editing one instance leaves the others alone.
        instances[0].title = "Long walk"
        XCTAssertEqual(instances[1].title, "Walk")
        XCTAssertEqual(template.title, "Walk")
        // A deleted instance is not regenerated.
        PlanOps.trash(instances[2], context: context)
        XCTAssertEqual(RecurrenceService.materialize(plan: plan, from: start, through: end, context: context), 0)
        XCTAssertEqual(PlanOps.actions(on: instances[2].date, in: plan).count, 0)
    }

    func testMoveToTomorrowKeepsHistoryAndRescheduleMovesInPlace() {
        let (container, context) = makeStore()
        _ = container
        let cal = AppCalendar.current
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        let day = cal.date(year: 2027, month: 2, day: 10)
        let action = PlanOps.addAction("Pitch", area: .business, on: day, plan: plan, context: context)
        let copy = PlanOps.move(action, to: cal.addingDays(1, to: day), plan: plan, context: context)
        XCTAssertEqual(action.status, .moved)
        XCTAssertEqual(copy.status, .pending)
        XCTAssertEqual(copy.date, cal.addingDays(1, to: day))
        let other = PlanOps.addAction("Read", area: .brain, on: day, plan: plan, context: context)
        PlanOps.reschedule(other, to: cal.addingDays(3, to: day), plan: plan, context: context)
        XCTAssertEqual(other.date, cal.addingDays(3, to: day))
        XCTAssertEqual(PlanOps.actions(on: day, in: plan).map(\.title), ["Pitch"])
    }

    func testToggleAndSoftDeleteRestore() {
        let (container, context) = makeStore()
        _ = container
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        let action = PlanOps.addAction("Stretch", area: .body, on: Date(), plan: plan, context: context)
        XCTAssertEqual(PlanOps.toggle(action, context: context), .done)
        XCTAssertNotNil(action.completedAt)
        XCTAssertEqual(PlanOps.toggle(action, context: context), .pending)
        XCTAssertNil(action.completedAt)
        PlanOps.trash(action, context: context)
        XCTAssertTrue(plan.liveActions.isEmpty)
        XCTAssertEqual(plan.trashedActions.count, 1)
        PlanOps.restore(action, context: context)
        XCTAssertEqual(plan.liveActions.count, 1)
    }

    func testEndOfDayNoteAttachesToWeeklyReviewAndPlansTomorrow() {
        let (container, context) = makeStore()
        _ = container
        let cal = AppCalendar.current
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        let day = cal.date(year: 2027, month: 4, day: 7)
        PlanOps.saveDailyNote(day: day, wins: "Shipped", lesson: "Start earlier", tomorrowTop: "Call the printer", plan: plan, context: context)
        let review = PlanOps.review(.weekly, containing: day, plan: plan)
        XCTAssertNotNil(review)
        XCTAssertEqual(review?.sortedNotes.first?.wins, "Shipped")
        XCTAssertEqual(PlanOps.actions(on: cal.addingDays(1, to: day), in: plan).first?.title, "Call the printer")
    }

    // MARK: Budget

    func testBudgetModelsFeedTheCoreMath() {
        let (container, context) = makeStore()
        _ = container
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        PlanOps.addBudgetItem("Loft", category: .housing, plan: plan, context: context, amount: 3000)
        let trip = PlanOps.addBudgetItem("Lisbon", category: .travel, plan: plan, context: context, amount: 1200)
        trip.startMonth = 9
        trip.endMonth = 9
        PlanOps.addBudgetItem("Rent today", category: .housing, plan: plan, context: context, amount: 1800, isDreamLife: false)
        let job = PlanOps.addFundingSource("Job", kind: .salary, plan: plan, context: context)
        job.currentMonthly = 2000
        job.targetMonthly = 4000
        let tag = BudgetMath.dreamPriceTag(plan.budgetLines)
        XCTAssertEqual(tag.annual, 37_200)
        XCTAssertEqual(tag.monthly, 3100)
        XCTAssertEqual(trip.annualAmount, 1200)
        let analysis = BudgetMath.fundingAnalysis(plan.budgetLines, funding: plan.fundingLines, monthlyGrowthPercent: 0)
        XCTAssertEqual(analysis.currentGap, 1100)
        XCTAssertEqual(analysis.targetGap, 0)
        XCTAssertNil(analysis.monthsToClose)
    }

    // MARK: Archive

    func testJSONExportImportRoundTripIsLossless() throws {
        let (containerA, contextA) = makeStore()
        _ = containerA
        let plan = DemoData.createDemoPlan(year: 2027, context: contextA)
        RecurrenceService.materialize(plan: plan, from: Date(), through: AppCalendar.current.addingDays(5, to: Date()), context: contextA)
        var first = ArchiveService.makeArchive(for: plan)
        let data = try ArchiveCodec.encode(first)
        let decoded = try ArchiveCodec.decode(data)
        XCTAssertTrue(ArchiveCodec.validate(decoded).isEmpty, "\(ArchiveCodec.validate(decoded))")

        let (containerB, contextB) = makeStore()
        _ = containerB
        let imported = ArchiveService.importArchive(decoded, mode: .replace, target: nil, allPlans: [], context: contextB)
        var second = ArchiveService.makeArchive(for: imported)
        second.exportedAt = first.exportedAt
        first = first.canonicalized()
        second = second.canonicalized()
        XCTAssertEqual(second.goals, first.goals)
        XCTAssertEqual(second.actions, first.actions)
        XCTAssertEqual(second.budgetItems, first.budgetItems)
        XCTAssertEqual(second.reviews, first.reviews)
        XCTAssertEqual(second.promptAnswers, first.promptAnswers)
        XCTAssertEqual(second.plan, first.plan)
        XCTAssertEqual(second, first)
        XCTAssertEqual(try ArchiveCodec.encode(second), data)
    }

    func testMergeImportKeepsTheNewerCopy() throws {
        let (container, context) = makeStore()
        _ = container
        let plan = DemoData.createDemoPlan(year: 2027, context: context)
        var incoming = ArchiveService.makeArchive(for: plan)
        let goalID = incoming.goals[0].id
        incoming.goals[0].title = "Edited elsewhere"
        incoming.goals[0].updatedAt = Date.nowMillis.addingTimeInterval(3600)
        let merged = ArchiveService.importArchive(incoming, mode: .merge, target: plan, allPlans: [plan], context: context)
        XCTAssertEqual((merged.goals ?? []).first { $0.id == goalID }?.title, "Edited elsewhere")
        XCTAssertEqual(count(YearPlan.self, context), 1)
    }

    // MARK: Search and PDF

    func testSearchIndexesEverything() {
        let (container, context) = makeStore()
        _ = container
        let plan = DemoData.createDemoPlan(year: 2027, context: context)
        let index = SearchService.index(for: plan)
        let groups = index.groupedSearch("lisbon")
        XCTAssertTrue(groups.contains { $0.kind == .goal })
        XCTAssertTrue(groups.contains { $0.kind == .answer })
        XCTAssertFalse(index.search("pitches").isEmpty)
    }

    func testPlannerPDFHasEveryPage() throws {
        let (container, context) = makeStore()
        _ = container
        let plan = DemoData.createDemoPlan(year: 2027, context: context)
        for paper in PaperSize.allCases {
            let data = PlannerPDF.render(plan: plan, theme: .linenAndEspresso, paper: paper)
            XCTAssertEqual(String(decoding: data.prefix(4), as: UTF8.self), "%PDF")
            let document = try XCTUnwrap(PDFDocument(data: data))
            // Cover, identity, 3 annual, Tuesday, 6 pillars, 4 quarterly, 12 monthly, 2 budget, at least 1 review.
            XCTAssertGreaterThanOrEqual(document.pageCount, 31)
            let bounds = try XCTUnwrap(document.page(at: 0)).bounds(for: .mediaBox)
            XCTAssertEqual(bounds.size.width, paper.size.width, accuracy: 1)
            XCTAssertEqual(bounds.size.height, paper.size.height, accuracy: 1)
        }
    }

    func testWidgetSnapshotReflectsToday() {
        let (container, context) = makeStore()
        _ = container
        let plan = DemoData.createDemoPlan(year: 2027, context: context)
        let snapshot = WidgetSnapshotWriter.makeSnapshot(plan: plan, theme: .default)
        XCTAssertEqual(snapshot.planTitle, plan.title)
        XCTAssertEqual(snapshot.actions.count, PlanOps.actions(on: Date(), in: plan).filter { $0.status.countsTowardPlan }.prefix(12).count)
    }

    func testLargeDataStaysFast() {
        let (container, context) = makeStore()
        _ = container
        let plan = YearPlan(year: 2027)
        context.insert(plan)
        DemoData.addStressTestActions(count: 5000, to: plan, context: context)
        let start = Date()
        let index = SearchService.index(for: plan)
        _ = index.search("stress 4999")
        let today = PlanOps.actions(on: AppCalendar.current.date(year: 2027, month: 6, day: 1), in: plan)
        XCTAssertFalse(today.isEmpty)
        XCTAssertLessThan(Date().timeIntervalSince(start), 2.0, "Indexing and querying 5,000 actions should be quick even in debug builds")
    }
}
