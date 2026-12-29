import SwiftData
import SwiftUI
import YearOSCore

/// Today, refreshed when the date changes at midnight.
struct TodayView: View {
    var plan: YearPlan
    @State private var day = AppCalendar.today

    var body: some View {
        TodayContent(plan: plan, day: day)
            .id(day)
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                Task { @MainActor in day = AppCalendar.today }
            }
    }
}

private struct ActionGroup: Identifiable {
    var id: String
    var title: String
    var area: LifeArea?
    var actions: [DailyAction]
}

struct TodayContent: View {
    var plan: YearPlan
    var day: Date
    @Query private var actions: [DailyAction]
    @Query private var priorities: [WeeklyPriority]
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @AppStorage(Prefs.todayGrouping) private var grouping = TodayGrouping.area.rawValue
    @AppStorage(Prefs.endOfDayHour) private var endOfDayHour = 19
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
        let week = AppCalendar.current.weekStart(of: day)
        _priorities = Query(filter: #Predicate<WeeklyPriority> { p in
            p.planID == planID && p.weekStartDate == week
        }, sort: \WeeklyPriority.sortOrder)
    }

    private var ordered: [DailyAction] {
        actions.sorted(by: DailyAction.ordering)
    }

    private var completion: (done: Int, planned: Int, rate: Double) {
        CompletionStats.completion(actions.map(\.fact))
    }

    var body: some View {
        List(selection: $selection) {
            Section {
                header.selectionDisabled()
            }
            if day < AppCalendar.current.yearRange(plan.year).lowerBound {
                Section {
                    NoticeBanner(symbol: "hourglass",
                                 text: "Your \(String(plan.year)) starts in \(AppCalendar.current.daysBetween(day, AppCalendar.current.yearRange(plan.year).lowerBound)) days. Use today to get ready.")
                        .selectionDisabled()
                }
            }
            prioritySection
            calendarSection
            ForEach(groups) { group in
                Section {
                    ForEach(group.actions) { action in
                        ActionRow(action: action).tag(action.id)
                    }
                    .onMove { source, destination in move(group, source, destination) }
                } header: {
                    HStack(spacing: 6) {
                        if let area = group.area { AreaDot(area: area) }
                        Text(group.title)
                        Spacer()
                        let c = CompletionStats.completion(group.actions.map(\.fact))
                        Text("\(c.done)/\(c.planned)").monospacedDigit()
                    }
                    .font(theme.font(.label))
                }
            }
            Section {
                InlineAddField(placeholder: "Add an action… try “Call the bank #bank 3pm 15m”", identifier: "today-add") { text in
                    PlanOps.addAction(fromShorthand: text, defaultDay: day, defaultArea: .being, plan: plan, context: context)
                }
                .selectionDisabled()
                if actions.isEmpty {
                    EmptyHint(symbol: "checkmark.circle", title: "Nothing planned yet",
                              message: "Add an action above, or drag a weekly priority onto a day in Execute → Week.")
                        .selectionDisabled()
                }
                if showsEndOfDayPrompt {
                    endOfDayCard.selectionDisabled()
                }
            }
        }
        .listStyle(.inset)
        .scrollContentBackground(.hidden)
        .onKeyPress(.space) {
            guard let id = selection, let action = actions.first(where: { $0.id == id }) else { return .ignored }
            coordinator.toggle(action)
            return .handled
        }
        .onKeyPress(.return) {
            guard let id = selection, let action = actions.first(where: { $0.id == id }) else { return .ignored }
            coordinator.edit(action)
            return .handled
        }
        .onDeleteCommand {
            guard let id = selection, let action = actions.first(where: { $0.id == id }) else { return }
            coordinator.trash(action)
        }
        .onChange(of: selection) {
            if let id = selection { coordinator.inspector = .action(id) }
        }
        .task(id: day) {
            RecurrenceService.materialize(plan: plan, from: day, through: day, context: context)
        }
        .accessibilityIdentifier("today-list")
    }

    // MARK: Header

    private var greeting: String {
        let custom = theme.spec.copy.greeting
        if !custom.isEmpty { return custom }
        let hour = AppCalendar.current.hourMinute(of: Date()).hour
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var streak: Int {
        let doneDays = Set(plan.liveActions.filter { $0.status == .done }.map(\.date))
        return CompletionStats.streak(daysWithCompletion: doneDays, today: day, calendar: AppCalendar.current)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: theme.space(3)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Text(greeting)
                    .font(theme.font(.label))
                    .textCase(theme.uppercaseLabels ? .uppercase : nil)
                    .tracking(1.2)
                    .foregroundStyle(theme.accent)
                HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
                    Text(Formatters.day(day))
                        .font(theme.font(.display))
                        .fixedSize(horizontal: false, vertical: true)
                    if !theme.spec.decorations.headerEmoji.isEmpty {
                        Text(theme.spec.decorations.headerEmoji).font(.system(size: 24)).accessibilityHidden(true)
                    }
                }
                .accessibilityAddTraits(.isHeader)
                if !plan.identityStatement.isEmpty {
                    Text(plan.identityStatement)
                        .font(theme.font(.callout).italic())
                        .foregroundStyle(theme.inkSecondary)
                        .lineLimit(1)
                        .help(plan.identityStatement)
                        .accessibilityLabel("Identity: \(plan.identityStatement)")
                }
            }
            Spacer()
            VStack(spacing: theme.space(0.5)) {
                ProgressRing(progress: completion.rate, lineWidth: 9, size: 76, label: "Today's completion")
                Text("\(completion.done) of \(completion.planned) done")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
            }
            VStack(spacing: 2) {
                Text("\(streak)")
                    .font(theme.font(.numeral(36)))
                    .foregroundStyle(theme.accent)
                    .monospacedDigit()
                Text("day streak")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(streak) day streak")
        }
        .padding(.vertical, theme.space(1))
    }

    // MARK: Priorities

    @ViewBuilder
    private var prioritySection: some View {
        Section {
            ForEach(priorities) { priority in
                PriorityRow(priority: priority)
                    .selectionDisabled()
            }
            if priorities.count > PlanOps.priorityCap {
                Label("More than five priorities this week. The planner works best with five or fewer.", systemImage: "exclamationmark.triangle")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.warning)
                    .selectionDisabled()
            }
            InlineAddField(placeholder: "Add a priority for this week… (#area works here too)", identifier: "today-add-priority") { text in
                let parsed = QuickAddParser.parse(text, reference: day, calendar: AppCalendar.current)
                PlanOps.addPriority(parsed.title.isEmpty ? text : parsed.title, area: parsed.area ?? .being, weekOf: day,
                                    plan: plan, context: context)
            }
            .selectionDisabled()
        } header: {
            Text("This week's priorities · \(Formatters.weekRange(AppCalendar.current.weekStart(of: day), calendar: AppCalendar.current))")
                .font(theme.font(.label))
        }
    }

    @ViewBuilder
    private var calendarSection: some View {
        let events = environment.calendar.events(on: day)
        if !events.isEmpty {
            Section("Calendar") {
                ForEach(events) { event in
                    HStack {
                        Image(systemName: "calendar").foregroundStyle(theme.inkSecondary).accessibilityHidden(true)
                        Text(event.title).font(theme.font(.body))
                        Spacer()
                        Text(event.isAllDay ? "All day" : "\(Formatters.time(event.start)) – \(Formatters.time(event.end))")
                            .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    }
                    .selectionDisabled()
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    // MARK: Groups

    private var groups: [ActionGroup] {
        let list = ordered
        if TodayGrouping(rawValue: grouping) == .time {
            let cal = AppCalendar.current
            func bucket(_ a: DailyAction) -> Int {
                guard let t = a.scheduledTime else { return 3 }
                let h = cal.hourMinute(of: t).hour
                return h < 12 ? 0 : (h < 17 ? 1 : 2)
            }
            let titles = ["Morning", "Afternoon", "Evening", "Anytime"]
            return (0..<4).compactMap { b in
                let items = list.filter { bucket($0) == b }.sorted(by: DailyAction.timeOrdering)
                return items.isEmpty ? nil : ActionGroup(id: titles[b], title: titles[b], area: nil, actions: items)
            }
        }
        return LifeArea.allCases.compactMap { area in
            let items = list.filter { $0.area == area }
            return items.isEmpty ? nil : ActionGroup(id: area.rawValue, title: area.fullName, area: area, actions: items)
        }
    }

    /// Reorders within one group while keeping every other action's relative order.
    private func move(_ group: ActionGroup, _ source: IndexSet, _ destination: Int) {
        var reordered = group.actions
        reordered.move(fromOffsets: source, toOffset: destination)
        let groupIDs = Set(group.actions.map(\.id))
        var queue = reordered[...]
        let merged = ordered.map { action -> DailyAction in
            guard groupIDs.contains(action.id), let next = queue.popFirst() else { return action }
            return next
        }
        for (index, action) in merged.enumerated() where action.sortOrder != index {
            action.sortOrder = index
            action.touch()
        }
        PlanOps.save(context)
    }

    // MARK: End of day

    private var showsEndOfDayPrompt: Bool {
        let hour = AppCalendar.current.hourMinute(of: Date()).hour
        let noteExists = (plan.dailyNotes ?? []).contains { $0.date == day }
        return hour >= endOfDayHour && !noteExists && day == AppCalendar.today
    }

    private var endOfDayCard: some View {
        HStack(spacing: theme.space(2)) {
            Image(systemName: "moon.stars").font(.title2).foregroundStyle(theme.accent).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("How did today go?").font(theme.font(.headline))
                Text("Two minutes: your wins, one lesson, and tomorrow's top action.")
                    .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
            }
            Spacer()
            Button("Close the day") { coordinator.isEndOfDayPresented = true }
                .buttonStyle(AccentButtonStyle())
        }
        .card()
    }
}

/// A weekly priority with its linked actions' progress.
struct PriorityRow: View {
    @Bindable var priority: WeeklyPriority
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    var body: some View {
        let progress = priority.linkedProgress
        HStack(spacing: theme.space(1)) {
            CheckButton(isOn: priority.isDone, title: priority.title, tint: theme.color(priority.area)) {
                PlanOps.setStatus(priority, priority.isDone ? .inProgress : .done, context: context)
                if priority.isDone { coordinator.celebrate() }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(priority.title)
                    .font(theme.font(.headline))
                    .strikethrough(priority.isDone, color: theme.inkSecondary)
                HStack(spacing: theme.space(1)) {
                    AreaBadge(area: priority.area)
                    if let goal = priority.linkedGoal {
                        Label(goal.title, systemImage: "target").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary).lineLimit(1)
                    }
                }
            }
            Spacer()
            if progress.total > 0 {
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(progress.done)/\(progress.total) actions").font(theme.font(.caption)).monospacedDigit()
                        .foregroundStyle(theme.inkSecondary)
                    ProgressBar(progress: Double(progress.done) / Double(progress.total), tint: theme.color(priority.area),
                                height: 4, label: "Linked actions done")
                        .frame(width: 90)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { coordinator.inspect(.priority(priority.id)) }
        .contextMenu {
            Button("Add an Action Today") {
                if let plan = coordinator.plan {
                    PlanOps.addAction(priority.title, area: priority.area, on: AppCalendar.today, plan: plan, context: context, priority: priority)
                }
            }
            Button("Show Details") { coordinator.inspect(.priority(priority.id)) }
            Divider()
            Button("Delete Priority", role: .destructive) {
                context.delete(priority)
                PlanOps.save(context)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Priority: \(priority.title), \(priority.area.displayName), \(progress.done) of \(progress.total) linked actions done")
        .accessibilityIdentifier("priority-\(priority.title)")
        .accessibilityAction(named: priority.isDone ? "Mark not done" : "Mark done") {
            PlanOps.setStatus(priority, priority.isDone ? .inProgress : .done, context: context)
        }
    }
}
