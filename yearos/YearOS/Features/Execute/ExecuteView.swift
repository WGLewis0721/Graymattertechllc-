import SwiftData
import SwiftUI
import YearOSCore

/// Execute: month calendars with objectives, weeks with priorities, days with actions.
struct ExecuteView: View {
    var plan: YearPlan
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    private var cal: PlanCalendar { AppCalendar.current }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding([.horizontal, .top], theme.space(3))
                .padding(.bottom, theme.space(1.5))
            if coordinator.executeMode == .month {
                monthStrip.padding(.horizontal, theme.space(3)).padding(.bottom, theme.space(1.5))
            }
            Group {
                switch coordinator.executeMode {
                case .month:
                    MonthView(plan: plan, year: cal.year(of: coordinator.focusDate), month: cal.month(of: coordinator.focusDate))
                case .week:
                    WeekView(plan: plan, weekStart: cal.weekStart(of: coordinator.focusDate))
                case .day:
                    DayView(plan: plan, day: cal.startOfDay(coordinator.focusDate))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .task(id: visibleRange) {
            RecurrenceService.materialize(plan: plan, from: visibleRange.lowerBound, through: visibleRange.upperBound, context: context)
        }
    }

    /// Days on screen, for generating repeating actions.
    private var visibleRange: ClosedRange<Date> {
        let focus = coordinator.focusDate
        switch coordinator.executeMode {
        case .month:
            let range = cal.monthRange(year: cal.year(of: focus), month: cal.month(of: focus))
            return range.lowerBound...cal.addingDays(-1, to: range.upperBound)
        case .week:
            let start = cal.weekStart(of: focus)
            return start...cal.addingDays(6, to: start)
        case .day:
            let day = cal.startOfDay(focus)
            return day...day
        }
    }

    private var title: String {
        let focus = coordinator.focusDate
        switch coordinator.executeMode {
        case .month: return "\(PlanCalendar.monthName(cal.month(of: focus))) \(String(cal.year(of: focus)))"
        case .week: return "Week of \(Formatters.weekRange(cal.weekStart(of: focus), calendar: cal))"
        case .day: return Formatters.day(focus)
        }
    }

    private var header: some View {
        @Bindable var coordinator = coordinator
        return HStack(alignment: .center, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Execute")
                    .font(theme.font(.label))
                    .textCase(theme.uppercaseLabels ? .uppercase : nil)
                    .tracking(1.2)
                    .foregroundStyle(theme.accent)
                Text(title)
                    .font(theme.font(.display))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("execute-title")
            }
            Spacer()
            HStack(spacing: theme.space(0.5)) {
                Button { step(-1) } label: { Image(systemName: "chevron.left") }
                    .keyboardShortcut("[", modifiers: [.command])
                    .accessibilityLabel("Previous")
                Button("Today") { coordinator.focusDate = AppCalendar.today }
                Button { step(1) } label: { Image(systemName: "chevron.right") }
                    .keyboardShortcut("]", modifiers: [.command])
                    .accessibilityLabel("Next")
            }
            .buttonStyle(QuietButtonStyle())
            Picker("View", selection: $coordinator.executeMode) {
                ForEach(ExecuteMode.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            .accessibilityIdentifier("execute-mode")
            if coordinator.executeMode == .day {
                Button {
                    coordinator.isFocusModeActive = true
                } label: {
                    Label("Focus", systemImage: "scope")
                }
                .buttonStyle(AccentButtonStyle())
                .help("Hide everything except the next action")
            }
        }
    }

    private var monthStrip: some View {
        let focus = coordinator.focusDate
        let year = cal.year(of: focus)
        return HStack(spacing: 4) {
            ForEach(1...12, id: \.self) { month in
                let isCurrent = cal.month(of: focus) == month
                Button(PlanCalendar.monthName(month, short: true)) {
                    coordinator.focusDate = cal.monthStart(year: year, month: month)
                }
                .buttonStyle(.plain)
                .font(theme.font(.callout))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(isCurrent ? theme.accent : theme.surfaceSecondary))
                .foregroundStyle(isCurrent ? theme.onAccent : theme.ink)
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
            }
        }
    }

    private func step(_ direction: Int) {
        let focus = coordinator.focusDate
        switch coordinator.executeMode {
        case .month:
            let y = cal.year(of: focus), m = cal.month(of: focus)
            let total = y * 12 + (m - 1) + direction
            coordinator.focusDate = cal.monthStart(year: total / 12, month: total % 12 + 1)
        case .week:
            coordinator.focusDate = cal.addingDays(7 * direction, to: focus)
        case .day:
            coordinator.focusDate = cal.addingDays(direction, to: focus)
        }
    }
}

// MARK: - Month

struct MonthView: View {
    var plan: YearPlan
    var year: Int
    var month: Int
    @Query private var actions: [DailyAction]
    @Query private var objectives: [Objective]
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var aiRunner = AIRunner()
    @State private var suggestions: [PlannerPrompts.Suggestion] = []

    init(plan: YearPlan, year: Int, month: Int) {
        self.plan = plan
        self.year = year
        self.month = month
        let planID = plan.id
        let range = AppCalendar.current.monthRange(year: year, month: month)
        let start = range.lowerBound, end = range.upperBound
        _actions = Query(filter: #Predicate<DailyAction> { a in
            a.planID == planID && a.date >= start && a.date < end && a.deletedAt == nil
        }, sort: \DailyAction.date)
        _objectives = Query(filter: #Predicate<Objective> { o in
            o.planID == planID && o.month == month && o.year == year
        }, sort: \Objective.sortOrder)
    }

    var body: some View {
        let cal = AppCalendar.current
        let byDay = Dictionary(grouping: actions, by: \.date)
        ScrollView {
        HStack(alignment: .top, spacing: theme.space(2)) {
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    ForEach(PlanCalendar.shortWeekdayNames, id: \.self) { name in
                        Text(name).font(theme.font(.label)).foregroundStyle(theme.inkSecondary).frame(maxWidth: .infinity)
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                    ForEach(Array(cal.monthGrid(year: year, month: month).enumerated()), id: \.offset) { _, day in
                        if let day {
                            DayCell(day: day, actions: byDay[day] ?? [], plan: plan)
                        } else {
                            Color.clear.frame(height: 78).accessibilityHidden(true)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            objectivesPanel
                .frame(width: 320)
        }
        .padding(.horizontal, theme.space(3))
        .padding(.bottom, theme.space(3))
        }
        .aiRunner(aiRunner, ai: environment.ai)
    }

    private var objectivesPanel: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            GroupLabel(text: "Objectives for \(PlanCalendar.monthName(month))",
                       trailing: "\(objectives.filter(\.isDone).count)/\(objectives.count)")
            Group {
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    if year != plan.year {
                        Text("Objectives belong to your \(String(plan.year)) plan. Move to a month in \(String(plan.year)) to see them.")
                            .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    }
                    ForEach(objectives) { objective in
                        ObjectiveRow(objective: objective)
                    }
                    if year == plan.year {
                        InlineAddField(placeholder: "Add an objective… (#area)", identifier: "add-objective") { text in
                            let parsed = QuickAddParser.parse(text, reference: Date(), calendar: AppCalendar.current)
                            PlanOps.addObjective(parsed.title.isEmpty ? text : parsed.title, month: month, plan: plan,
                                                 context: context, area: parsed.area)
                        }
                        AIButton(title: "Suggest objectives", isWorking: aiRunner.isWorking) { suggest() }
                        ForEach(suggestions) { s in
                            HStack {
                                AreaBadge(area: s.area, showsName: false)
                                Text(s.title).font(theme.font(.callout))
                                Spacer()
                                Button("Add") {
                                    let goal = plan.allGoals.first { $0.title == s.goalTitle }
                                    PlanOps.addObjective(s.title, month: month, plan: plan, context: context, area: s.area, goal: goal)
                                    suggestions.removeAll { $0.id == s.id }
                                }
                                Button { suggestions.removeAll { $0.id == s.id } } label: { Image(systemName: "xmark") }
                                    .accessibilityLabel("Discard suggestion")
                            }
                            .buttonStyle(.borderless)
                            .padding(6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(theme.accent.opacity(0.08)))
                        }
                    }
                }
            }
        }
        .card()
    }

    private func suggest() {
        let quarter = PlanCalendar.quarter(ofMonth: month)
        let goals = plan.allGoals.filter { $0.horizon == .annual || ($0.horizon == .quarterly && $0.quarter == quarter) }
            .map { (title: $0.title, area: $0.area) }
        let request = AIRequest(title: "Suggest objectives for \(PlanCalendar.monthName(month))", system: PlannerPrompts.system,
                                user: PlannerPrompts.monthlyObjectives(goals: goals, month: month, year: year))
        aiRunner.start(request, ai: environment.ai) { reply in
            suggestions = try PlannerPrompts.parseSuggestions(reply)
        }
    }
}

private struct DayCell: View {
    var day: Date
    var actions: [DailyAction]
    var plan: YearPlan
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var isTargeted = false

    var body: some View {
        let cal = AppCalendar.current
        let c = CompletionStats.completion(actions.map(\.fact))
        let isToday = cal.isSameDay(day, Date())
        Button {
            coordinator.openDay(day)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("\(cal.dayOfMonth(of: day))")
                        .font(theme.font(.headline))
                        .foregroundStyle(isToday ? theme.onAccent : theme.ink)
                        .padding(.horizontal, isToday ? 6 : 0)
                        .background(Capsule().fill(isToday ? theme.accent : .clear))
                    Spacer()
                    if c.planned > 0 && c.done == c.planned {
                        Image(systemName: "checkmark.seal.fill").font(.caption).foregroundStyle(theme.positive)
                    }
                }
                Spacer(minLength: 0)
                if c.planned > 0 {
                    HStack(spacing: 2) {
                        ForEach(Array(Set(actions.map(\.area))).sorted { $0.rawValue < $1.rawValue }) { area in
                            AreaDot(area: area, size: 6)
                        }
                    }
                    Text("\(c.done)/\(c.planned)").font(theme.font(.caption)).monospacedDigit().foregroundStyle(theme.inkSecondary)
                }
            }
            .padding(6)
            .frame(maxWidth: .infinity, minHeight: 78, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 8), style: .continuous)
                    .fill(isTargeted ? theme.accent.opacity(0.2) : theme.accent.opacity(0.04 + 0.22 * c.rate))
            )
            .overlay(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 8), style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 0.5)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dropDestination(for: String.self) { items, _ in
            DropHandler.handle(items, day: day, plan: plan, context: context)
        } isTargeted: { isTargeted = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Formatters.day(day)), \(c.done) of \(c.planned) actions done")
        .accessibilityHint("Opens the day")
    }
}

/// Drops onto a day: an action is rescheduled; a priority becomes a new action.
@MainActor
enum DropHandler {
    static func handle(_ items: [String], day: Date, plan: YearPlan, context: ModelContext) -> Bool {
        guard let raw = items.first else { return false }
        if raw.hasPrefix("action:"), let id = UUID(uuidString: String(raw.dropFirst(7))),
           let action = (plan.actions ?? []).first(where: { $0.id == id }) {
            PlanOps.reschedule(action, to: day, plan: plan, context: context)
            return true
        }
        if raw.hasPrefix("priority:"), let id = UUID(uuidString: String(raw.dropFirst(9))),
           let priority = (plan.priorities ?? []).first(where: { $0.id == id }) {
            PlanOps.addAction(priority.title, area: priority.area, on: day, plan: plan, context: context, priority: priority)
            return true
        }
        return false
    }
}

struct ObjectiveRow: View {
    @Bindable var objective: Objective
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
            CheckButton(isOn: objective.isDone, title: objective.title, tint: objective.area.map { theme.color($0) }) {
                PlanOps.setStatus(objective, objective.isDone ? .inProgress : .done, context: context)
                if objective.isDone { coordinator.celebrate() }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(objective.title)
                    .font(theme.font(.body))
                    .strikethrough(objective.isDone, color: theme.inkSecondary)
                HStack(spacing: 6) {
                    if let area = objective.area { AreaBadge(area: area) }
                    if let goal = objective.goal {
                        Text(goal.title).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary).lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { coordinator.inspect(.objective(objective.id)) }
        .contextMenu {
            Button("Show Details") { coordinator.inspect(.objective(objective.id)) }
            Menu("Move to Month") {
                ForEach(1...12, id: \.self) { m in
                    Button(PlanCalendar.monthName(m)) {
                        objective.month = m
                        objective.touch()
                        PlanOps.save(context)
                    }
                    .disabled(m == objective.month)
                }
            }
            Divider()
            Button("Delete", role: .destructive) {
                context.delete(objective)
                PlanOps.save(context)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: objective.isDone ? "Mark not done" : "Mark done") {
            PlanOps.setStatus(objective, objective.isDone ? .inProgress : .done, context: context)
        }
    }
}
