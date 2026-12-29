import Charts
import SwiftData
import SwiftUI
import YearOSCore

/// The funding strategy: current versus target income against the dream life.
struct FundingStrategySection: View {
    @Bindable var plan: YearPlan
    var sources: [FundingSource]
    var lines: [BudgetLine]
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    var body: some View {
        let code = plan.currencyCode
        let analysis = BudgetMath.fundingAnalysis(lines, funding: sources.map(\.line), monthlyGrowthPercent: plan.monthlyGrowthPercent)
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Funding strategy", title: "How you'll pay for it",
                           subtitle: "Where the money comes from today, where it needs to be, and the gap in between.")
            VStack(spacing: theme.space(0.75)) {
                HStack {
                    Text("Source").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Kind").frame(width: 150, alignment: .leading)
                    Text("Now / month").frame(width: 140, alignment: .trailing)
                    Text("Target / month").frame(width: 140, alignment: .trailing)
                    Spacer().frame(width: 24)
                }
                .font(theme.font(.label))
                .foregroundStyle(theme.inkSecondary)
                ForEach(sources) { source in
                    FundingRow(source: source, plan: plan, code: code)
                }
                HStack {
                    Button {
                        PlanOps.addFundingSource("New income source", kind: .other, plan: plan, context: context)
                    } label: {
                        Label("Add a funding source", systemImage: "plus")
                    }
                    .buttonStyle(QuietButtonStyle())
                    Spacer()
                }
            }
            HStack(alignment: .top, spacing: theme.space(3)) {
                stat(Formatters.money(analysis.dreamMonthlyCost, code: code), "Dream life / month")
                stat(Formatters.money(analysis.currentIncome, code: code), "Income now")
                stat(Formatters.money(analysis.currentGap, code: code), "Monthly gap today", tint: analysis.currentGap > 0 ? theme.warning : theme.positive)
                stat(Formatters.money(analysis.targetIncome, code: code), "Income at target")
                stat("\(Formatters.money(analysis.gapClosedAtTarget, code: code)) · \(Formatters.percent(analysis.shareClosedAtTarget))",
                     "Gap closed at target")
            }
            .accessibilityElement(children: .contain)
            ProgressBar(progress: analysis.shareClosedAtTarget, height: 8, label: "Share of the gap closed at target income")
            HStack(spacing: theme.space(2)) {
                Text("If income grows by")
                TextField("Monthly growth", value: $plan.monthlyGrowthPercent, format: .number.precision(.fractionLength(0...2)))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 70)
                    .accessibilityLabel("Monthly income growth in percent")
                Text("% a month:")
                Group {
                    if let months = analysis.monthsToClose {
                        Text(months == 0 ? "your income already covers the dream life." : "the gap closes in **\(months) months**.")
                    } else {
                        Text("the gap won't close at that rate. Try a growth rate, a target, or a smaller price tag.")
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .font(theme.font(.body))
            if analysis.surplusAtTarget > 0 {
                Label("At target income you'd have \(Formatters.money(analysis.surplusAtTarget, code: code)) a month left over.", systemImage: "sparkles")
                    .font(theme.font(.callout)).foregroundStyle(theme.positive)
            }
        }
        .card(padding: theme.space(3))
    }

    private func stat(_ value: String, _ caption: String, tint: Color? = nil) -> some View {
        BigNumber(value: value, caption: caption, size: 24, tint: tint)
    }
}

private struct FundingRow: View {
    @Bindable var source: FundingSource
    var plan: YearPlan
    var code: String
    @Environment(\.modelContext) private var context

    var body: some View {
        HStack {
            TextField("Name", text: $source.name).textFieldStyle(.plain).frame(maxWidth: .infinity, alignment: .leading)
            Picker("Kind", selection: $source.kind) {
                ForEach(FundingKind.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .labelsHidden()
            .frame(width: 150)
            MoneyField(label: "\(source.name) now", value: $source.currentMonthly, currencyCode: code).frame(width: 140, alignment: .trailing)
            MoneyField(label: "\(source.name) target", value: $source.targetMonthly, currencyCode: code).frame(width: 140, alignment: .trailing)
            Button {
                context.delete(source)
                PlanOps.save(context)
            } label: {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
            .frame(width: 24)
            .accessibilityLabel("Remove \(source.name)")
        }
        .onChange(of: source.currentMonthly) { source.touch() }
        .onChange(of: source.targetMonthly) { source.touch() }
    }
}

/// Twelve months of income, expenses, savings and gap, exportable as CSV.
struct AnnualSummarySection: View {
    var plan: YearPlan
    var lines: [BudgetLine]
    var funding: [FundingLine]
    var scenario: BudgetScenario
    @Environment(\.theme) private var theme
    @State private var showsChart = true

    var body: some View {
        let code = plan.currencyCode
        let months = BudgetMath.monthlySummaries(lines, funding: funding)
        VStack(alignment: .leading, spacing: theme.space(2)) {
            HStack {
                SectionHeading(eyebrow: "Annual summary", title: "Twelve months, \(scenario.displayName.lowercased())")
                Spacer()
                Button {
                    _ = ExportService.exportCSV(plan: plan, scenario: scenario)
                } label: {
                    Label("Export CSV", systemImage: "tablecells")
                }
                .buttonStyle(QuietButtonStyle())
            }
            if showsChart {
                Chart {
                    ForEach(months) { m in
                        BarMark(x: .value("Month", PlanCalendar.monthName(m.month, short: true)),
                                y: .value("Amount", Formatters.double(m.expenses + m.savings)))
                            .foregroundStyle(by: .value("Series", "Cost"))
                            .position(by: .value("Series", "Cost"))
                        BarMark(x: .value("Month", PlanCalendar.monthName(m.month, short: true)),
                                y: .value("Amount", Formatters.double(m.income)))
                            .foregroundStyle(by: .value("Series", "Income"))
                            .position(by: .value("Series", "Income"))
                    }
                }
                .chartForegroundStyleScale(["Cost": theme.accent, "Income": theme.positive])
                .frame(height: 200)
                .accessibilityLabel("Income versus cost by month")
            }
            Grid(alignment: .trailing, horizontalSpacing: theme.space(3), verticalSpacing: theme.space(0.75)) {
                GridRow {
                    ForEach(["Month", "Income", "Expenses", "Savings", "Gap"], id: \.self) { header in
                        Text(header).font(theme.font(.label)).foregroundStyle(theme.inkSecondary)
                    }
                }
                Divider().gridCellUnsizedAxes(.horizontal)
                ForEach(months) { m in
                    GridRow {
                        Text(PlanCalendar.monthName(m.month)).gridColumnAlignment(.leading)
                        Text(Formatters.money(m.income, code: code))
                        Text(Formatters.money(m.expenses, code: code))
                        Text(Formatters.money(m.savings, code: code))
                        Text(Formatters.money(m.gap, code: code)).foregroundStyle(m.gap > 0 ? theme.warning : theme.positive)
                    }
                    .font(theme.font(.callout))
                    .monospacedDigit()
                    .accessibilityElement(children: .combine)
                }
                Divider().gridCellUnsizedAxes(.horizontal)
                let income = months.reduce(Decimal(0)) { $0 + $1.income }
                let expenses = months.reduce(Decimal(0)) { $0 + $1.expenses }
                let savings = months.reduce(Decimal(0)) { $0 + $1.savings }
                GridRow {
                    Text("Total").gridColumnAlignment(.leading)
                    Text(Formatters.money(income, code: code))
                    Text(Formatters.money(expenses, code: code))
                    Text(Formatters.money(savings, code: code))
                    Text(Formatters.money(expenses + savings - income, code: code))
                }
                .font(theme.font(.headline))
                .monospacedDigit()
            }
            Text("Gap is money out minus money in: positive means a shortfall, negative a surplus.")
                .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
        }
        .card(padding: theme.space(3))
    }
}
