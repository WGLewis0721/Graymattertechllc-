import XCTest

/// End-to-end flows. Every launch uses `-uiTesting`: a temporary store and
/// private settings, so the tests never touch real data. `-seedMinimal`
/// starts with a small finished plan so every control is on screen.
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

    /// Matches on the label or the value: macOS reports some text as one and some as the other.
    private func text(_ app: XCUIApplication, beginningWith prefix: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@ OR value BEGINSWITH %@", prefix, prefix))
            .firstMatch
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
        let app = launch(["-seedMinimal"])
        let field = app.textFields["today-add"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.click()
        field.typeText("Stretch for ten minutes #body\r")
        let check = app.buttons["check-Stretch for ten minutes"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        XCTAssertEqual(check.value as? String, "Not done")
        check.click()
        expectation(for: NSPredicate(format: "value == %@", "Done"), evaluatedWith: app.buttons["check-Stretch for ten minutes"])
        waitForExpectations(timeout: 5)
    }

    func testCreateAGoalAndLinkAPriority() {
        let app = launch(["-seedMinimal"])
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))

        app.typeKey("n", modifierFlags: [.command, .shift])
        let title = element(app, "goal-editor-title")
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        title.click()
        title.typeText("Land a speaking gig")
        app.buttons["goal-editor-save"].click()
        settle()

        app.typeKey("1", modifierFlags: .command)
        let addPriority = app.textFields["today-add-priority"]
        XCTAssertTrue(addPriority.waitForExistence(timeout: 5))
        addPriority.click()
        addPriority.typeText("Pitch three conferences #business\r")
        let priority = element(app, "priority-Pitch three conferences")
        XCTAssertTrue(priority.waitForExistence(timeout: 5))
        priority.click()

        let goalPicker = app.popUpButtons["priority-goal-picker"]
        XCTAssertTrue(goalPicker.waitForExistence(timeout: 5))
        goalPicker.click()
        let option = app.menuItems.matching(NSPredicate(format: "title ENDSWITH %@", "Land a speaking gig")).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.click()
        expectation(for: NSPredicate(format: "value CONTAINS %@", "Land a speaking gig"), evaluatedWith: app.popUpButtons["priority-goal-picker"])
        waitForExpectations(timeout: 5)
    }

    func testEditingABudgetLineUpdatesTheTotals() {
        let app = launch(["-seedMinimal"])
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))
        app.typeKey("5", modifierFlags: .command)
        let total = element(app, "budget-monthly-total")
        XCTAssertTrue(total.waitForExistence(timeout: 5))
        let before = total.label
        XCTAssertFalse(before.isEmpty)
        let amount = app.textFields["budget-amount-housing-0"]
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.click()
        amount.typeKey("a", modifierFlags: .command)
        amount.typeText("2400\r")
        expectation(for: NSPredicate(format: "label != %@", before), evaluatedWith: element(app, "budget-monthly-total"))
        waitForExpectations(timeout: 5)
        XCTAssertTrue(element(app, "budget-monthly-total").label.contains("2,400") || element(app, "budget-monthly-total").label.contains("2400"))
    }

    func testExportPlannerPDF() {
        let app = launch(["-seedMinimal", "-exportToTemporary"])
        XCTAssertTrue(element(app, "today-list").waitForExistence(timeout: 10))
        app.typeKey("e", modifierFlags: .command)
        let toast = element(app, "toast-message")
        XCTAssertTrue(toast.waitForExistence(timeout: 20))
        let message = toast.label + " " + ((toast.value as? String) ?? "")
        XCTAssertTrue(message.contains("Planner PDF saved"), message)
    }
}
