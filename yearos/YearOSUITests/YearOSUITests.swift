import XCTest

/// End-to-end flows. Every launch uses `-uiTesting`: a temporary store and
/// private settings, so the tests never touch real data.
@MainActor
final class YearOSUITests: XCTestCase {
    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + arguments
        app.launch()
        return app
    }

    private func element(_ app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func labeled(_ app: XCUIApplication, beginningWith prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// Lets a screen transition finish before the next click.
    private func settle() {
        usleep(500_000)
    }

    func testCompleteOnboarding() {
        let app = launch()
        let begin = app.buttons["onboarding-begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10))
        begin.click()

        let identity = element(app, "answer-identity")
        XCTAssertTrue(identity.waitForExistence(timeout: 5))
        identity.click()
        identity.typeText("I keep my promises to myself.")
        app.buttons["onboarding-continue"].click()
        settle()

        let first = element(app, "answer-fiveBiggest.1")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.click()
        first.typeText("Save $10,000")
        for _ in 0..<4 {
            settle()
            let next = app.buttons["onboarding-continue"]
            XCTAssertTrue(next.waitForExistence(timeout: 5))
            next.click()
        }
        settle()
        let build = app.buttons["onboarding-continue"]
        XCTAssertTrue(build.waitForExistence(timeout: 5))
        build.click()
        settle()

        XCTAssertTrue(element(app, "onboarding-ready").waitForExistence(timeout: 5))
        app.buttons["onboarding-enter"].click()
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))
    }

    func testAddAndCompleteADailyAction() {
        let app = launch(["-seedDemo"])
        let field = app.textFields["today-add"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.click()
        field.typeText("UI test action\r")
        let check = app.buttons["check-UI test action"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        XCTAssertEqual(check.value as? String, "Not done")
        check.click()
        XCTAssertTrue(app.buttons["check-UI test action"].waitForExistence(timeout: 5))
        let done = NSPredicate(format: "value == %@", "Done")
        expectation(for: done, evaluatedWith: app.buttons["check-UI test action"])
        waitForExpectations(timeout: 5)
    }

    func testCreateAGoalAndLinkAPriority() {
        let app = launch(["-seedDemo"])
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))
        app.typeKey("3", modifierFlags: .command)
        let addGoal = app.textFields["add-goal-business"]
        XCTAssertTrue(addGoal.waitForExistence(timeout: 5))
        addGoal.click()
        addGoal.typeText("Land a speaking gig\r")
        XCTAssertTrue(labeled(app, beginningWith: "Land a speaking gig").waitForExistence(timeout: 5))

        app.typeKey("1", modifierFlags: .command)
        let addPriority = app.textFields["today-add-priority"]
        XCTAssertTrue(addPriority.waitForExistence(timeout: 5))
        addPriority.click()
        addPriority.typeText("Pitch three conferences #business\r")
        let priority = labeled(app, beginningWith: "Priority: Pitch three conferences")
        XCTAssertTrue(priority.waitForExistence(timeout: 5))
        priority.click()

        let goalPicker = app.popUpButtons["Goal"]
        XCTAssertTrue(goalPicker.waitForExistence(timeout: 5))
        goalPicker.click()
        let option = app.menuItems.matching(NSPredicate(format: "title ENDSWITH %@", "Land a speaking gig")).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.click()
        expectation(for: NSPredicate(format: "value CONTAINS %@", "Land a speaking gig"), evaluatedWith: app.popUpButtons["Goal"])
        waitForExpectations(timeout: 5)
    }

    func testEditingABudgetLineUpdatesTheTotals() {
        let app = launch(["-seedDemo"])
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))
        app.typeKey("5", modifierFlags: .command)
        let total = element(app, "budget-monthly-total")
        XCTAssertTrue(total.waitForExistence(timeout: 5))
        let before = total.label
        let amount = app.textFields["budget-amount-housing-0"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.click()
        amount.typeKey("a", modifierFlags: .command)
        amount.typeText("9999\r")
        let changed = NSPredicate(format: "label != %@", before)
        expectation(for: changed, evaluatedWith: element(app, "budget-monthly-total"))
        waitForExpectations(timeout: 5)
    }

    func testExportPlannerPDF() {
        let app = launch(["-seedDemo", "-exportToTemporary"])
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))
        app.typeKey("e", modifierFlags: .command)
        let toast = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Planner PDF saved")).firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 20))
    }
}
