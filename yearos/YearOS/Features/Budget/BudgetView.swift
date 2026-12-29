import SwiftData
import SwiftUI
import YearOSCore

// MARK: - 12 The Price Tag

/// The life described, priced: a hero numeral, a statistics row, and thin
/// accent and tan bars comparing the dream with today. No chart junk.
struct PriceTagPage: View {
    @Bindable var plan: YearPlan
    @Query private var items: [BudgetItem]
    @Query private var sources: [FundingSource]
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    init(plan: YearPlan) {
        self.plan = plan
        let planID = plan.id
        _items = Query(filter: #Predicate<BudgetItem> { $0.planID == planID }, sort: \BudgetItem.sortOrder)
        _sources = Query(filter: #Predicate<FundingSource> { $0.planID == planID }, sort: \FundingSource.sortOrder)
    }

    var body: some View {
        let lines = items.map(\.line)
        let code = plan.currencyCode
        let tag = BudgetMath.dreamPriceTag(lines)
        let current = BudgetMath.averageMonthlyOutflow(BudgetMath.lines(lines, in: .current))
        let analysis = BudgetMath.fundingAnalysis(lines, funding: sources.map(\.line), monthlyGrowthPercent: plan.monthlyGrowthPercent)
        let dreamTotals = BudgetMath.categoryTotals(BudgetMath.lines(lines, in: .dream))
        let currentTotals = BudgetMath.categoryTotals(BudgetMath.lines(lines, in: .current))
        SectionPage(section: .priceTag, headline: "The life you described has a *price tag*",
                    deck: "Price every part of it, honestly. A number you can see is a number you can fund.") {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Text(Formatters.money(tag.monthly, code: code))
                    .font(theme.font(.heroNumber))
                    .monospacedDigit()
                    .foregroundStyle(theme.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel("Dream life per month: \(Formatters.money(tag.monthly, code: code))")
                    .accessibilityIdentifier("pricetag-monthly")
                QuietLabel(text: "The dream life, per month")
            }
            StatisticsRow(items: [
                (Formatters.money(tag.annual, code: code), "per year"),
                (Formatters.money(current, code: code), "today, per month"),
                (Formatters.money(analysis.currentGap, code: code), "the monthly gap to close")
            ])
            .padding(.vertical, theme.space(1))
            .overlay(alignment: .top) { Hairline() }
            .overlay(alignment: .bottom) { Hairline() }

            VStack(alignment: .leading, spacing: 0) {
                GroupLabel(text: "Where the money goes", trailing: "Dream · today")
                CategoryBars(dream: dreamTotals, current: currentTotals, code: code)
            }
            HStack(spacing: theme.space(3)) {
                Button("Edit the breakdown") { coordinator.show(.monthlyBreakdown) }
                    .buttonStyle(EditorialButtonStyle(kind: .accent))
                Button("See the funding strategy") { coordinator.show(.fundingStrategy) }
                    .buttonStyle(QuietButtonStyle())
            }
            Text("\(Brand.appName) is a planning tool, not financial advice. The numbers are only as good as the ones you enter.")
                .font(theme.font(.micro))
                .foregroundStyle(theme.inkTertiary)
        }
    }
}

/// One row per category: name, a 2-point accent bar for the dream, a tan bar for today, amounts right-aligned.
struct CategoryBars: View {
    var dream: [CategoryTotal]
    var current: [CategoryTotal]
    var code: String
    @Environment(\.theme) private var theme

    var body: some View {
        let categories = BudgetCategory.allCases.filter { c in
            dream.contains { $0.category == c && $0.monthly > 0 } || current.contains { $0.category == c && $0.monthly > 0 }
        }
        let maxValue = max((dream + current).map { Formatters.double($0.monthly) }.max() ?? 1, 1)
        VStack(spacing: 0) {
            if categories.isEmpty {
                EmptyHint(title: "Nothing priced yet", message: "Open the monthly breakdown and give each part of the life a number.")
            }
            ForEach(categories) { category in
                let d = dream.first { $0.category == category }?.monthly ?? 0
                let c = current.first { $0.category == category }?.monthly ?? 0
                HStack(alignment: .center, spacing: theme.space(2)) {
                    Text(category.displayName)
                        .font(theme.font(.body))
                        .frame(width: 170, alignment: .leading)
                    VStack(alignment: .leading, spacing: 5) {
                        bar(Formatters.double(d) / maxValue, color: theme.accent)
                        bar(Formatters.double(c) / maxValue, color: theme.gold)
                    }
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Formatters.money(d, code: code)).font(theme.font(.body))
                        Text(Formatters.money(c, code: code)).font(theme.font(.micro)).foregroundStyle(theme.inkSecondary)
                    }
                    .monospacedDigit()
                    .frame(width: 110, alignment: .trailing)
                }
                .padding(.vertical, theme.space(1))
                .hairlineBelow()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(category.displayName): dream \(Formatters.money(d, code: code)) a month, today \(Formatters.money(c, code: code))")
            }
        }
    }

    private func bar(_ fraction: Double, color: Color) -> some View {
        GeometryReader { geo in
            Rectangle().fill(color).frame(width: max(geo.size.width * min(max(fraction, 0), 1), fraction > 0 ? 2 : 0), height: 2)
        }
        .frame(height: 2)
    }
}

// MARK: - 13 Monthly Breakdown

/// Line by line: an editorial table per category with right-aligned tabular money.
struct BudgetView: View {
    @Bindable var plan: YearPlan
    @Query private var items: [BudgetItem]
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var scenario: BudgetScenario = .dream
    @State private var aiRunner = AIRunner()
    @State private var dreamDescription = ""
    @State private var estimates: [PlannerPrompts.BudgetEstimate] = []

    init(plan: YearPlan) {
        self.plan = plan
        let planID = plan.id
        _items = Query(filter: #Predicate<BudgetItem> { $0.planID == planID }, sort: \BudgetItem.sortOrder)
    }

    private var code: String { plan.currencyCode }

    var body: some View {
        let lines = items.map(\.line)
        let tag = BudgetMath.dreamPriceTag(lines)
        let visible = items.filter { scenario == .dream ? $0.isDreamLife : !$0.isDreamLife }
        let totals = BudgetMath.categoryTotals(visible.map(\.line))
        SectionPage(section: .monthlyBreakdown, headline: "Monthly *breakdown*",
                    deck: "Every line of the life, by the month. Change a number and the price tag follows.", maxWidth: 1160) {
            HStack(alignment: .lastTextBaseline, spacing: theme.space(5)) {
                BigNumber(value: Formatters.money(tag.monthly, code: code), caption: "Dream life per month", size: 44, tint: theme.accent)
                    .accessibilityIdentifier("budget-monthly-total")
                BigNumber(value: Formatters.money(tag.annual, code: code), caption: "Per year", size: 28)
                    .accessibilityIdentifier("budget-annual-total")
                Spacer()
                Picker("Show", selection: $scenario) {
                    ForEach(BudgetScenario.allCases) { Text($0.displayName).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 240)
                .accessibilityIdentifier("budget-scenario")
                Picker("Currency", selection: $plan.currencyCode) {
                    ForEach(Formatters.currencyCodes, id: \.self) { Text($0).tag($0) }
                    if !Formatters.currencyCodes.contains(plan.currencyCode) { Text(plan.currencyCode).tag(plan.currencyCode) }
                }
                .frame(width: 130)
            }
            VStack(alignment: .leading, spacing: 0) {
                tableHeader
                ForEach(BudgetCategory.allCases) { category in
                    let rows = visible.filter { $0.category == category }
                    if !rows.isEmpty {
                        CategoryBlock(category: category, rows: rows, code: code,
                                      total: totals.first { $0.category == category })
                    }
                }
                addRow(visibleIsEmpty: visible.isEmpty)
                    .padding(.top, theme.space(1.5))
            }
            dreamEstimator
            Text("\(Brand.appName) is a planning tool, not financial advice.")
                .font(theme.font(.micro))
                .foregroundStyle(theme.inkTertiary)
        }
        .aiRunner(aiRunner, ai: environment.ai)
    }

    private var tableHeader: some View {
        HStack(spacing: theme.space(1.5)) {
            Text("Line").frame(maxWidth: .infinity, alignment: .leading)
            Text("Kind").frame(width: 120, alignment: .leading)
            Text("Per month").frame(width: 130, alignment: .trailing)
            Text("From").frame(width: 70, alignment: .leading)
            Text("To").frame(width: 70, alignment: .leading)
            Text("Dream").frame(width: 56, alignment: .leading)
            Spacer().frame(width: 20)
        }
        .font(theme.font(.label))
        .foregroundStyle(theme.inkSecondary)
        .padding(.vertical, theme.space(0.75))
        .overlay(alignment: .bottom) { Hairline(strong: true) }
    }

    private func addRow(visibleIsEmpty: Bool) -> some View {
        HStack(spacing: theme.space(2)) {
            Menu {
                ForEach(BudgetCategory.allCases) { category in
                    Button(category.displayName) {
                        PlanOps.addBudgetItem("New \(category.displayName.lowercased()) line", category: category, plan: plan, context: context,
                                              kind: category == .savings ? .savingsGoal : (category == .debt ? .debtPayoff : .expense),
                                              isDreamLife: scenario == .dream)
                    }
                }
            } label: {
                Text("+ Add a line")
                    .font(theme.font(.button))
                    .foregroundStyle(theme.accent)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityIdentifier("budget-add-line")
            if visibleIsEmpty {
                Text(scenario == .dream ? "Add the costs of the life you described." : "Add what life costs today, to compare.")
                    .font(theme.font(.helper)).foregroundStyle(theme.inkSecondary)
            }
        }
    }

    @ViewBuilder
    private var dreamEstimator: some View {
        if environment.ai.isAvailable {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Estimate from a description")
                HStack(alignment: .firstTextBaseline) {
                    EditorialTextField(label: "Describe the dream life", text: $dreamDescription,
                                       placeholder: "A one-bedroom in Atlanta, a paid-off car, Pilates three times a week, two trips a year…")
                    AIButton(title: "Estimate", isWorking: aiRunner.isWorking) { estimate() }
                        .disabled(dreamDescription.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ForEach(estimates) { e in
                    HStack {
                        Text(e.category.displayName).font(theme.font(.micro)).foregroundStyle(theme.inkSecondary).frame(width: 130, alignment: .leading)
                        Text(e.name).font(theme.font(.body))
                        Spacer()
                        Text(Formatters.money(e.monthlyAmount, code: code)).monospacedDigit()
                        Button("Add") {
                            PlanOps.addBudgetItem(e.name, category: e.category, plan: plan, context: context, kind: e.kind,
                                                  amount: e.monthlyAmount, isDreamLife: true, notes: e.notes)
                            estimates.removeAll { $0.id == e.id }
                        }
                        .buttonStyle(QuietButtonStyle())
                        Button("Discard") { estimates.removeAll { $0.id == e.id } }
                            .buttonStyle(QuietButtonStyle())
                    }
                    .padding(.vertical, theme.space(0.75))
                    .hairlineBelow()
                }
                if estimates.count > 1 {
                    Button("Add all \(estimates.count)") {
                        for e in estimates {
                            PlanOps.addBudgetItem(e.name, category: e.category, plan: plan, context: context, kind: e.kind,
                                                  amount: e.monthlyAmount, isDreamLife: true, notes: e.notes)
                        }
                        estimates = []
                    }
                    .buttonStyle(OutlineButtonStyle())
                }
            }
        }
    }

    private func estimate() {
        let request = AIRequest(title: "Estimate dream-life costs", system: PlannerPrompts.system,
                                user: PlannerPrompts.budgetEstimate(description: dreamDescription, currencyCode: code, location: ""))
        aiRunner.start(request, ai: environment.ai) { reply in
            estimates = try PlannerPrompts.parseBudgetEstimate(reply)
        }
    }
}

/// One category's rows with a serif heading, a subtotal and hairline rules.
private struct CategoryBlock: View {
    var category: BudgetCategory
    var rows: [BudgetItem]
    var code: String
    var total: CategoryTotal?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(category.displayName).font(theme.font(.sectionTitle))
                Spacer()
                Text("\(Formatters.money(total?.monthly ?? 0, code: code)) a month · \(Formatters.money(total?.annual ?? 0, code: code)) a year")
                    .font(theme.font(.micro))
                    .monospacedDigit()
                    .foregroundStyle(theme.inkSecondary)
            }
            .padding(.top, theme.space(2))
            .padding(.bottom, theme.space(0.5))
            .accessibilityElement(children: .combine)
            ForEach(rows) { item in
                BudgetItemRow(item: item, code: code)
            }
        }
    }
}

struct BudgetItemRow: View {
    @Bindable var item: BudgetItem
    var code: String
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: theme.space(1.5)) {
            TextField("Name", text: $item.name)
                .textFieldStyle(.plain)
                .font(theme.font(.body))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("Budget line name")
            Picker("Kind", selection: $item.kind) {
                ForEach(BudgetKind.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .labelsHidden()
            .frame(width: 120)
            MoneyField(label: "\(item.name) monthly amount", value: $item.monthlyAmount, currencyCode: code, width: 100,
                       identifier: "budget-amount-\(item.category.rawValue)-\(item.sortOrder)")
                .frame(width: 130, alignment: .trailing)
            Picker("From", selection: $item.startMonth) {
                ForEach(1...12, id: \.self) { Text(PlanCalendar.monthName($0, short: true)).tag($0) }
            }
            .labelsHidden()
            .frame(width: 70)
            .accessibilityLabel("First month")
            Picker("To", selection: $item.endMonth) {
                ForEach(1...12, id: \.self) { Text(PlanCalendar.monthName($0, short: true)).tag($0) }
            }
            .labelsHidden()
            .frame(width: 70)
            .accessibilityLabel("Last month")
            Toggle("Dream", isOn: $item.isDreamLife)
                .toggleStyle(.checkbox)
                .labelsHidden()
                .frame(width: 56, alignment: .leading)
                .help("Part of the dream-life price tag")
                .accessibilityLabel("Part of the dream life")
            Button {
                context.delete(item)
                PlanOps.save(context)
            } label: {
                Image(systemName: "xmark")
                    .font(theme.font(.printSans(10, .regular)))
                    .foregroundStyle(theme.inkTertiary)
            }
            .buttonStyle(.plain)
            .frame(width: 20)
            .accessibilityLabel("Remove \(item.name)")
        }
        .font(theme.font(.callout))
        .padding(.vertical, theme.space(0.75))
        .hairlineBelow()
        .onChange(of: item.monthlyAmount) { item.touch() }
        .onChange(of: item.name) { item.touch() }
    }
}

// MARK: - 14 Funding Strategy

struct FundingStrategyPage: View {
    @Bindable var plan: YearPlan
    @Query private var items: [BudgetItem]
    @Query private var sources: [FundingSource]
    @Environment(\.theme) private var theme

    init(plan: YearPlan) {
        self.plan = plan
        let planID = plan.id
        _items = Query(filter: #Predicate<BudgetItem> { $0.planID == planID }, sort: \BudgetItem.sortOrder)
        _sources = Query(filter: #Predicate<FundingSource> { $0.planID == planID }, sort: \FundingSource.sortOrder)
    }

    var body: some View {
        let lines = items.map(\.line)
        SectionPage(section: .fundingStrategy, headline: "Where the money *comes from*",
                    deck: "Income today, income at the target, and the gap in between. Then twelve months, side by side.",
                    maxWidth: 1160) {
            FundingStrategySection(plan: plan, sources: sources, lines: lines)
            AnnualSummarySection(plan: plan, lines: BudgetMath.lines(lines, in: .dream), funding: sources.map(\.line), scenario: .dream)
        }
    }
}
