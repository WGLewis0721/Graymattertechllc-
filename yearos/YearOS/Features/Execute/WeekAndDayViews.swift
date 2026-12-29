import SwiftData
import SwiftUI
import YearOSCore

// MARK: - Week

/// Seven day columns with a priorities rail. Drag actions between days, or
/// drag a priority onto a day to create an action from it.
struct WeekView: View {
    var plan: YearPlan
    var weekStart: Date
    @Query private var actions: [DailyAction]
    @Query private var priorities: [WeeklyPriority]
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var aiRunner = AIRunner()
    @State private var suggestions: [PlannerPrompts.Suggestion] = []

    init(plan: YearPlan, weekStart: Date) {
        self.plan = plan
        self.weekStart = weekStart
        let planID = plan.id
        let start = weekStart
        let end = AppCalendar.current.addingDays(7, to: weekStart)
        _actions = Query(filter: #Predicate<DailyAction> { a in
            a.planID == planID && a.date >= start && a.date < end && a.deletedAt == nil
        }, sort: \DailyAction.sortOrder)
        _priorities = Query(filter: #Predicate<WeeklyPriority> { p in
            p.planID == planID && p.weekStartDate == start
        }, sort: \WeeklyPriority.sortOrder)
    }

    var body: some View {
        let cal = AppCalendar.current
        let days = cal.weekDays(startingAt: weekStart)
        let byDay = Dictionary(grouping: actions, by: \.date)
        ScrollView {
        HStack(alignment: .top, spacing: theme.space(2)) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: theme.space(1)) {
                    ForEach(days, id: \.self) { day in
                        WeekDayColumn(day: day, actions: (byDay[day] ?? []).sorted(by: DailyAction.timeOrdering), plan: plan)
                    }
                }
                .padding(.bottom, theme.space(2))
            }
            prioritiesRail.frame(width: 280)
        }
        .padding(.horizontal, theme.space(3))
        .padding(.bottom, theme.space(3))
        }
        .aiRunner(aiRunner, ai: environment.ai)
    }

    private var prioritiesRail: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            GroupLabel(text: "Weekly priorities", trailing: "\(priorities.count)/\(PlanOps.priorityCap)")
            Text("Drag a priority onto a day to plan an action for it.")
                .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            Group {
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    ForEach(priorities) { priority in
                        PriorityRow(priority: priority)
                            .padding(theme.space(1))
                            .background(RoundedRectangle(cornerRadius: 8).fill(theme.surfaceSecondary))
                            .draggable("priority:\(priority.id.uuidString)")
                    }
                    if priorities.count > PlanOps.priorityCap {
                        Label("More than five this week. Fewer priorities, more finishing.", systemImage: "exclamationmark.triangle")
                            .font(theme.font(.caption)).foregroundStyle(theme.warning)
                    }
                    InlineAddField(placeholder: "Add a priority… (#area)", identifier: "week-add-priority") { text in
                        let parsed = QuickAddParser.parse(text, reference: weekStart, calendar: AppCalendar.current)
                        PlanOps.addPriority(parsed.title.isEmpty ? text : parsed.title, area: parsed.area ?? .being,
                                            weekOf: weekStart, plan: plan, context: context)
                    }
                    AIButton(title: "Suggest priorities", isWorking: aiRunner.isWorking) { suggest() }
                    ForEach(suggestions) { s in
                        HStack {
                            AreaBadge(area: s.area, showsName: false)
                            Text(s.title).font(theme.font(.callout))
                            Spacer()
                            Button("Add") {
                                let goal = plan.allGoals.first { $0.title == s.goalTitle }
                                PlanOps.addPriority(s.title, area: s.area, weekOf: weekStart, plan: plan, context: context, goal: goal)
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
        .card()
    }

    private func suggest() {
        let cal = AppCalendar.current
        let lastWeek = cal.addingDays(-7, to: weekStart)
        let unfinished = PlanOps.priorities(weekOf: lastWeek, in: plan).filter { !$0.isDone }.map(\.title)
        let goals = plan.annualGoals.map { (title: $0.title, area: $0.area, progress: $0.progress) }
        let request = AIRequest(title: "Suggest this week's priorities", system: PlannerPrompts.system,
                                user: PlannerPrompts.weeklyPriorities(goals: goals, weekLabel: Formatters.weekRange(weekStart, calendar: cal),
                                                                      unfinished: unfinished))
        aiRunner.start(request, ai: environment.ai) { reply in
            suggestions = Array(try PlannerPrompts.parseSuggestions(reply).prefix(5))
        }
    }
}

private struct WeekDayColumn: View {
    var day: Date
    var actions: [DailyAction]
    var plan: YearPlan
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var isTargeted = false

    var body: some View {
        let isToday = AppCalendar.current.isSameDay(day, Date())
        let c = CompletionStats.completion(actions.map(\.fact))
        VStack(alignment: .leading, spacing: theme.space(1)) {
            Button {
                coordinator.openDay(day)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(day.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                        .font(theme.font(.label))
                        .foregroundStyle(isToday ? theme.accent : theme.inkSecondary)
                    Text("\(AppCalendar.current.dayOfMonth(of: day))")
                        .font(theme.font(.numeral(26)))
                        .foregroundStyle(isToday ? theme.accent : theme.ink)
                    Text("\(c.done)/\(c.planned) done").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(Formatters.day(day)), \(c.done) of \(c.planned) done. Open day")
            ForEach(environment.calendar.events(on: day)) { event in
                Text(event.isAllDay ? event.title : "\(Formatters.time(event.start)) \(event.title)")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
                    .lineLimit(1)
                    .padding(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 4).fill(theme.surfaceSecondary))
            }
            ForEach(actions) { action in
                WeekActionChip(action: action)
                    .draggable("action:\(action.id.uuidString)")
            }
            InlineAddField(placeholder: "Add", identifier: "week-add-\(AppCalendar.current.dayOfMonth(of: day))") { text in
                PlanOps.addAction(fromShorthand: text, defaultDay: day, defaultArea: .being, plan: plan, context: context)
            }
            Spacer(minLength: theme.space(4))
        }
        .padding(theme.space(1))
        .frame(width: 168)
        .frame(minHeight: 420, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
                .fill(isTargeted ? theme.accent.opacity(0.14) : (isToday ? theme.accent.opacity(0.05) : theme.surfaceSecondary.opacity(0.45)))
        )
        .dropDestination(for: String.self) { items, _ in
            DropHandler.handle(items, day: day, plan: plan, context: context)
        } isTargeted: { isTargeted = $0 }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Formatters.day(day))
    }
}

private struct WeekActionChip: View {
    var action: DailyAction
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            CheckButton(isOn: action.isDone, title: action.title, tint: theme.color(action.area), size: 13) {
                coordinator.toggle(action)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(action.title)
                    .font(theme.font(.callout))
                    .strikethrough(action.isDone || action.status == .moved, color: theme.inkSecondary)
                    .foregroundStyle(action.status == .pending ? theme.ink : theme.inkSecondary)
                    .lineLimit(3)
                if let time = action.scheduledTime {
                    Text(Formatters.time(time)).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(theme.surface)
                .overlay(alignment: .leading) {
                    Rectangle().fill(theme.color(action.area)).frame(width: 3)
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
        )
        .contentShape(Rectangle())
        .onTapGesture { coordinator.inspect(.action(action.id)) }
        .contextMenu { ActionMenu(action: action) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(action.title), \(action.area.displayName), \(action.status.displayName)")
        .accessibilityAction(named: action.isDone ? "Mark not done" : "Mark done") { coordinator.toggle(action) }
        .accessibilityAction(named: "Move to tomorrow") { coordinator.moveToTomorrow(action) }
    }
}

// MARK: - Day

/// One day as a timeline, with total estimated time and focus mode.
struct DayView: View {
    var plan: YearPlan
    var day: Date
    @Query private var actions: [DailyAction]
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var selection: UUID?

    init(plan: YearPlan, day: Date) {
        self.plan = plan
        self.day = day
        let planID = plan.id
        let start = day
        let end = AppCalendar.current.addingDays(1, to: day)
        _actions = Query(filter: #Predicate<DailyAction> { a in
            a.planID == planID && a.date >= start && a.date < end && a.deletedAt == nil
        }, sort: \DailyAction.sortOrder)
    }

    private var ordered: [DailyAction] { actions.sorted(by: DailyAction.timeOrdering) }

    var body: some View {
        @Bindable var coordinator = coordinator
        let totalMinutes = actions.filter { $0.status == .pending }.compactMap(\.estimatedMinutes).reduce(0, +)
        let events = environment.calendar.events(on: day)
        VStack(alignment: .leading, spacing: theme.space(1.5)) {
            HStack(spacing: theme.space(3)) {
                BigNumber(value: "\(actions.filter(\.isDone).count)/\(actions.filter { $0.status.countsTowardPlan }.count)", caption: "Done", size: 32)
                BigNumber(value: Formatters.minutes(totalMinutes), caption: "Planned time left", size: 32)
                Spacer()
            }
            .padding(.horizontal, theme.space(3))
            List(selection: $selection) {
                if !events.isEmpty {
                    Section("Calendar") {
                        ForEach(events) { event in
                            HStack {
                                Text(event.isAllDay ? "All day" : Formatters.time(event.start))
                                    .font(theme.font(.caption)).monospacedDigit().frame(width: 64, alignment: .leading)
                                Text(event.title)
                            }
                            .foregroundStyle(theme.inkSecondary)
                            .selectionDisabled()
                        }
                    }
                }
                Section("Actions") {
                    ForEach(ordered) { action in
                        HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
                            Text(action.scheduledTime.map(Formatters.time) ?? "Anytime")
                                .font(theme.font(.caption))
                                .monospacedDigit()
                                .foregroundStyle(theme.inkSecondary)
                                .frame(width: 64, alignment: .leading)
                            ActionRow(action: action)
                        }
                        .tag(action.id)
                    }
                    InlineAddField(placeholder: "Add an action for this day… (#area 9am 30m)", identifier: "day-add") { text in
                        PlanOps.addAction(fromShorthand: text, defaultDay: day, defaultArea: .being, plan: plan, context: context)
                    }
                    .selectionDisabled()
                }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .onKeyPress(.space) {
                guard let id = selection, let action = actions.first(where: { $0.id == id }) else { return .ignored }
                coordinator.toggle(action)
                return .handled
            }
            .onDeleteCommand {
                guard let id = selection, let action = actions.first(where: { $0.id == id }) else { return }
                coordinator.trash(action)
            }
        }
        .sheet(isPresented: $coordinator.isFocusModeActive) {
            FocusModeView(plan: plan, day: day)
        }
    }
}

/// Everything hidden except the next action, in very large type.
struct FocusModeView: View {
    var plan: YearPlan
    var day: Date
    @Query private var actions: [DailyAction]
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    init(plan: YearPlan, day: Date) {
        self.plan = plan
        self.day = day
        let planID = plan.id
        let start = day
        let end = AppCalendar.current.addingDays(1, to: day)
        _actions = Query(filter: #Predicate<DailyAction> { a in
            a.planID == planID && a.date >= start && a.date < end && a.deletedAt == nil
        }, sort: \DailyAction.sortOrder)
    }

    private var next: DailyAction? {
        actions.sorted(by: DailyAction.timeOrdering).first { $0.status == .pending }
    }

    var body: some View {
        VStack(spacing: theme.space(4)) {
            HStack {
                Text("FOCUS").font(theme.font(.label)).tracking(3).foregroundStyle(theme.accent)
                Spacer()
                Button("Exit focus") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .buttonStyle(QuietButtonStyle())
            }
            Spacer()
            if let next {
                VStack(spacing: theme.space(2)) {
                    AreaBadge(area: next.area)
                    Text(next.title)
                        .font(theme.font(.numeral(56)))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    if let minutes = next.estimatedMinutes {
                        Text(Formatters.minutes(minutes)).font(theme.font(.title)).foregroundStyle(theme.inkSecondary)
                    }
                    HStack(spacing: theme.space(2)) {
                        Button("Done") { coordinator.toggle(next) }
                            .buttonStyle(AccentButtonStyle())
                            .keyboardShortcut(.defaultAction)
                        Button("Skip") { coordinator.skip(next) }
                            .buttonStyle(QuietButtonStyle())
                    }
                }
            } else {
                VStack(spacing: theme.space(2)) {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 64)).foregroundStyle(theme.positive)
                    Text("Nothing left for today.").font(theme.font(.display))
                }
            }
            Spacer()
        }
        .padding(theme.space(5))
        .frame(minWidth: 760, minHeight: 520)
        .background(DecoratedBackground(section: .execute))
    }
}
