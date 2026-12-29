import SwiftUI
import YearOSCore

/// Builds the page views for a planner PDF, paginating long lists.
@MainActor
struct PDFPageFactory {
    let plan: YearPlan
    let theme: ResolvedTheme
    let paper: PaperSize
    let headerSection: String?

    func pages(for sections: [PlannerSection]) -> [AnyView] {
        var pages: [AnyView] = []
        func add<V: View>(_ title: String, @ViewBuilder _ content: () -> V) {
            pages.append(AnyView(PDFPage(title: title, header: header(title), pageNumber: pages.count + 1) { content() }))
        }
        for section in sections {
            switch section {
            case .cover:
                pages.append(AnyView(PDFCover(plan: plan)))
            case .define:
                add("Define") { PDFDefine(plan: plan) }
            case .annual:
                for chunk in LifeArea.allCases.chunked(into: 2) {
                    add("Annual goals") { PDFAnnual(plan: plan, areas: chunk) }
                }
            case .quarterly:
                for quarter in 1...4 {
                    add("Quarter \(quarter)") { PDFQuarter(plan: plan, quarter: quarter) }
                }
            case .monthly:
                for month in 1...12 {
                    add(PlanCalendar.monthName(month)) { PDFMonth(plan: plan, month: month) }
                }
            case .budget:
                add("Your dream life has a price tag") { PDFBudget(plan: plan) }
                add("Funding strategy and annual summary") { PDFFunding(plan: plan) }
            case .reviews:
                let reviews = plan.sortedReviews
                if reviews.isEmpty {
                    add("Reviews") { PDFReviewBlank() }
                } else {
                    for chunk in reviews.reversed().chunked(into: 3) {
                        add("Reviews") { PDFReviews(reviews: chunk) }
                    }
                }
            }
        }
        return pages
    }

    private func header(_ title: String) -> String {
        let date = Date().formatted(date: .abbreviated, time: .omitted)
        let section = headerSection.map { "\($0) · " } ?? ""
        return "\(Brand.appName) · \(plan.year) · \(section)\(title) · \(date)"
    }
}

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}

// MARK: - Page chrome

struct PDFPage<Content: View>: View {
    @Environment(\.theme) private var theme
    var title: String
    var header: String
    var pageNumber: Int
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(header).font(.system(size: 8)).foregroundStyle(theme.inkSecondary)
                Spacer()
                Text("\(pageNumber)").font(.system(size: 8)).foregroundStyle(theme.inkSecondary)
            }
            Text(title)
                .font(theme.font(.display))
                .foregroundStyle(theme.ink)
            Rectangle().fill(theme.accent).frame(width: 48, height: 3)
            content
            Spacer(minLength: 0)
        }
        .padding(44)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.background)
    }
}

struct PDFCover: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            Text(Brand.appName.uppercased())
                .font(.system(size: 12, weight: .bold))
                .tracking(4)
                .foregroundStyle(theme.onAccent.opacity(0.85))
            Text(String(plan.year))
                .font(theme.font(.numeral(150)))
                .foregroundStyle(theme.onAccent)
            Text(plan.title)
                .font(theme.font(.display))
                .foregroundStyle(theme.onAccent)
            Text(Brand.tagline)
                .font(.system(size: 14))
                .foregroundStyle(theme.onAccent.opacity(0.85))
            Spacer()
            if !plan.identityStatement.isEmpty {
                Text(plan.identityStatement)
                    .font(.system(size: 12, design: .serif).italic())
                    .foregroundStyle(theme.onAccent.opacity(0.9))
                    .lineLimit(6)
            }
        }
        .padding(56)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(theme.accent)
    }
}

struct PDFBlock: View {
    @Environment(\.theme) private var theme
    var label: String
    var text: String
    var lines: Int = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).font(.system(size: 8, weight: .bold)).tracking(1).foregroundStyle(theme.accent)
            Text(text.isEmpty ? " " : text)
                .font(.system(size: 10))
                .foregroundStyle(theme.ink)
                .lineLimit(lines)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(theme.hairline, lineWidth: 0.75))
    }
}

// MARK: - Sections

struct PDFDefine: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PDFBlock(label: "Who I am becoming", text: plan.identityStatement, lines: 9)
            VStack(alignment: .leading, spacing: 4) {
                Text("FIVE BIGGEST ACCOMPLISHMENTS").font(.system(size: 8, weight: .bold)).tracking(1).foregroundStyle(theme.accent)
                ForEach(Array(plan.headlineGoals.prefix(5).enumerated()), id: \.offset) { index, goal in
                    HStack(alignment: .top) {
                        Text("\(index + 1)").font(theme.font(.numeral(18))).foregroundStyle(theme.accent).frame(width: 22)
                        Text(goal.title).font(.system(size: 11))
                        Spacer()
                        Text(Formatters.percent(goal.progress)).font(.system(size: 9)).foregroundStyle(theme.inkSecondary)
                    }
                }
            }
            HStack(alignment: .top, spacing: 10) {
                PDFBlock(label: "Spiritual", text: plan.spiritualGoal, lines: 3)
                PDFBlock(label: "Mental", text: plan.mentalGoal, lines: 3)
            }
            HStack(alignment: .top, spacing: 10) {
                PDFBlock(label: "Physical", text: plan.physicalGoal, lines: 3)
                PDFBlock(label: "Emotional", text: plan.emotionalGoal, lines: 3)
            }
            PDFBlock(label: "Leaving behind in \(plan.year - 1)", text: plan.leavingBehind, lines: 5)
            HStack(alignment: .top, spacing: 10) {
                PDFBlock(label: "Health", text: plan.routineHealth, lines: 2)
                PDFBlock(label: "Fitness", text: plan.routineFitness, lines: 2)
                PDFBlock(label: "Nutrition", text: plan.routineNutrition, lines: 2)
                PDFBlock(label: "Sleep", text: plan.routineSleep, lines: 2)
            }
        }
    }
}

struct PDFAnnual: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan
    var areas: [LifeArea]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(areas) { area in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Circle().fill(theme.color(area)).frame(width: 8, height: 8)
                        Text(area.fullName.uppercased()).font(.system(size: 10, weight: .bold)).tracking(1)
                    }
                    let goals = plan.goals(horizon: .annual, area: area)
                    if goals.isEmpty {
                        PDFBlock(label: "Goal", text: "", lines: 2)
                    }
                    ForEach(goals.prefix(6)) { goal in
                        HStack(alignment: .firstTextBaseline) {
                            Text(goal.isHeadline ? "★" : "•").foregroundStyle(theme.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.title).font(.system(size: 11, weight: .semibold))
                                if goal.hasMetric {
                                    Text("\(Formatters.metric(goal.currentValue, unit: goal.unit)) of \(Formatters.metric(goal.targetValue ?? 0, unit: goal.unit))")
                                        .font(.system(size: 9)).foregroundStyle(theme.inkSecondary)
                                }
                            }
                            Spacer()
                            Text(Formatters.percent(goal.progress)).font(.system(size: 9)).foregroundStyle(theme.inkSecondary)
                        }
                    }
                }
            }
        }
    }
}

struct PDFQuarter: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan
    var quarter: Int

    var body: some View {
        let goals = plan.goals(horizon: .quarterly).filter { $0.quarter == quarter }
        VStack(alignment: .leading, spacing: 8) {
            Text(PlanCalendar.months(inQuarter: quarter).map { PlanCalendar.monthName($0) }.joined(separator: " · "))
                .font(.system(size: 10)).foregroundStyle(theme.inkSecondary)
            if goals.isEmpty { PDFBlock(label: "Quarterly goals", text: "", lines: 8) }
            ForEach(goals.prefix(16)) { goal in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Circle().fill(theme.color(goal.area)).frame(width: 6, height: 6)
                    Text(goal.title).font(.system(size: 10.5))
                    Spacer()
                    if let parent = goal.parentGoal {
                        Text(parent.title).font(.system(size: 8)).foregroundStyle(theme.inkSecondary).lineLimit(1).frame(maxWidth: 180, alignment: .trailing)
                    }
                }
            }
        }
    }
}

struct PDFMonth: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan
    var month: Int

    var body: some View {
        let cal = AppCalendar.current
        let grid = cal.monthGrid(year: plan.year, month: month)
        let objectives = plan.objectives(month: month)
        VStack(alignment: .leading, spacing: 10) {
            Grid(horizontalSpacing: 0, verticalSpacing: 0) {
                GridRow {
                    ForEach(PlanCalendar.shortWeekdayNames, id: \.self) { name in
                        Text(name.uppercased()).font(.system(size: 7, weight: .bold)).foregroundStyle(theme.inkSecondary)
                            .frame(maxWidth: .infinity).padding(.bottom, 3)
                    }
                }
                ForEach(Array(grid.chunked(into: 7).enumerated()), id: \.offset) { _, week in
                    GridRow {
                        ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                            ZStack(alignment: .topLeading) {
                                Rectangle().strokeBorder(theme.hairline, lineWidth: 0.5)
                                if let day {
                                    let count = PlanOps.actions(on: day, in: plan).count
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text("\(cal.dayOfMonth(of: day))").font(.system(size: 8, weight: .semibold))
                                        if count > 0 {
                                            Text("\(count) actions").font(.system(size: 6)).foregroundStyle(theme.inkSecondary)
                                        }
                                    }
                                    .padding(3)
                                }
                            }
                            .frame(height: 52)
                        }
                    }
                }
            }
            Text("OBJECTIVES").font(.system(size: 8, weight: .bold)).tracking(1).foregroundStyle(theme.accent)
            if objectives.isEmpty { PDFBlock(label: "Objectives", text: "", lines: 4) }
            ForEach(objectives.prefix(12)) { objective in
                HStack(spacing: 6) {
                    Text(objective.isDone ? "☑" : "☐").font(.system(size: 10))
                    Text(objective.title).font(.system(size: 10))
                    Spacer()
                    if let area = objective.area {
                        Text(area.displayName).font(.system(size: 8)).foregroundStyle(theme.color(area))
                    }
                }
            }
        }
    }
}

struct PDFBudget: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan

    var body: some View {
        let lines = plan.budgetLines
        let tag = BudgetMath.dreamPriceTag(lines)
        let totals = BudgetMath.categoryTotals(BudgetMath.lines(lines, in: .dream))
        let code = plan.currencyCode
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 40) {
                VStack(alignment: .leading) {
                    Text(Formatters.money(tag.monthly, code: code)).font(theme.font(.numeral(40))).foregroundStyle(theme.accent)
                    Text("PER MONTH").font(.system(size: 8, weight: .bold)).foregroundStyle(theme.inkSecondary)
                }
                VStack(alignment: .leading) {
                    Text(Formatters.money(tag.annual, code: code)).font(theme.font(.numeral(40)))
                    Text("PER YEAR").font(.system(size: 8, weight: .bold)).foregroundStyle(theme.inkSecondary)
                }
            }
            Text("MONTHLY COST BREAKDOWN").font(.system(size: 8, weight: .bold)).tracking(1).foregroundStyle(theme.accent)
            ForEach(totals) { total in
                HStack {
                    Text(total.category.displayName).font(.system(size: 10, weight: .semibold))
                    Spacer()
                    Text(Formatters.money(total.monthly, code: code)).font(.system(size: 10)).monospacedDigit()
                    Text(Formatters.money(total.annual, code: code)).font(.system(size: 10)).monospacedDigit().frame(width: 90, alignment: .trailing)
                }
                ForEach(plan.sortedBudgetItems.filter { $0.isDreamLife && $0.category == total.category }) { item in
                    HStack {
                        Text("    \(item.name)").font(.system(size: 9)).foregroundStyle(theme.inkSecondary)
                        Spacer()
                        Text(Formatters.money(item.monthlyAmount, code: code)).font(.system(size: 9)).monospacedDigit().foregroundStyle(theme.inkSecondary)
                    }
                }
            }
            Text("Planning tool, not financial advice.").font(.system(size: 7)).foregroundStyle(theme.inkSecondary)
        }
    }
}

struct PDFFunding: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan

    var body: some View {
        let code = plan.currencyCode
        let analysis = BudgetMath.fundingAnalysis(plan.budgetLines, funding: plan.fundingLines, monthlyGrowthPercent: plan.monthlyGrowthPercent)
        let months = BudgetMath.monthlySummaries(BudgetMath.lines(plan.budgetLines, in: .dream), funding: plan.fundingLines)
        VStack(alignment: .leading, spacing: 10) {
            ForEach(plan.sortedFundingSources) { source in
                HStack {
                    Text(source.name).font(.system(size: 10, weight: .semibold))
                    Text(source.kind.displayName).font(.system(size: 8)).foregroundStyle(theme.inkSecondary)
                    Spacer()
                    Text("now \(Formatters.money(source.currentMonthly, code: code))").font(.system(size: 9)).monospacedDigit()
                    Text("target \(Formatters.money(source.targetMonthly, code: code))").font(.system(size: 9)).monospacedDigit()
                }
            }
            HStack(spacing: 10) {
                PDFBlock(label: "Monthly gap today", text: Formatters.money(analysis.currentGap, code: code), lines: 1)
                PDFBlock(label: "Gap closed at target", text: "\(Formatters.money(analysis.gapClosedAtTarget, code: code)) (\(Formatters.percent(analysis.shareClosedAtTarget)))", lines: 1)
                PDFBlock(label: "Months to close", text: analysis.monthsToClose.map { "\($0)" } ?? "Needs growth", lines: 1)
            }
            Grid(alignment: .trailing, horizontalSpacing: 12, verticalSpacing: 3) {
                GridRow {
                    ForEach(["Month", "Income", "Expenses", "Savings", "Gap"], id: \.self) {
                        Text($0.uppercased()).font(.system(size: 7, weight: .bold)).foregroundStyle(theme.inkSecondary)
                    }
                }
                ForEach(months) { m in
                    GridRow {
                        Text(PlanCalendar.monthName(m.month, short: true)).gridColumnAlignment(.leading)
                        Text(Formatters.money(m.income, code: code))
                        Text(Formatters.money(m.expenses, code: code))
                        Text(Formatters.money(m.savings, code: code))
                        Text(Formatters.money(m.gap, code: code)).foregroundStyle(m.gap > 0 ? theme.warning : theme.positive)
                    }
                    .font(.system(size: 9))
                    .monospacedDigit()
                }
            }
            Text("Planning tool, not financial advice.").font(.system(size: 7)).foregroundStyle(theme.inkSecondary)
        }
    }
}

struct PDFReviews: View {
    var reviews: [Review]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(reviews) { review in
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(review.kind.displayName) · \(Formatters.monthDay(review.periodStart)) – \(Formatters.monthDay(review.periodEnd))")
                        .font(.system(size: 11, weight: .bold))
                    HStack(alignment: .top, spacing: 8) {
                        PDFBlock(label: "Wins", text: review.wins, lines: 5)
                        PDFBlock(label: "Lessons", text: review.lessons, lines: 5)
                        PDFBlock(label: "Adjustments", text: review.adjustments, lines: 5)
                    }
                }
            }
        }
    }
}

struct PDFReviewBlank: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PDFBlock(label: "Wins", text: "", lines: 6)
            PDFBlock(label: "Lessons", text: "", lines: 6)
            PDFBlock(label: "Adjustments", text: "", lines: 6)
            PDFBlock(label: "Energy (1–10)", text: "", lines: 1)
        }
    }
}
