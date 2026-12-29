import Charts
import SwiftData
import SwiftUI
import YearOSCore

/// Sections 15 and 16: weekly and monthly reviews, or quarterly and annual
/// reviews, as editorial journal pages, with progress charts.
struct ReviewView: View {
    enum Scope {
        case weeklyMonthly, quarterlyAnnual

        var kinds: [ReviewKind] { self == .weeklyMonthly ? [.weekly, .monthly] : [.quarterly, .annual] }
        var section: PlannerSection { self == .weeklyMonthly ? .weeklyMonthlyReviews : .quarterlyAnnualReviews }
        var headline: String { self == .weeklyMonthly ? "Look back, *adjust*" : "Keep what *worked*" }
    }

    var plan: YearPlan
    var scope: Scope = .weeklyMonthly
    @Query private var reviews: [Review]
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var selection: ReviewSelection? = .progress

    enum ReviewSelection: Hashable {
        case progress
        case review(UUID)
    }

    init(plan: YearPlan, scope: Scope = .weeklyMonthly) {
        self.plan = plan
        self.scope = scope
        let planID = plan.id
        _reviews = Query(filter: #Predicate<Review> { $0.planID == planID }, sort: \Review.periodStart, order: .reverse)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: theme.space(1.5)) {
                PageHeader(section: scope.section, headline: scope.headline, deck: nil)
                    .padding([.horizontal, .top], theme.space(3))
                HStack(spacing: theme.space(2)) {
                    ForEach(scope.kinds, id: \.self) { kind in
                        Button("New \(kind.displayName.lowercased())") { start(kind) }
                            .buttonStyle(OutlineButtonStyle())
                    }
                }
                .padding(.horizontal, theme.space(3))
                .accessibilityIdentifier("review-start")
                List(selection: $selection) {
                    Text("Progress, by the numbers").tag(ReviewSelection.progress)
                    ForEach(scope.kinds, id: \.self) { kind in
                        let list = reviews.filter { $0.kind == kind }
                        if !list.isEmpty {
                            Section(kind.displayName) {
                                ForEach(list) { review in
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(periodLabel(review))
                                        if let energy = review.energyScore {
                                            Text("Energy \(energy) of 10").font(theme.font(.micro)).foregroundStyle(theme.inkSecondary)
                                        }
                                    }
                                    .tag(ReviewSelection.review(review.id))
                                    .contextMenu {
                                        Button("Delete Review", role: .destructive) {
                                            if selection == .review(review.id) { selection = .progress }
                                            context.delete(review)
                                            PlanOps.save(context)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
            }
            .frame(width: 290)
            .background(theme.surface)
            Rectangle().fill(theme.hairline).frame(width: 1)
            Group {
                switch selection {
                case .review(let id):
                    if let review = reviews.first(where: { $0.id == id }) {
                        ReviewEditorView(review: review, plan: plan).id(review.id)
                    } else {
                        ProgressChartsView(plan: plan)
                    }
                case .progress, nil:
                    ProgressChartsView(plan: plan)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func start(_ kind: ReviewKind) {
        let review = PlanOps.openReview(kind, containing: AppCalendar.today, plan: plan, context: context)
        selection = .review(review.id)
    }

    private func periodLabel(_ review: Review) -> String {
        switch review.kind {
        case .weekly: return Formatters.weekRange(review.periodStart, calendar: AppCalendar.current)
        case .monthly: return review.periodStart.formatted(.dateTime.month(.wide).year())
        case .quarterly: return "Q\(PlanCalendar.quarter(ofMonth: AppCalendar.current.month(of: review.periodStart))) \(String(AppCalendar.current.year(of: review.periodStart)))"
        case .annual: return String(plan.year)
        }
    }
}

/// Completion over time, actions by area, goal progress, income against cost.
struct ProgressChartsView: View {
    var plan: YearPlan
    @Environment(\.theme) private var theme

    var body: some View {
        let cal = AppCalendar.current
        let facts = plan.liveActions.map(\.fact)
        let today = AppCalendar.today
        let weeks = cal.weekStarts(overlappingYear: plan.year).filter { $0 <= today }
        let weekly = CompletionStats.weekly(facts, weekStarts: weeks.isEmpty ? [cal.weekStart(of: today)] : weeks, calendar: cal)
        let byArea = CompletionStats.byArea(facts)
        let goals = plan.annualGoals
        let months = BudgetMath.monthlySummaries(BudgetMath.lines(plan.budgetLines, in: .dream), funding: plan.fundingLines)
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(3)) {
                SectionHeading(eyebrow: "Review", title: "Progress", subtitle: "How the year is going, by the numbers.")
                ChartCard(title: "Completion rate by week", table: weekly.map { ("Week of \(Formatters.monthDay($0.start))", "\(Formatters.percent($0.rate)) (\($0.done)/\($0.planned))") }) {
                    Chart(weekly) { w in
                        LineMark(x: .value("Week", w.start), y: .value("Completion", w.rate))
                            .foregroundStyle(theme.accent)
                            .interpolationMethod(.monotone)
                        AreaMark(x: .value("Week", w.start), y: .value("Completion", w.rate))
                            .foregroundStyle(theme.accent.opacity(0.12))
                    }
                    .chartYScale(domain: 0...1)
                    .chartYAxis { AxisMarks(format: FloatingPointFormatStyle<Double>.Percent()) }
                }
                ChartCard(title: "Actions by life area", table: byArea.map { ($0.area.displayName, "\($0.done) done of \($0.planned)") }) {
                    Chart(byArea) { a in
                        BarMark(x: .value("Area", a.area.displayName), y: .value("Done", a.done))
                            .foregroundStyle(theme.color(a.area))
                        BarMark(x: .value("Area", a.area.displayName), y: .value("Not done", max(0, a.planned - a.done)))
                            .foregroundStyle(theme.color(a.area).opacity(0.25))
                    }
                }
                ChartCard(title: "Annual goal progress", table: goals.map { ($0.title, Formatters.percent($0.progress)) }) {
                    Chart(goals) { g in
                        BarMark(x: .value("Progress", g.progress), y: .value("Goal", g.title))
                            .foregroundStyle(theme.color(g.area))
                    }
                    .chartXScale(domain: 0...1)
                    .chartXAxis { AxisMarks(format: FloatingPointFormatStyle<Double>.Percent()) }
                    .frame(height: max(160, CGFloat(goals.count) * 28))
                }
                ChartCard(title: "Income against dream-life cost",
                          table: months.map { (PlanCalendar.monthName($0.month), "income \(Formatters.money($0.income, code: plan.currencyCode)), cost \(Formatters.money($0.expenses + $0.savings, code: plan.currencyCode))") }) {
                    Chart {
                        ForEach(months) { m in
                            LineMark(x: .value("Month", m.month), y: .value("Amount", Formatters.double(m.income)))
                                .foregroundStyle(by: .value("Series", "Income"))
                            LineMark(x: .value("Month", m.month), y: .value("Amount", Formatters.double(m.expenses + m.savings)))
                                .foregroundStyle(by: .value("Series", "Dream-life cost"))
                        }
                    }
                    .chartForegroundStyleScale(["Income": theme.gold, "Dream-life cost": theme.accent])
                    .chartXScale(domain: 1...12)
                }
            }
            .padding(theme.space(4))
            .frame(maxWidth: 1000, alignment: .leading)
        }
    }
}

/// A chart with an accessible data table behind it.
struct ChartCard<Content: View>: View {
    var title: String
    var table: [(String, String)]
    @ViewBuilder var content: Content
    @Environment(\.theme) private var theme
    @State private var showsTable = false

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1.5)) {
            Text(title).font(theme.font(.title))
            content
                .frame(minHeight: 180)
                .accessibilityLabel("\(title) chart. The data is in the table below.")
            DisclosureGroup("Show data table", isExpanded: $showsTable) {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(table.enumerated()), id: \.offset) { _, row in
                        HStack {
                            Text(row.0)
                            Spacer()
                            Text(row.1).monospacedDigit()
                        }
                        .font(theme.font(.caption))
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.top, 4)
            }
        }
        .card(padding: theme.space(2.5))
    }
}
