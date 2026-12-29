import XCTest
@testable import YearOSCore

final class PlannerStructureTests: XCTestCase {
    func testSixteenSectionsWithPillarsFourThroughNine() {
        XCTAssertEqual(PlannerSection.allCases.count, 16)
        XCTAssertEqual(PlannerSection.allCases.map(\.number), Array(1...16))
        XCTAssertEqual(PlannerSection.allCases.compactMap(\.pillar), LifeArea.allCases)
        XCTAssertEqual(LifeArea.allCases.map(\.numberLabel), ["04", "05", "06", "07", "08", "09"])
        XCTAssertEqual(PlannerSection.body.previous, .ordinaryTuesday)
        XCTAssertEqual(PlannerSection.being.next, .fourQuarters)
        XCTAssertEqual(PlannerSection(pillar: .brand), .brand)
        XCTAssertEqual(PlannerSection.brand.accessibilityName, "Section 06, Brand")
        XCTAssertNil(PlannerSection.identity.previous)
        XCTAssertNil(PlannerSection.quarterlyAnnualReviews.next)
    }

    func testSixPillarsAndLooseNames() {
        XCTAssertEqual(LifeArea.allCases.map(\.displayName), ["Body", "Business", "Brand", "Brain", "Bank", "Being"])
        XCTAssertEqual(LifeArea(loose: "Brand"), .brand)
        XCTAssertEqual(LifeArea(loose: "money"), .bank)
        XCTAssertEqual(LifeArea(loose: "career"), .business)
        XCTAssertEqual(LifeArea(rawValue: "business"), .business, "Saved goals keep their pillar")
        XCTAssertEqual(AreaClassifier.infer("Grow my Instagram audience to 20k followers"), .brand)
        XCTAssertEqual(AreaClassifier.infer("Sign ten new clients"), .business)
    }

    func testOrdinaryDayParsesFreeTextAndRoundTrips() {
        let day = OrdinaryDay.parse("5:30 Wake, pray, journal\n6am — Pilates\nat 12:30 pm lunch\nNo time here\n7:15 p.m. dinner")
        XCTAssertEqual(day.rows.map(\.minutes), [330, 360, 750, 1155])
        XCTAssertEqual(day.rows[0].activity, "Wake, pray, journal")
        XCTAssertEqual(day.rows[1].activity, "Pilates")
        XCTAssertEqual(day.rows[0].timeLabel, "5:30 am")
        XCTAssertEqual(day.rows[2].timeLabel, "12:30 pm")
        XCTAssertEqual(OrdinaryDay.parse(day.storedText).rows.map(\.activity), day.rows.map(\.activity))
        XCTAssertTrue(OrdinaryDay.parse("2027 goals are big").rows.isEmpty)
    }

    func testGeneratorFillsPillarsDayBudgetAndFunding() {
        var a = OnboardingAnswers()
        a.fiveBiggest = ["Run a half marathon", "Save $20,000", "", "", ""]
        a.spiritual = "Pray every morning"
        a.setValue("I lead a design team at an agency", forKey: AnswerKey.currentWork)
        a.setValue("I never miss two workouts in a row\nI check my accounts every Sunday", forKey: AnswerKey.standards)
        a.setValue("Home $3,200\nCar: 600\nTrips $500/mo\nTithe $400", forKey: AnswerKey.priceTag)
        a.setValue("My salary\nThree retainer clients at $2,000", forKey: AnswerKey.funding)
        a.setValue("Time\nFear of being seen", forKey: AnswerKey.standing)
        a.setValue("I want to be known for warm, rigorous design", forKey: AnswerKey.brand)
        let draft = PlanTemplateGenerator.generate(from: a, year: 2027)
        XCTAssertEqual(draft.pillars.map(\.area), LifeArea.allCases)
        let body = draft.pillars.first { $0.area == .body }!
        XCTAssertEqual(body.target, "Run a half marathon")
        XCTAssertEqual(body.standard, "I never miss two workouts in a row")
        XCTAssertEqual(draft.pillars.first { $0.area == .business }?.now, "I lead a design team at an agency")
        XCTAssertEqual(draft.pillars.first { $0.area == .brain }?.standard, LifeArea.brain.defaultStandard)
        XCTAssertEqual(draft.areaGoals.first { $0.sourceKey == AnswerKey.brand }?.area, .brand)
        XCTAssertGreaterThanOrEqual(draft.ordinaryDay.rows.count, 8, "No times given, so a calm default day")
        XCTAssertTrue(draft.ordinaryDay.rows[0].activity.contains("Prayer"))
        let housing = draft.budgetItems.first { $0.category == .housing }
        XCTAssertEqual(housing?.monthlyAmount, 3200)
        XCTAssertEqual(draft.budgetItems.first { $0.category == .giving }?.monthlyAmount, 400)
        XCTAssertEqual(draft.budgetItems.filter { $0.category == .housing }.count, 1, "The skeleton row is replaced")
        XCTAssertEqual(draft.fundingSources.map(\.kind), [.salary, .freelance])
        XCTAssertEqual(draft.fundingSources[1].targetMonthly, 2000)
        XCTAssertEqual(draft.standing, ["Time", "Fear of being seen"])
    }
}

final class EditorialThemeTests: XCTestCase {
    func testDefaultIsPaperInkBurgundyTan() {
        let light = ThemeSpec.default.light
        XCTAssertEqual(light.background, "#F7F2EA")
        XCTAssertEqual(light.surface, "#EFE6D8")
        XCTAssertEqual(light.ink, "#17120F")
        XCTAssertEqual(light.accent, "#4A0E18")
        XCTAssertEqual(light.gold, "#C8A97E")
        XCTAssertEqual(light.hairline, "#DCD0BE")
        XCTAssertEqual(ThemeSpec.default.dark.background, "#14100D")
        XCTAssertEqual(ThemeSpec.default.dark.bandAccent, "#3A0B14")
        XCTAssertEqual(ThemeSpec.default.shape.cornerRadius, 0)
        XCTAssertEqual(ThemeSpec.default.decorations.celebration, CelebrationChoice.none)
        XCTAssertFalse(ThemeSpec.default.typography.uppercaseLabels)
    }

    func testEveryPresetPassesContrastAndHasNoPinkOrBlue() {
        for preset in ThemeSpec.presets {
            let failing = preset.contrastReport().filter { !$0.passes }.map { "\($0.id) \($0.ratio)" }
            XCTAssertTrue(failing.isEmpty, "\(preset.name): \(failing)")
            for palette in [preset.light, preset.dark] {
                for entry in ThemePalette.keyPaths {
                    let hex = palette[keyPath: entry.path]
                    XCTAssertNotNil(ColorMath.parse(hex), "\(preset.name) \(entry.key)")
                    XCTAssertFalse(Self.isPinkOrBlue(hex), "\(preset.name) \(entry.key) \(hex)")
                }
            }
        }
    }

    func testOldThemesStillOpen() throws {
        let old = ##"{"name":"Old","light":{"accent":"#7A2436","areas":{"body":"#D9480F"}},"decorations":{"checkboxStyle":"circle","celebration":"confetti"}}"##
        let (theme, _) = try ThemeSpec.parse(fromText: old)
        XCTAssertEqual(theme.light.accent, "#7A2436")
        XCTAssertEqual(theme.light.bandAccent, "#7A2436")
        XCTAssertEqual(theme.decorations.celebration, .confetti)
        XCTAssertEqual(theme.light.background, ThemeSpec.default.light.background)
    }

    static func isPinkOrBlue(_ hex: String) -> Bool {
        guard let c = ColorMath.parse(hex) else { return false }
        let maxC = max(c.red, c.green, c.blue), minC = min(c.red, c.green, c.blue)
        let l = (maxC + minC) / 2
        guard maxC - minC > 0.0001 else { return false }
        let s = l > 0.5 ? (maxC - minC) / (2 - maxC - minC) : (maxC - minC) / (maxC + minC)
        var h: Double
        if maxC == c.red { h = (c.green - c.blue) / (maxC - minC) } else if maxC == c.green { h = 2 + (c.blue - c.red) / (maxC - minC) } else { h = 4 + (c.red - c.green) / (maxC - minC) }
        h = (h * 60).truncatingRemainder(dividingBy: 360)
        if h < 0 { h += 360 }
        guard s >= 0.28, l >= 0.12, l <= 0.92 else { return false }
        return (290...345).contains(h) || (175...265).contains(h)
    }
}
