import SwiftUI
import YearOSCore

/// Builds the page views for a planner PDF, paginating long lists.
@MainActor
struct PDFPageFactory {
    let plan: YearPlan
    let theme: ResolvedTheme
    let paper: PaperSize
    let headerSection: String?

    func pages(for sections: [PrintSection]) -> [AnyView] {
        var pages: [AnyView] = []
        func add<V: View>(_ title: String, _ number: Int, @ViewBuilder _ content: () -> V) {
            pages.append(AnyView(PDFPage(title: title, number: number, header: header(title), pageNumber: pages.count + 1) { content() }))
        }
        for section in sections {
            switch section {
            case .cover:
                pages.append(AnyView(PDFCover(plan: plan)))
            case .identity:
                add("Who I'm becoming", 1) { PDFDefine(plan: plan) }
            case .annual:
                for chunk in LifeArea.allCases.chunked(into: 2) {
                    add("Annual goals", 2) { PDFAnnual(plan: plan, areas: chunk) }
                }
            case .tuesday:
                add("An ordinary Tuesday", 3) { PDFTuesday(plan: plan) }
            case .pillars:
                for area in LifeArea.allCases {
                    add("\(area.numberLabel) \(area.displayName)", area.sectionNumber) { PDFPillar(plan: plan, area: area) }
                }
            case .quarterly:
                for quarter in 1...4 {
                    add("Quarter \(quarter)", 10) { PDFQuarter(plan: plan, quarter: quarter) }
                }
            case .monthly:
                for month in 1...12 {
                    add(PlanCalendar.monthName(month), 11) { PDFMonth(plan: plan, month: month) }
                }
            case .budget:
                add("The life you described has a price tag", 12) { PDFBudget(plan: plan) }
                add("Where the money comes from", 14) { PDFFunding(plan: plan) }
            case .reviews:
                let reviews = plan.sortedReviews
                if reviews.isEmpty {
                    add("Reviews", 15) { PDFReviewBlank() }
                } else {
                    for chunk in reviews.reversed().chunked(into: 3) {
                        add("Reviews", 15) { PDFReviews(reviews: chunk) }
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

/// A planner page: a black band with the section number and italic title,
/// cream paper, a serif headline, hairlines, and the section's tab on the edge.
struct PDFPage<Content: View>: View {
    @Environment(\.theme) private var theme
    var title: String
    var number: Int
    var header: String
    var pageNumber: Int
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(String(format: "%02d", number))
                    .font(theme.font(.printSans(8, .semibold)))
                    .foregroundStyle(theme.bandMuted)
                Text(PlannerSection(rawValue: number)?.title ?? title)
                    .font(theme.italic(.printSerif(12)))
                    .foregroundStyle(theme.onBand)
                Spacer()
                Text(header)
                    .font(theme.font(.printSans(6.5, .regular)))
                    .foregroundStyle(theme.bandMuted)
            }
            .padding(.horizontal, 44)
            .frame(height: 30)
            .background(theme.band)
            VStack(alignment: .leading, spacing: 14) {
                Text(title)
                    .font(theme.font(.printSerif(26)))
                    .foregroundStyle(theme.ink)
                Rectangle().fill(theme.hairline).frame(height: 0.75)
                content
                Spacer(minLength: 0)
                HStack {
                    Text(Brand.appName.uppercased())
                        .font(theme.font(.printSans(6.5, .semibold)))
                        .tracking(2)
                        .foregroundStyle(theme.inkSecondary)
                    Spacer()
                    Text("\(pageNumber)")
                        .font(theme.font(.printSerif(9)))
                        .foregroundStyle(theme.inkSecondary)
                }
            }
            .padding(.horizontal, 44)
            .padding(.vertical, 28)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.background)
        .overlay(alignment: .topTrailing) {
            Text(String(format: "%02d", number))
                .font(theme.font(.printSans(7, .semibold)))
                .foregroundStyle(theme.railText(number - 1))
                .frame(width: 18, height: 30)
                .background(theme.railColor(number - 1))
                .offset(y: 30 + CGFloat((number - 1) % 16) * 32)
        }
    }
}

/// The photographic cover: the stage photograph above, cream paper below.
struct PDFCover: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PhotoPanel(name: "cover")
                .frame(maxWidth: .infinity)
                .frame(height: 430)
                .clipped()
            VStack(alignment: .leading, spacing: 10) {
                Text(Brand.appName.uppercased())
                    .font(theme.font(.printSans(9, .semibold)))
                    .tracking(3)
                    .foregroundStyle(theme.ink)
                (Text("\(String(plan.year)) IS THE YEAR OF ").font(theme.font(.printSerif(30)))
                 + Text("EXECUTION.").font(theme.italic(.printSerif(30))).foregroundStyle(theme.accentSoft))
                    .foregroundStyle(theme.ink)
                Text(plan.title)
                    .font(theme.italic(.printSerif(14)))
                    .foregroundStyle(theme.inkSecondary)
                Rectangle().fill(theme.hairline).frame(height: 0.75)
                if !plan.identityStatement.isEmpty {
                    Text(plan.identityStatement)
                        .font(theme.italic(.printSerif(11)))
                        .foregroundStyle(theme.ink)
                        .lineLimit(6)
                }
                Spacer()
                HStack {
                    Text("Sixteen sections · \(String(plan.year))")
                        .font(theme.font(.printSans(7, .regular)))
                        .foregroundStyle(theme.inkSecondary)
                    Spacer()
                }
            }
            .padding(44)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.background)
    }
}

/// The ideal ordinary day, hour by hour.
struct PDFTuesday: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan

    var body: some View {
        let day = OrdinaryDay.parse(PlanBuilder.pageText(AnswerKey.tuesdaySchedule, plan: plan))
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(day.rows.prefix(18).enumerated()), id: \.offset) { _, row in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(row.timeLabel)
                        .font(theme.font(.printSerif(12)))
                        .frame(width: 70, alignment: .leading)
                    Text(row.activity)
                        .font(theme.font(.printSans(9.5, .regular)))
                    Spacer()
                }
                .padding(.vertical, 6)
                .overlay(alignment: .bottom) { Rectangle().fill(theme.hairline).frame(height: 0.5) }
            }
        }
    }
}

/// One pillar: target, standard, where it stands now, and its goals.
struct PDFPillar: View {
    @Environment(\.theme) private var theme
    var plan: YearPlan
    var area: LifeArea

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PDFBlock(label: "December 31 target", text: PlanBuilder.pageText(AnswerKey.pillarTarget(area), plan: plan), lines: 3)
            VStack(alignment: .leading, spacing: 4) {
                Text("The standard").font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.inkSecondary)
                Text(PlanBuilder.pageText(AnswerKey.pillarStandard(area), plan: plan))
                    .font(theme.italic(.printSerif(14)))
                    .foregroundStyle(theme.ink)
            }
            PDFBlock(label: "Where it stands now", text: PlanBuilder.pageText(AnswerKey.pillarNow(area), plan: plan), lines: 3)
            Text("Annual goals").font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.inkSecondary)
            ForEach(plan.goals(horizon: .annual, area: area).prefix(8)) { goal in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(goal.status == .done ? "■" : "□").font(theme.font(.printSans(9, .regular))).foregroundStyle(theme.accent)
                    Text(goal.title).font(theme.font(.printSans(10, .regular)))
                    Spacer()
                    Text(Formatters.percent(goal.progress)).font(theme.font(.printSans(8, .regular))).foregroundStyle(theme.inkSecondary)
                }
                .padding(.vertical, 3)
                .overlay(alignment: .bottom) { Rectangle().fill(theme.hairline).frame(height: 0.5) }
            }
        }
    }
}

struct PDFBlock: View {
    @Environment(\.theme) private var theme
    var label: String
    var text: String
    var lines: Int = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.inkSecondary)
            Text(text.isEmpty ? " " : text)
                .font(theme.font(.printSans(10, .regular)))
                .foregroundStyle(theme.ink)
                .lineLimit(lines)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .overlay(alignment: .bottom) { Rectangle().fill(theme.hairline).frame(height: 0.75) }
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
                Text("Five biggest accomplishments").font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.inkSecondary)
                ForEach(Array(plan.headlineGoals.prefix(5).enumerated()), id: \.offset) { index, goal in
                    HStack(alignment: .top) {
                        Text("\(index + 1)").font(theme.font(.numeral(18))).foregroundStyle(theme.accent).frame(width: 22)
                        Text(goal.title).font(theme.font(.printSans(11, .regular)))
                        Spacer()
                        Text(Formatters.percent(goal.progress)).font(theme.font(.printSans(9, .regular))).foregroundStyle(theme.inkSecondary)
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
                        Text(area.numberLabel).font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.goldDeep)
                        Text(area.fullName.uppercased()).font(theme.font(.printSans(10, .bold))).tracking(1)
                    }
                    let goals = plan.goals(horizon: .annual, area: area)
                    if goals.isEmpty {
                        PDFBlock(label: "Goal", text: "", lines: 2)
                    }
                    ForEach(goals.prefix(6)) { goal in
                        HStack(alignment: .firstTextBaseline) {
                            Text(goal.isHeadline ? "■" : "□").font(theme.font(.printSans(8, .regular))).foregroundStyle(theme.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.title).font(theme.font(.printSans(11, .semibold)))
                                if goal.hasMetric {
                                    Text("\(Formatters.metric(goal.currentValue, unit: goal.unit)) of \(Formatters.metric(goal.targetValue ?? 0, unit: goal.unit))")
                                        .font(theme.font(.printSans(9, .regular))).foregroundStyle(theme.inkSecondary)
                                }
                            }
                            Spacer()
                            Text(Formatters.percent(goal.progress)).font(theme.font(.printSans(9, .regular))).foregroundStyle(theme.inkSecondary)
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
                .font(theme.font(.printSans(10, .regular))).foregroundStyle(theme.inkSecondary)
            if goals.isEmpty { PDFBlock(label: "Quarterly goals", text: "", lines: 8) }
            ForEach(goals.prefix(16)) { goal in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(goal.area.numberLabel).font(theme.font(.printSans(7, .semibold))).foregroundStyle(theme.goldDeep)
                    Text(goal.title).font(theme.font(.printSans(10.5, .regular)))
                    Spacer()
                    if let parent = goal.parentGoal {
                        Text(parent.title).font(theme.font(.printSans(8, .regular))).foregroundStyle(theme.inkSecondary).lineLimit(1).frame(maxWidth: 180, alignment: .trailing)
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
                        Text(name.uppercased()).font(theme.font(.printSans(7, .bold))).foregroundStyle(theme.inkSecondary)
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
                                        Text("\(cal.dayOfMonth(of: day))").font(theme.font(.printSans(8, .semibold)))
                                        if count > 0 {
                                            Text("\(count) actions").font(theme.font(.printSans(6, .regular))).foregroundStyle(theme.inkSecondary)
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
            Text("Objectives").font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.inkSecondary)
            if objectives.isEmpty { PDFBlock(label: "Objectives", text: "", lines: 4) }
            ForEach(objectives.prefix(12)) { objective in
                HStack(spacing: 6) {
                    Text(objective.isDone ? "☑" : "☐").font(theme.font(.printSans(10, .regular)))
                    Text(objective.title).font(theme.font(.printSans(10, .regular)))
                    Spacer()
                    if let area = objective.area {
                        Text(area.displayName).font(theme.font(.printSans(8, .regular))).foregroundStyle(theme.color(area))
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
                    Text("PER MONTH").font(theme.font(.printSans(8, .bold))).foregroundStyle(theme.inkSecondary)
                }
                VStack(alignment: .leading) {
                    Text(Formatters.money(tag.annual, code: code)).font(theme.font(.numeral(40)))
                    Text("PER YEAR").font(theme.font(.printSans(8, .bold))).foregroundStyle(theme.inkSecondary)
                }
            }
            Text("Monthly cost breakdown").font(theme.font(.printSans(8, .semibold))).foregroundStyle(theme.inkSecondary)
            ForEach(totals) { total in
                HStack {
                    Text(total.category.displayName).font(theme.font(.printSans(10, .semibold)))
                    Spacer()
                    Text(Formatters.money(total.monthly, code: code)).font(theme.font(.printSans(10, .regular))).monospacedDigit()
                    Text(Formatters.money(total.annual, code: code)).font(theme.font(.printSans(10, .regular))).monospacedDigit().frame(width: 90, alignment: .trailing)
                }
                ForEach(plan.sortedBudgetItems.filter { $0.isDreamLife && $0.category == total.category }) { item in
                    HStack {
                        Text("    \(item.name)").font(theme.font(.printSans(9, .regular))).foregroundStyle(theme.inkSecondary)
                        Spacer()
                        Text(Formatters.money(item.monthlyAmount, code: code)).font(theme.font(.printSans(9, .regular))).monospacedDigit().foregroundStyle(theme.inkSecondary)
                    }
                }
            }
            Text("Planning tool, not financial advice.").font(theme.font(.printSans(7, .regular))).foregroundStyle(theme.inkSecondary)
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
                    Text(source.name).font(theme.font(.printSans(10, .semibold)))
                    Text(source.kind.displayName).font(theme.font(.printSans(8, .regular))).foregroundStyle(theme.inkSecondary)
                    Spacer()
                    Text("now \(Formatters.money(source.currentMonthly, code: code))").font(theme.font(.printSans(9, .regular))).monospacedDigit()
                    Text("target \(Formatters.money(source.targetMonthly, code: code))").font(theme.font(.printSans(9, .regular))).monospacedDigit()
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
                        Text($0.uppercased()).font(theme.font(.printSans(7, .bold))).foregroundStyle(theme.inkSecondary)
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
                    .font(theme.font(.printSans(9, .regular)))
                    .monospacedDigit()
                }
            }
            Text("Planning tool, not financial advice.").font(theme.font(.printSans(7, .regular))).foregroundStyle(theme.inkSecondary)
        }
    }
}

struct PDFReviews: View {
    @Environment(\.theme) private var theme
    var reviews: [Review]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(reviews) { review in
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(review.kind.displayName) · \(Formatters.monthDay(review.periodStart)) – \(Formatters.monthDay(review.periodEnd))")
                        .font(theme.font(.printSans(11, .bold)))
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
