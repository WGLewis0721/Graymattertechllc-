import XCTest
@testable import YearOSCore

final class BudgetMathTests: XCTestCase {
    func testAnnualAmountRespectsActiveMonths() {
        let full = BudgetLine(name: "Rent", category: .housing, monthlyAmount: 2000)
        XCTAssertEqual(full.annualAmount, 24000)
        let summer = BudgetLine(name: "Camp", category: .lifestyle, monthlyAmount: 300, startMonth: 6, endMonth: 8)
        XCTAssertEqual(summer.activeMonthCount, 3)
        XCTAssertEqual(summer.annualAmount, 900)
        XCTAssertTrue(summer.isActive(inMonth: 7))
        XCTAssertFalse(summer.isActive(inMonth: 9))
    }

    func testInvertedOrOutOfRangeMonthsAreClamped() {
        let odd = BudgetLine(name: "Odd", category: .other, monthlyAmount: 10, startMonth: 11, endMonth: 3)
        XCTAssertEqual(odd.activeRange, 11...11)
        let wide = BudgetLine(name: "Wide", category: .other, monthlyAmount: 10, startMonth: -4, endMonth: 40)
        XCTAssertEqual(wide.activeRange, 1...12)
    }

    func testPriceTagUsesOnlyDreamOutflows() {
        let lines = [
            BudgetLine(name: "Dream home", category: .housing, monthlyAmount: 3000, isDreamLife: true),
            BudgetLine(name: "Trips", category: .travel, monthlyAmount: 1200, startMonth: 1, endMonth: 6, isDreamLife: true),
            BudgetLine(name: "Bonus", category: .other, kind: .income, monthlyAmount: 5000, isDreamLife: true),
            BudgetLine(name: "Current rent", category: .housing, monthlyAmount: 1400, isDreamLife: false)
        ]
        let tag = BudgetMath.dreamPriceTag(lines)
        XCTAssertEqual(tag.annual, 36000 + 7200)
        XCTAssertEqual(tag.monthly, 3600)
    }

    func testMonthlyAverageRoundsToCents() {
        let lines = [BudgetLine(name: "A", category: .food, monthlyAmount: 100, startMonth: 1, endMonth: 1)]
        XCTAssertEqual(BudgetMath.averageMonthlyOutflow(lines), Decimal(string: "8.33"))
    }

    func testDecimalHasNoFloatingPointDrift() {
        let lines = (0..<10).map { _ in BudgetLine(name: "Dime", category: .other, monthlyAmount: Decimal(string: "0.1")!) }
        XCTAssertEqual(lines.reduce(Decimal(0)) { $0 + $1.monthlyAmount }, 1)
    }

    func testCategoryTotalsLargestFirstAndSkipIncome() {
        let lines = [
            BudgetLine(name: "Gym", category: .health, monthlyAmount: 100),
            BudgetLine(name: "Therapy", category: .health, monthlyAmount: 200),
            BudgetLine(name: "Rent", category: .housing, monthlyAmount: 2000),
            BudgetLine(name: "Salary", category: .other, kind: .income, monthlyAmount: 9000)
        ]
        let totals = BudgetMath.categoryTotals(lines)
        XCTAssertEqual(totals.map(\.category), [.housing, .health])
        XCTAssertEqual(totals[1].monthly, 300)
        XCTAssertEqual(totals[1].annual, 3600)
        XCTAssertEqual(totals[1].lineCount, 2)
    }

    func testMonthlySummariesAndGap() {
        let lines = [
            BudgetLine(name: "Rent", category: .housing, monthlyAmount: 2000),
            BudgetLine(name: "Card", category: .debt, kind: .debtPayoff, monthlyAmount: 500, startMonth: 1, endMonth: 4),
            BudgetLine(name: "Save", category: .savings, kind: .savingsGoal, monthlyAmount: 1000),
            BudgetLine(name: "Tax refund", category: .other, kind: .income, monthlyAmount: 3000, startMonth: 4, endMonth: 4)
        ]
        let funding = [FundingLine(name: "Job", currentMonthly: 4000, targetMonthly: 6000)]
        let months = BudgetMath.monthlySummaries(lines, funding: funding)
        XCTAssertEqual(months.count, 12)
        XCTAssertEqual(months[0].expenses, 2500)
        XCTAssertEqual(months[0].savings, 1000)
        XCTAssertEqual(months[0].income, 4000)
        XCTAssertEqual(months[0].gap, -500)
        XCTAssertEqual(months[3].income, 7000)
        XCTAssertEqual(months[3].gap, -3500)
        XCTAssertEqual(months[4].expenses, 2000)
    }

    func testFundingGapAndClosure() {
        let lines = [BudgetLine(name: "Dream", category: .housing, monthlyAmount: 10000)]
        let funding = [
            FundingLine(name: "Job", currentMonthly: 5000, targetMonthly: 6000),
            FundingLine(name: "Studio", kind: .businessRevenue, currentMonthly: 1000, targetMonthly: 2000)
        ]
        let a = BudgetMath.fundingAnalysis(lines, funding: funding, monthlyGrowthPercent: 5)
        XCTAssertEqual(a.dreamMonthlyCost, 10000)
        XCTAssertEqual(a.currentIncome, 6000)
        XCTAssertEqual(a.targetIncome, 8000)
        XCTAssertEqual(a.currentGap, 4000)
        XCTAssertEqual(a.targetGap, 2000)
        XCTAssertEqual(a.gapClosedAtTarget, 2000)
        XCTAssertEqual(a.shareClosedAtTarget, 0.5, accuracy: 0.0001)
        XCTAssertEqual(a.surplusAtTarget, 0)
        // 6000 × 1.05^n ≥ 10000 → n = 11 (1.05^10 = 1.629, 1.05^11 = 1.710).
        XCTAssertEqual(a.monthsToClose, 11)
        // 6000 × 1.05^n ≥ 8000 → n = 6 (1.05^5 = 1.276, 1.05^6 = 1.340).
        XCTAssertEqual(a.monthsToTarget, 6)
    }

    func testMonthsToCloseEdgeCases() {
        XCTAssertEqual(BudgetMath.monthsToReach(100, from: 100, monthlyGrowthPercent: 0), 0)
        XCTAssertNil(BudgetMath.monthsToReach(100, from: 50, monthlyGrowthPercent: 0))
        XCTAssertNil(BudgetMath.monthsToReach(100, from: 0, monthlyGrowthPercent: 10))
        XCTAssertNil(BudgetMath.monthsToReach(1_000_000_000, from: 1, monthlyGrowthPercent: Decimal(string: "0.1")!))
        XCTAssertEqual(BudgetMath.monthsToReach(200, from: 100, monthlyGrowthPercent: 100), 1)
    }

    func testNoGapWhenIncomeCoversDream() {
        let lines = [BudgetLine(name: "Dream", category: .housing, monthlyAmount: 1000)]
        let a = BudgetMath.fundingAnalysis(lines, funding: [FundingLine(name: "Job", currentMonthly: 3000, targetMonthly: 3000)],
                                           monthlyGrowthPercent: 0)
        XCTAssertEqual(a.currentGap, 0)
        XCTAssertEqual(a.shareClosedAtTarget, 1)
        XCTAssertEqual(a.monthsToClose, 0)
        XCTAssertEqual(a.surplusAtTarget, 2000)
    }

    func testScenarioFilter() {
        let lines = [
            BudgetLine(name: "A", category: .food, monthlyAmount: 1, isDreamLife: true),
            BudgetLine(name: "B", category: .food, monthlyAmount: 1, isDreamLife: false)
        ]
        XCTAssertEqual(BudgetMath.lines(lines, in: .dream).map(\.name), ["A"])
        XCTAssertEqual(BudgetMath.lines(lines, in: .current).map(\.name), ["B"])
    }

    func testCSV() {
        let months = BudgetMath.monthlySummaries([BudgetLine(name: "Rent", category: .housing, monthlyAmount: Decimal(string: "1000.5")!)],
                                                 funding: [FundingLine(name: "Job", currentMonthly: 2000, targetMonthly: 2000)])
        let csv = BudgetMath.csv(months, year: 2027)
        let rows = csv.split(separator: "\n")
        XCTAssertEqual(rows.count, 14)
        XCTAssertEqual(rows[0], "Month,Income,Expenses,Savings,Gap")
        XCTAssertEqual(rows[1], "January 2027,2000,1000.5,0,-999.5")
        XCTAssertEqual(rows[13], "Total,24000,12006,0,-11994")
    }
}
