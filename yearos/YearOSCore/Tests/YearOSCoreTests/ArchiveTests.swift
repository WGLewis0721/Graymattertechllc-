import XCTest
@testable import YearOSCore

final class ArchiveTests: XCTestCase {
    static func sampleArchive() -> PlanArchive {
        let cal = PlanCalendar(timeZone: TimeZone(identifier: "UTC")!)
        let plan = PlanRecord(year: 2027, title: "2027 Is the Year of Execution", identityStatement: "I keep promises to myself.",
                              leavingBehind: "Snoozing\nOverspending", spiritualGoal: "Meditate", revenueTarget: Money(Decimal(string: "120000.75")!),
                              monthlyGrowthPercent: Money(Decimal(string: "2.5")!))
        let annual = GoalRecord(title: "Save $10,000", area: .bank, year: 2027, targetMetric: "Saved", targetValue: 10000,
                                currentValue: 1250.5, unit: "$", deadline: cal.date(year: 2027, month: 12, day: 31),
                                status: .inProgress, isHeadline: true, sourceKey: "fiveBiggest.1")
        let quarterly = GoalRecord(title: "Save $2,500", area: .bank, horizon: .quarterly, year: 2027, quarter: 1,
                                   parentID: annual.id, targetValue: 2500)
        let objective = ObjectiveRecord(title: "Open a high-yield account", month: 1, year: 2027, area: .bank, goalID: quarterly.id)
        let week = cal.weekStart(of: cal.date(year: 2027, month: 1, day: 4))
        let priority = PriorityRecord(title: "Automate savings", isoYear: 2027, weekNumber: 1, weekStartDate: week,
                                      area: .bank, goalID: annual.id)
        let template = ActionRecord(title: "Check balance", date: week, area: .bank, priorityID: priority.id, goalID: annual.id,
                                    estimatedMinutes: 5, scheduledTime: cal.date(year: 2027, month: 1, day: 4, hour: 8, minute: 15),
                                    recurrence: RecurrenceRule.weekly([2]).storageString)
        let instance = ActionRecord(title: "Check balance", date: cal.addingDays(7, to: week), area: .bank,
                                    status: .done, completedAt: .nowMillis, seriesID: template.id)
        let review = ReviewRecord(kind: .weekly, periodStart: week, periodEnd: cal.addingDays(6, to: week), wins: "Automated it",
                                  energyScore: 8, leavingBehindChecked: ["Snoozing"], headlineScores: [annual.id.uuidString: 7])
        return PlanArchive(
            plan: plan,
            goals: [annual, quarterly],
            goalProgress: [GoalProgressRecord(goalID: annual.id, value: 1250.5, note: "January")],
            objectives: [objective],
            priorities: [priority],
            actions: [template, instance],
            budgetItems: [BudgetItemRecord(name: "Rent", category: .housing, monthlyAmount: Money(Decimal(string: "2100.10")!))],
            fundingSources: [FundingSourceRecord(name: "Job", currentMonthly: 6000, targetMonthly: 7500, goalID: annual.id)],
            reviews: [review],
            dailyNotes: [DailyNoteRecord(date: week, wins: "Did it", reviewID: review.id)],
            promptAnswers: [PromptAnswerRecord(questionKey: "identity", questionText: "Describe…", answerText: "I keep promises to myself.")],
            attachments: [AttachmentRecord(relativePath: "Attachments/a.png", originalFilename: "me.png", dataBase64: "iVBORw0KGgo=")]
        )
    }

    func testJSONRoundTripIsLossless() throws {
        let archive = Self.sampleArchive()
        let data = try ArchiveCodec.encode(archive)
        let decoded = try ArchiveCodec.decode(data)
        XCTAssertEqual(decoded, archive.canonicalized())
        XCTAssertEqual(try ArchiveCodec.encode(decoded), data)
        XCTAssertEqual(decoded.plan.revenueTarget?.value, Decimal(string: "120000.75"))
        XCTAssertEqual(decoded.budgetItems[0].monthlyAmount.value, Decimal(string: "2100.1"))
    }

    func testMoneyIsWrittenAsString() throws {
        let data = try ArchiveCodec.encode(Self.sampleArchive())
        let text = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(text.contains("\"monthlyAmount\" : \"2100.1\""), text)
        XCTAssertTrue(text.contains("\"schemaVersion\" : 1"))
        XCTAssertTrue(text.contains("\"format\" : \"yearos.plan\""))
    }

    func testRejectsOtherFilesAndNewerVersions() {
        XCTAssertThrowsError(try ArchiveCodec.decode(Data("{\"hello\": 1}".utf8))) {
            XCTAssertEqual($0 as? ArchiveError, .notAnArchive)
        }
        XCTAssertThrowsError(try ArchiveCodec.decode(Data("not json".utf8))) {
            XCTAssertEqual($0 as? ArchiveError, .notAnArchive)
        }
        XCTAssertThrowsError(try ArchiveCodec.decode(Data("{\"format\":\"yearos.plan\",\"schemaVersion\":99}".utf8))) {
            XCTAssertEqual($0 as? ArchiveError, .unsupportedVersion(99))
        }
    }

    func testReadableErrorForBrokenRecord() throws {
        var text = String(decoding: try ArchiveCodec.encode(Self.sampleArchive()), as: UTF8.self)
        text = text.replacingOccurrences(of: "\"area\" : \"bank\"", with: "\"area\" : \"moon\"")
        XCTAssertThrowsError(try ArchiveCodec.decode(Data(text.utf8))) { error in
            guard case .unreadable(let detail) = error as? ArchiveError else { return XCTFail("\(error)") }
            XCTAssertTrue(detail.contains("moon"), detail)
        }
    }

    func testLooseAreaNamesAreAccepted() throws {
        var text = String(decoding: try ArchiveCodec.encode(Self.sampleArchive()), as: UTF8.self)
        text = text.replacingOccurrences(of: "\"area\" : \"bank\"", with: "\"area\" : \"money\"")
        let decoded = try ArchiveCodec.decode(Data(text.utf8))
        XCTAssertTrue(decoded.goals.allSatisfy { $0.area == .bank })
    }

    func testValidationFindsDanglingReferencesAndRepairFixesThem() {
        var archive = Self.sampleArchive()
        archive.goals[1].parentID = UUID()
        archive.actions[0].priorityID = UUID()
        archive.objectives[0].month = 14
        archive.goalProgress.append(GoalProgressRecord(goalID: UUID(), value: 1))
        let issues = ArchiveCodec.validate(archive)
        XCTAssertEqual(issues.filter { $0.severity == .error }.count, 0)
        XCTAssertGreaterThanOrEqual(issues.count, 4)
        let repaired = ArchiveCodec.repaired(archive)
        XCTAssertNil(repaired.goals[1].parentID)
        XCTAssertNil(repaired.actions[0].priorityID)
        XCTAssertEqual(repaired.objectives[0].month, 12)
        XCTAssertEqual(repaired.goalProgress.count, 1)
        XCTAssertTrue(ArchiveCodec.validate(repaired).isEmpty, "\(ArchiveCodec.validate(repaired))")
    }

    func testDuplicateIDsAreErrors() {
        var archive = Self.sampleArchive()
        archive.goals.append(archive.goals[0])
        XCTAssertTrue(ArchiveCodec.validate(archive).contains { $0.severity == .error })
    }

    func testMergeKeepsNewerRecordsAndAddsNewOnes() {
        let base = Self.sampleArchive()
        var incoming = base
        let later = base.goals[0].updatedAt.addingTimeInterval(60)
        let earlier = base.goals[1].updatedAt.addingTimeInterval(-60)
        incoming.goals[0].title = "Save $12,000"
        incoming.goals[0].updatedAt = later
        incoming.goals[1].title = "Stale edit"
        incoming.goals[1].updatedAt = earlier
        let newObjective = ObjectiveRecord(title: "Track spending", month: 2, year: 2027)
        incoming.objectives.append(newObjective)
        let merged = ArchiveMerger.merge(existing: base, incoming: incoming)
        XCTAssertEqual(merged.goals.first { $0.id == base.goals[0].id }?.title, "Save $12,000")
        XCTAssertEqual(merged.goals.first { $0.id == base.goals[1].id }?.title, base.goals[1].title)
        XCTAssertEqual(merged.objectives.count, 2)
        XCTAssertEqual(merged.actions.count, base.actions.count)
    }

    func testMergeOfDifferentPlanKeepsExistingPlanFields() {
        let base = Self.sampleArchive()
        var other = Self.sampleArchive()
        other.plan.title = "Other"
        let merged = ArchiveMerger.merge(existing: base, incoming: other)
        XCTAssertEqual(merged.plan.title, base.plan.title)
        XCTAssertEqual(merged.goals.count, base.goals.count + other.goals.count)
    }
}
