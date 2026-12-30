import Foundation

/// A value copy of one budget row, used for all budget arithmetic.
public struct BudgetLine: Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var category: BudgetCategory
    public var kind: BudgetKind
    public var monthlyAmount: Decimal
    public var startMonth: Int
    public var endMonth: Int
    public var isDreamLife: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        category: BudgetCategory,
        kind: BudgetKind = .expense,
        monthlyAmount: Decimal,
        startMonth: Int = 1,
        endMonth: Int = 12,
        isDreamLife: Bool = true
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.kind = kind
        self.monthlyAmount = monthlyAmount
        self.startMonth = startMonth
        self.endMonth = endMonth
        self.isDreamLife = isDreamLife
    }

    /// The months the line is active, clamped to 1...12. A line whose end is
    /// before its start is treated as a single month.
    public var activeRange: ClosedRange<Int> {
        let start = min(max(startMonth, 1), 12)
        let end = min(max(endMonth, start), 12)
        return start...end
    }

    public func isActive(inMonth month: Int) -> Bool { activeRange.contains(month) }

    public var activeMonthCount: Int { activeRange.count }

    public var annualAmount: Decimal { monthlyAmount * Decimal(activeMonthCount) }
}

/// A value copy of one funding source.
public struct FundingLine: Sendable, Hashable, Identifiable {
    public var id: UUID
    public var name: String
    public var kind: FundingKind
    public var currentMonthly: Decimal
    public var targetMonthly: Decimal

    public init(id: UUID = UUID(), name: String, kind: FundingKind = .salary, currentMonthly: Decimal, targetMonthly: Decimal) {
        self.id = id
        self.name = name
        self.kind = kind
        self.currentMonthly = currentMonthly
        self.targetMonthly = targetMonthly
    }
}

/// Which list of budget rows is being looked at. Rows flagged
/// `isDreamLife` price the dream life; the others describe life today.
public enum BudgetScenario: String, CaseIterable, Codable, Sendable, Identifiable {
    case current, dream

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .current: "Current life"
        case .dream: "Dream life"
        }
    }
}

public struct CategoryTotal: Sendable, Hashable, Identifiable {
    public var category: BudgetCategory
    public var monthly: Decimal
    public var annual: Decimal
    public var lineCount: Int
    public var id: String { category.rawValue }
}

public struct MonthSummary: Sendable, Hashable, Identifiable {
    public var month: Int
    public var income: Decimal
    public var expenses: Decimal
    public var savings: Decimal
    public var id: Int { month }

    /// Money out minus money in. Positive means a shortfall, negative a surplus.
    public var gap: Decimal { expenses + savings - income }
}

public struct FundingAnalysis: Sendable, Hashable {
    /// Average monthly cost of the dream life (annual outflow ÷ 12).
    public var dreamMonthlyCost: Decimal
    public var dreamAnnualCost: Decimal
    public var currentIncome: Decimal
    public var targetIncome: Decimal
    /// How far current income falls short of the dream life each month (0 if it doesn't).
    public var currentGap: Decimal
    /// How far target income would fall short (0 if target covers it).
    public var targetGap: Decimal
    /// The part of today's gap that reaching target income would close.
    public var gapClosedAtTarget: Decimal
    /// `gapClosedAtTarget` as a share of `currentGap`, 0...1. 1 when there is no gap.
    public var shareClosedAtTarget: Double
    /// Target income minus dream cost when positive.
    public var surplusAtTarget: Decimal
    /// Months until current income, growing at the entered monthly rate,
    /// covers the dream life. 0 when it already does; nil when it never will
    /// at that rate (or would take longer than 50 years).
    public var monthsToClose: Int?
    /// Months until current income reaches the target at the same rate.
    public var monthsToTarget: Int?
}

public enum BudgetMath {
    public static func lines(_ lines: [BudgetLine], in scenario: BudgetScenario) -> [BudgetLine] {
        lines.filter { scenario == .dream ? $0.isDreamLife : !$0.isDreamLife }
    }

    public static func annualOutflow(_ lines: [BudgetLine]) -> Decimal {
        lines.filter { $0.kind.isOutflow }.reduce(Decimal(0)) { $0 + $1.annualAmount }
    }

    public static func annualIncome(_ lines: [BudgetLine]) -> Decimal {
        lines.filter { !$0.kind.isOutflow }.reduce(Decimal(0)) { $0 + $1.annualAmount }
    }

    /// Annual outflow spread evenly over twelve months, rounded to cents.
    public static func averageMonthlyOutflow(_ lines: [BudgetLine]) -> Decimal {
        rounded(annualOutflow(lines) / 12)
    }

    public static func outflow(inMonth month: Int, _ lines: [BudgetLine]) -> Decimal {
        lines.filter { $0.kind.isOutflow && $0.isActive(inMonth: month) }
            .reduce(Decimal(0)) { $0 + $1.monthlyAmount }
    }

    /// The headline "price tag": dream-life outflow per month (average) and per year.
    public static func dreamPriceTag(_ allLines: [BudgetLine]) -> (monthly: Decimal, annual: Decimal) {
        let dream = lines(allLines, in: .dream)
        return (averageMonthlyOutflow(dream), annualOutflow(dream))
    }

    /// Totals per category, largest first. Income rows are left out unless asked for.
    public static func categoryTotals(_ lines: [BudgetLine], includeIncome: Bool = false) -> [CategoryTotal] {
        var map: [BudgetCategory: CategoryTotal] = [:]
        for line in lines where includeIncome || line.kind.isOutflow {
            var total = map[line.category] ?? CategoryTotal(category: line.category, monthly: 0, annual: 0, lineCount: 0)
            total.monthly += line.monthlyAmount
            total.annual += line.annualAmount
            total.lineCount += 1
            map[line.category] = total
        }
        let order = BudgetCategory.allCases
        return map.values.sorted {
            if $0.annual != $1.annual { return $0.annual > $1.annual }
            return (order.firstIndex(of: $0.category) ?? 0) < (order.firstIndex(of: $1.category) ?? 0)
        }
    }

    /// Twelve rows of income, expenses (expenses plus debt payoff), savings
    /// and gap for the given rows. Income is the funding sources' current
    /// monthly income plus any income rows active that month.
    public static func monthlySummaries(_ lines: [BudgetLine], funding: [FundingLine]) -> [MonthSummary] {
        let baseIncome = funding.reduce(Decimal(0)) { $0 + $1.currentMonthly }
        return (1...12).map { month in
            var summary = MonthSummary(month: month, income: baseIncome, expenses: 0, savings: 0)
            for line in lines where line.isActive(inMonth: month) {
                switch line.kind {
                case .income: summary.income += line.monthlyAmount
                case .expense, .debtPayoff: summary.expenses += line.monthlyAmount
                case .savingsGoal: summary.savings += line.monthlyAmount
                }
            }
            return summary
        }
    }

    /// The funding strategy: dream-life cost against current and target
    /// income, the gap, and how long growth would take to close it.
    public static func fundingAnalysis(
        _ allLines: [BudgetLine],
        funding: [FundingLine],
        monthlyGrowthPercent: Decimal
    ) -> FundingAnalysis {
        let price = dreamPriceTag(allLines)
        let current = funding.reduce(Decimal(0)) { $0 + $1.currentMonthly }
        let target = funding.reduce(Decimal(0)) { $0 + $1.targetMonthly }
        let currentGap = max(Decimal(0), price.monthly - current)
        let targetGap = max(Decimal(0), price.monthly - target)
        let closed = max(Decimal(0), currentGap - targetGap)
        let share: Double
        if currentGap == 0 {
            share = 1
        } else {
            share = min(1, max(0, NSDecimalNumber(decimal: closed / currentGap).doubleValue))
        }
        return FundingAnalysis(
            dreamMonthlyCost: price.monthly,
            dreamAnnualCost: price.annual,
            currentIncome: current,
            targetIncome: target,
            currentGap: currentGap,
            targetGap: targetGap,
            gapClosedAtTarget: closed,
            shareClosedAtTarget: share,
            surplusAtTarget: max(Decimal(0), target - price.monthly),
            monthsToClose: monthsToReach(price.monthly, from: current, monthlyGrowthPercent: monthlyGrowthPercent),
            monthsToTarget: target > current
                ? monthsToReach(target, from: current, monthlyGrowthPercent: monthlyGrowthPercent)
                : 0
        )
    }

    /// Smallest whole number of months after which `start`, compounding by
    /// `monthlyGrowthPercent` each month, reaches `target`.
    public static func monthsToReach(
        _ target: Decimal,
        from start: Decimal,
        monthlyGrowthPercent: Decimal,
        cap: Int = 600
    ) -> Int? {
        if start >= target { return 0 }
        guard start > 0, monthlyGrowthPercent > 0 else { return nil }
        let factor = 1 + monthlyGrowthPercent / 100
        var value = start
        for month in 1...cap {
            value = rounded(value * factor, scale: 6)
            if value >= target { return month }
        }
        return nil
    }

    public static func rounded(_ value: Decimal, scale: Int = 2) -> Decimal {
        var input = value
        var output = Decimal()
        NSDecimalRound(&output, &input, scale, .plain)
        return output
    }

    /// Plain CSV of the twelve-month summary. Amounts use a dot decimal
    /// separator and no grouping so any spreadsheet can read them.
    public static func csv(_ summaries: [MonthSummary], year: Int) -> String {
        var rows = ["Month,Income,Expenses,Savings,Gap"]
        for s in summaries {
            let name = "\(PlanCalendar.monthName(s.month)) \(year)"
            rows.append([name, plain(s.income), plain(s.expenses), plain(s.savings), plain(s.gap)].joined(separator: ","))
        }
        let totals = summaries.reduce((Decimal(0), Decimal(0), Decimal(0))) {
            ($0.0 + $1.income, $0.1 + $1.expenses, $0.2 + $1.savings)
        }
        rows.append(["Total", plain(totals.0), plain(totals.1), plain(totals.2), plain(totals.1 + totals.2 - totals.0)].joined(separator: ","))
        return rows.joined(separator: "\n") + "\n"
    }

    static func plain(_ value: Decimal) -> String {
        NSDecimalNumber(decimal: rounded(value)).stringValue
    }
}
