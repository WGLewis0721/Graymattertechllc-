import Charts
import SwiftData
import SwiftUI
import YearOSCore

/// Budget: the dream-life price tag, the monthly cost breakdown, the funding
/// strategy with gap math, and a twelve-month summary.
struct BudgetView: View {
    @Bindable var plan: YearPlan
    @Query private var items: [BudgetItem]
    @Query private var sources: [FundingSource]
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var scenario: BudgetScenario = .dream
    @State private var aiRunner = AIRunner()
    @State private var dreamDescription = ""
    @State private var estimates: [PlannerPrompts.BudgetEstimate] = []
    @SceneStorage("budgetScroll") private var storedScroll = ""
    @State private var scrollID: String?

    init(plan: YearPlan) {
        self.plan = plan
        let planID = plan.id
        _items = Query(filter: #Predicate<BudgetItem> { $0.planID == planID }, sort: \BudgetItem.sortOrder)
        _sources = Query(filter: #Predicate<FundingSource> { $0.planID == planID }, sort: \FundingSource.sortOrder)
    }

    private var lines: [BudgetLine] { items.map(\.line) }
    private var funding: [FundingLine] { sources.map(\.line) }
    private var code: String { plan.currencyCode }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(4)) {
                priceTag.id("tag")
                breakdown.id("breakdown")
                FundingStrategySection(plan: plan, sources: sources, lines: lines).id("funding")
                AnnualSummarySection(plan: plan, lines: BudgetMath.lines(lines, in: scenario), funding: funding, scenario: scenario).id("summary")
                Text("\(Brand.appName) is a planning tool, not financial advice. The numbers are only as good as the ones you enter.")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
            }
            .scrollTargetLayout()
            .padding(theme.space(4))
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition(id: $scrollID)
        .onAppear { if !storedScroll.isEmpty { scrollID = storedScroll } }
        .onChange(of: scrollID) { storedScroll = scrollID ?? "" }
        .aiRunner(aiRunner, ai: environment.ai)
    }

    // MARK: Price tag

    private var priceTag: some View {
        let tag = BudgetMath.dreamPriceTag(lines)
        let current = BudgetMath.lines(lines, in: .current)
        return VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Budget", title: "Your dream life has a price tag.",
                           subtitle: "Price every part of the life you described. Then fund it.")
            HStack(alignment: .bottom, spacing: theme.space(5)) {
                BigNumber(value: Formatters.money(tag.monthly, code: code), caption: "Dream life per month", size: 64, tint: theme.accent)
                    .accessibilityIdentifier("budget-monthly-total")
                BigNumber(value: Formatters.money(tag.annual, code: code), caption: "Per year", size: 40)
                    .accessibilityIdentifier("budget-annual-total")
                if !current.isEmpty {
                    BigNumber(value: Formatters.money(BudgetMath.averageMonthlyOutflow(current), code: code),
                              caption: "Current life per month", size: 28)
                }
            }
        }
        .card(padding: theme.space(3))
    }

    // MARK: Breakdown

    private var breakdown: some View {
        let visible = items.filter { scenario == .dream ? $0.isDreamLife : !$0.isDreamLife }
        let totals = BudgetMath.categoryTotals(visible.map(\.line))
        return VStack(alignment: .leading, spacing: theme.space(2)) {
            HStack {
                SectionHeading(eyebrow: "Breakdown", title: "Monthly cost breakdown")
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
                .frame(width: 120)
            }
            HStack(alignment: .top, spacing: theme.space(3)) {
                VStack(alignment: .leading, spacing: theme.space(1.5)) {
                    ForEach(BudgetCategory.allCases) { category in
                        let rows = visible.filter { $0.category == category }
                        if !rows.isEmpty {
                            CategoryBlock(category: category, rows: rows, code: code,
                                          total: totals.first { $0.category == category })
                        }
                    }
                    addRow(visibleIsEmpty: visible.isEmpty)
                }
                .frame(maxWidth: .infinity)
                CategoryChart(totals: totals, code: code).frame(width: 300)
            }
            dreamEstimator
        }
        .card(padding: theme.space(3))
    }

    private func addRow(visibleIsEmpty: Bool) -> some View {
        HStack {
            Menu {
                ForEach(BudgetCategory.allCases) { category in
                    Button(category.displayName) {
                        PlanOps.addBudgetItem("New \(category.displayName.lowercased()) item", category: category, plan: plan, context: context,
                                              kind: category == .savings ? .savingsGoal : (category == .debt ? .debtPayoff : .expense),
                                              isDreamLife: scenario == .dream)
                    }
                }
            } label: {
                Label("Add a line", systemImage: "plus")
            }
            .fixedSize()
            .accessibilityIdentifier("budget-add-line")
            if visibleIsEmpty {
                Text(scenario == .dream ? "Add the costs of your dream life." : "Add what life costs today, to compare.")
                    .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
            }
        }
    }

    @ViewBuilder
    private var dreamEstimator: some View {
        if environment.ai.isAvailable {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Estimate from a description")
                HStack {
                    TextField("Describe the dream life", text: $dreamDescription,
                              prompt: Text("A one-bedroom in Atlanta, a paid-off car, Pilates three times a week, two trips a year…"))
                        .textFieldStyle(.roundedBorder)
                    AIButton(title: "Estimate", isWorking: aiRunner.isWorking) { estimate() }
                        .disabled(dreamDescription.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                ForEach(estimates) { e in
                    HStack {
                        Text(e.category.displayName).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary).frame(width: 120, alignment: .leading)
                        Text(e.name)
                        Spacer()
                        Text(Formatters.money(e.monthlyAmount, code: code)).monospacedDigit()
                        Button("Add") {
                            PlanOps.addBudgetItem(e.name, category: e.category, plan: plan, context: context, kind: e.kind,
                                                  amount: e.monthlyAmount, isDreamLife: true, notes: e.notes)
                            estimates.removeAll { $0.id == e.id }
                        }
                        Button { estimates.removeAll { $0.id == e.id } } label: { Image(systemName: "xmark") }
                            .accessibilityLabel("Discard estimate")
                    }
                    .buttonStyle(.borderless)
                }
                if estimates.count > 1 {
                    Button("Add all \(estimates.count)") {
                        for e in estimates {
                            PlanOps.addBudgetItem(e.name, category: e.category, plan: plan, context: context, kind: e.kind,
                                                  amount: e.monthlyAmount, isDreamLife: true, notes: e.notes)
                        }
                        estimates = []
                    }
                    .buttonStyle(QuietButtonStyle())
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

/// One category's rows with inline editing and a subtotal.
private struct CategoryBlock: View {
    var category: BudgetCategory
    var rows: [BudgetItem]
    var code: String
    var total: CategoryTotal?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(0.75)) {
            HStack {
                Label(category.displayName, systemImage: category.symbol).font(theme.font(.headline))
                Spacer()
                Text("\(Formatters.money(total?.monthly ?? 0, code: code))/mo · \(Formatters.money(total?.annual ?? 0, code: code))/yr")
                    .font(theme.font(.callout))
                    .monospacedDigit()
                    .foregroundStyle(theme.inkSecondary)
            }
            .accessibilityElement(children: .combine)
            ForEach(rows) { item in
                BudgetItemRow(item: item, code: code)
            }
        }
        .padding(.bottom, theme.space(1))
        .overlay(alignment: .bottom) { Rectangle().fill(theme.hairline).frame(height: 1) }
    }
}

struct BudgetItemRow: View {
    @Bindable var item: BudgetItem
    var code: String
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: theme.space(1)) {
            TextField("Name", text: $item.name)
                .textFieldStyle(.plain)
                .accessibilityLabel("Budget line name")
            Picker("Kind", selection: $item.kind) {
                ForEach(BudgetKind.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .labelsHidden()
            .frame(width: 120)
            MoneyField(label: "\(item.name) monthly amount", value: $item.monthlyAmount, currencyCode: code,
                       identifier: "budget-amount-\(item.category.rawValue)-\(item.sortOrder)")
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
                .help("Part of the dream-life price tag")
            Button {
                context.delete(item)
                PlanOps.save(context)
            } label: {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Remove \(item.name)")
        }
        .font(theme.font(.callout))
        .onChange(of: item.monthlyAmount) { item.touch() }
        .onChange(of: item.name) { item.touch() }
    }
}

/// Donut of category share, with an accessible table behind it.
struct CategoryChart: View {
    var totals: [CategoryTotal]
    var code: String
    @Environment(\.theme) private var theme
    @State private var showsTable = false

    var body: some View {
        let sum = totals.reduce(Decimal(0)) { $0 + $1.annual }
        VStack(alignment: .leading, spacing: theme.space(1)) {
            GroupLabel(text: "Share by category")
            if sum > 0 {
                Chart(totals) { total in
                    SectorMark(angle: .value("Annual", Formatters.double(total.annual)), innerRadius: .ratio(0.6), angularInset: 1.5)
                        .foregroundStyle(by: .value("Category", total.category.displayName))
                        .cornerRadius(3)
                }
                .chartLegend(position: .bottom, alignment: .leading)
                .frame(height: 260)
                .accessibilityLabel("Category share chart")
                DisclosureGroup("Show as a table", isExpanded: $showsTable) {
                    ForEach(totals) { total in
                        HStack {
                            Text(total.category.displayName)
                            Spacer()
                            Text(Formatters.money(total.annual, code: code)).monospacedDigit()
                            Text(Formatters.percent(Formatters.double(total.annual) / Formatters.double(sum)))
                                .monospacedDigit().frame(width: 44, alignment: .trailing)
                        }
                        .font(theme.font(.caption))
                    }
                }
            } else {
                EmptyHint(symbol: "chart.pie", title: "No amounts yet", message: "Enter monthly amounts to see where the money goes.")
            }
        }
    }
}
