import SwiftData
import SwiftUI
import YearOSCore

/// Build: annual goals by life area, quarterly goals, and the year at a glance.
struct BuildView: View {
    var plan: YearPlan
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @Query private var goals: [Goal]

    init(plan: YearPlan) {
        self.plan = plan
        let planID = plan.id
        _goals = Query(filter: #Predicate<Goal> { $0.planID == planID }, sort: \Goal.sortOrder)
    }

    var body: some View {
        @Bindable var coordinator = coordinator
        VStack(alignment: .leading, spacing: theme.space(2)) {
            HStack(alignment: .bottom) {
                SectionHeading(eyebrow: "Build", title: "The year, with numbers",
                               subtitle: "Annual goals by area, split into quarters. Drag cards between columns, or use their menus.")
                Spacer()
                Picker("View", selection: $coordinator.buildTab) {
                    ForEach(BuildTab.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 360)
                .accessibilityIdentifier("build-tabs")
            }
            .padding([.horizontal, .top], theme.space(3))
            Group {
                switch coordinator.buildTab {
                case .annual: AnnualBoardView(plan: plan, goals: goals)
                case .quarterly: QuarterlyBoardView(plan: plan, goals: goals)
                case .glance: YearAtAGlanceView(plan: plan)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

// MARK: - Annual board

struct AnnualBoardView: View {
    var plan: YearPlan
    var goals: [Goal]
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: theme.space(2)) {
                    ForEach(LifeArea.allCases) { area in
                        AreaColumn(plan: plan, area: area,
                                   goals: goals.filter { $0.horizon == .annual && $0.area == area }.sorted(by: Goal.ordering))
                    }
                }
                .padding(.horizontal, theme.space(3))
                .padding(.bottom, theme.space(3))
                .frame(height: max(geo.size.height, 320), alignment: .top)
            }
        }
    }
}

private struct AreaColumn: View {
    var plan: YearPlan
    var area: LifeArea
    var goals: [Goal]
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var isTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1.5)) {
            HStack(spacing: theme.space(1)) {
                Image(systemName: theme.symbol(area)).foregroundStyle(theme.color(area)).accessibilityHidden(true)
                Text(area.fullName).font(theme.font(.headline))
                Spacer()
                Text("\(goals.count)").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary).monospacedDigit()
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ProgressBar(progress: goals.isEmpty ? 0 : goals.map(\.progress).reduce(0, +) / Double(goals.count),
                        tint: theme.color(area), height: 4, label: "\(area.displayName) progress")
            ScrollView {
                VStack(spacing: theme.space(1.5)) {
                    ForEach(goals) { goal in
                        GoalCard(goal: goal)
                            .draggable("goal:\(goal.id.uuidString)")
                            .dropDestination(for: String.self) { items, _ in
                                handleDrop(items, before: goal)
                            }
                    }
                    InlineAddField(placeholder: "Add a \(area.displayName.lowercased()) goal", identifier: "add-goal-\(area.rawValue)") { title in
                        let goal = PlanOps.addGoal(title, area: area, horizon: .annual, plan: plan, context: context)
                        if let target = TargetExtractor.extract(title, ignoringYear: plan.year) {
                            goal.targetValue = target.value
                            goal.unit = target.unit
                            goal.targetMetric = title
                            PlanOps.save(context)
                        }
                    }
                }
                .padding(.bottom, theme.space(2))
            }
        }
        .padding(theme.space(1.5))
        .frame(width: 290)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
                .fill(isTargeted ? theme.color(area).opacity(0.12) : theme.surfaceSecondary.opacity(0.5))
        )
        .dropDestination(for: String.self) { items, _ in
            handleDrop(items, before: nil)
        } isTargeted: { isTargeted = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(area.fullName) goals")
    }

    private func handleDrop(_ items: [String], before target: Goal?) -> Bool {
        guard let raw = items.first, raw.hasPrefix("goal:"), let id = UUID(uuidString: String(raw.dropFirst(5))),
              let goal = (plan.goals ?? []).first(where: { $0.id == id }), goal.horizon == .annual else { return false }
        PlanOps.move(goal, to: area, context: context)
        if let target, target.id != goal.id {
            PlanOps.reorder(goal, before: target, in: goals, context: context)
        }
        return true
    }
}

struct GoalCard: View {
    var goal: Goal
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator

    var body: some View {
        Button {
            coordinator.inspect(.goal(goal.id))
        } label: {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                HStack(alignment: .top) {
                    if goal.isHeadline {
                        Image(systemName: "star.fill").foregroundStyle(theme.accent).font(.caption)
                            .accessibilityLabel("Headline goal")
                    }
                    Text(goal.title)
                        .font(theme.font(.headline))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                if goal.hasMetric {
                    Text("\(goal.targetMetric.isEmpty ? "Progress" : goal.targetMetric): \(Formatters.metric(goal.currentValue, unit: goal.unit)) of \(Formatters.metric(goal.targetValue ?? 0, unit: goal.unit))")
                        .font(theme.font(.caption))
                        .foregroundStyle(theme.inkSecondary)
                        .lineLimit(2)
                }
                ProgressBar(progress: goal.progress, tint: theme.color(goal.area), label: "Progress")
                HStack {
                    Text(goal.status.displayName)
                    Spacer()
                    if let deadline = goal.deadline { Text("Due \(Formatters.monthDay(deadline))") }
                    let children = goal.childGoals?.count ?? 0
                    if children > 0 { Text("· \(children) inside") }
                }
                .font(theme.font(.caption))
                .foregroundStyle(theme.inkSecondary)
            }
            .card(padding: theme.space(1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(goal.title), \(goal.area.displayName), \(Formatters.percent(goal.progress)) complete")
        .accessibilityHint("Shows details in the inspector")
        .contextMenu {
            Button("Show Details") { coordinator.inspect(.goal(goal.id)) }
            if goal.horizon == .annual {
                Button("Add Quarterly Goal…") { coordinator.newGoal(horizon: .quarterly, area: goal.area, parentID: goal.id) }
                Menu("Move to Area") {
                    ForEach(LifeArea.allCases) { area in
                        Button(area.fullName) { PlanOps.move(goal, to: area, context: context) }.disabled(area == goal.area)
                    }
                }
            } else {
                Menu("Move to Quarter") {
                    ForEach(1...4, id: \.self) { q in
                        Button("Q\(q)") { PlanOps.move(goal, toQuarter: q, context: context) }.disabled(goal.quarter == q)
                    }
                }
            }
            Picker("Status", selection: Binding(get: { goal.status }, set: { goal.status = $0; goal.touch(); PlanOps.save(context) })) {
                ForEach(GoalStatus.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            Divider()
            Button("Delete", role: .destructive) {
                if case .goal(goal.id) = coordinator.inspector { coordinator.inspector = nil }
                PlanOps.delete(goal, context: context)
            }
        }
    }
}

// MARK: - Quarterly

struct QuarterlyBoardView: View {
    var plan: YearPlan
    var goals: [Goal]
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: theme.space(2)) {
                    ForEach(1...4, id: \.self) { quarter in
                        QuarterColumn(plan: plan, quarter: quarter,
                                      goals: goals.filter { $0.horizon == .quarterly && $0.quarter == quarter }.sorted(by: Goal.ordering))
                    }
                }
                .padding(.horizontal, theme.space(3))
                .padding(.bottom, theme.space(3))
                .frame(height: max(geo.size.height, 320), alignment: .top)
            }
        }
    }
}

private struct QuarterColumn: View {
    var plan: YearPlan
    var quarter: Int
    var goals: [Goal]
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var isTargeted = false

    private struct GoalGroup: Identifiable {
        var id: String
        var title: String
        var goals: [Goal]
    }

    private var grouped: [GoalGroup] {
        var order: [String] = []
        var titles: [String: String] = [:]
        var map: [String: [Goal]] = [:]
        for goal in goals {
            let key = goal.parentGoal?.id.uuidString ?? "standalone"
            if map[key] == nil {
                order.append(key)
                titles[key] = goal.parentGoal?.title ?? "Standalone"
            }
            map[key, default: []].append(goal)
        }
        return order.map { GoalGroup(id: $0, title: titles[$0] ?? "", goals: map[$0] ?? []) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1.5)) {
            HStack {
                Text("Q\(quarter)").font(theme.font(.numeral(30))).foregroundStyle(theme.accent)
                VStack(alignment: .leading) {
                    Text(PlanCalendar.months(inQuarter: quarter).map { PlanCalendar.monthName($0, short: true) }.joined(separator: " · "))
                        .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    Text("\(goals.count) goals").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                }
                Spacer()
                Button {
                    coordinator.newGoal(horizon: .quarterly, area: .business, quarter: quarter)
                } label: {
                    Image(systemName: "plus.circle.fill").foregroundStyle(theme.accent)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add a goal to quarter \(quarter)")
            }
            ScrollView {
                VStack(alignment: .leading, spacing: theme.space(1.5)) {
                    ForEach(grouped) { group in
                        Text(group.title)
                            .font(theme.font(.label))
                            .textCase(theme.uppercaseLabels ? .uppercase : nil)
                            .foregroundStyle(theme.inkSecondary)
                            .lineLimit(2)
                        ForEach(group.goals) { goal in
                            GoalCard(goal: goal).draggable("goal:\(goal.id.uuidString)")
                        }
                    }
                    if goals.isEmpty {
                        EmptyHint(symbol: "square.dashed", title: "No goals yet", message: "Add one, or drag a goal here from another quarter.")
                    }
                }
            }
        }
        .padding(theme.space(1.5))
        .frame(width: 300)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
                .fill(isTargeted ? theme.accent.opacity(0.1) : theme.surfaceSecondary.opacity(0.5))
        )
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first, raw.hasPrefix("goal:"), let id = UUID(uuidString: String(raw.dropFirst(5))),
                  let goal = (plan.goals ?? []).first(where: { $0.id == id }), goal.horizon != .annual else { return false }
            PlanOps.move(goal, toQuarter: quarter, context: context)
            return true
        } isTargeted: { isTargeted = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Quarter \(quarter)")
    }
}

// MARK: - Year at a glance

struct YearAtAGlanceView: View {
    var plan: YearPlan
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator

    private struct MonthStat {
        var done = 0
        var planned = 0
    }

    private func monthStats() -> [Int: MonthStat] {
        let cal = AppCalendar.current
        var stats: [Int: MonthStat] = [:]
        for action in plan.liveActions where cal.year(of: action.date) == plan.year && action.status.countsTowardPlan {
            let m = cal.month(of: action.date)
            var s = stats[m] ?? MonthStat()
            s.planned += 1
            if action.isDone { s.done += 1 }
            stats[m] = s
        }
        return stats
    }

    var body: some View {
        let stats = monthStats()
        let dream = BudgetMath.lines(plan.budgetLines, in: .dream)
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: theme.space(2)), count: 4), spacing: theme.space(2)) {
                ForEach(1...12, id: \.self) { month in
                    let objectives = plan.objectives(month: month)
                    let s = stats[month] ?? MonthStat()
                    let rate = CompletionStats.rate(done: s.done, planned: s.planned)
                    Button {
                        coordinator.openMonth(month, year: plan.year)
                    } label: {
                        VStack(alignment: .leading, spacing: theme.space(1)) {
                            HStack {
                                Text(PlanCalendar.monthName(month)).font(theme.font(.title))
                                Spacer()
                                Text("Q\(PlanCalendar.quarter(ofMonth: month))").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                            }
                            HStack(spacing: theme.space(2)) {
                                VStack(alignment: .leading) {
                                    Text("\(objectives.filter(\.isDone).count)/\(objectives.count)").font(theme.font(.numeral(22))).monospacedDigit()
                                    Text("objectives").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                                }
                                VStack(alignment: .leading) {
                                    Text(Formatters.percent(rate)).font(theme.font(.numeral(22))).monospacedDigit()
                                    Text("actions done").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                                }
                            }
                            ProgressBar(progress: rate, height: 4, label: "Actions done")
                            Text("Dream budget \(Formatters.money(BudgetMath.outflow(inMonth: month, dream), code: plan.currencyCode))")
                                .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                        }
                        .card()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint("Opens \(PlanCalendar.monthName(month)) in Execute")
                }
            }
            .padding(theme.space(3))
        }
    }
}
