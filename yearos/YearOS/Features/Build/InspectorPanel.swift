import Charts
import SwiftData
import SwiftUI
import YearOSCore

/// The right-hand inspector: details for whatever is selected.
struct InspectorPanel: View {
    var plan: YearPlan
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                QuietLabel(text: "Details")
                Spacer()
                Button("Close") { coordinator.isInspectorPresented = false }
                    .buttonStyle(QuietButtonStyle())
                    .keyboardShortcut(.escape, modifiers: [])
                    .accessibilityIdentifier("inspector-close")
            }
            .padding(.horizontal, theme.space(2))
            .frame(height: 52)
            .hairlineBelow()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(theme.surface)
    }

    @ViewBuilder
    private var content: some View {
        Group {
            switch coordinator.inspector {
            case .goal(let id):
                if let goal = (plan.goals ?? []).first(where: { $0.id == id }) { GoalInspector(goal: goal, plan: plan) } else { empty }
            case .action(let id):
                if let action = (plan.actions ?? []).first(where: { $0.id == id }) { ActionInspector(action: action, plan: plan) } else { empty }
            case .objective(let id):
                if let objective = (plan.objectives ?? []).first(where: { $0.id == id }) { ObjectiveInspector(objective: objective, plan: plan) } else { empty }
            case .priority(let id):
                if let priority = (plan.priorities ?? []).first(where: { $0.id == id }) { PriorityInspector(priority: priority, plan: plan) } else { empty }
            case nil:
                empty
            }
        }
    }

    private var empty: some View {
        EmptyHint(title: "Nothing selected", message: "Select a goal, objective, priority or action to see and edit its details.")
            .padding(theme.space(2))
    }
}

private struct InspectorSection<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            GroupLabel(text: title)
            content
        }
        .padding(.bottom, theme.space(1))
    }
}

struct GoalInspector: View {
    @Bindable var goal: Goal
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var newValue: Double = 0
    @State private var newNote = ""
    @State private var confirmDelete = false
    @State private var showsTable = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(2)) {
                HStack {
                    AreaBadge(area: goal.area)
                    Text(goal.periodLabel).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    if goal.isHeadline { Label("Headline", systemImage: "star.fill").font(theme.font(.caption)).foregroundStyle(theme.accent) }
                    Spacer()
                }
                TextField("Goal", text: $goal.title, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(theme.font(.title))
                    .onChange(of: goal.title) { goal.touch() }
                    .accessibilityIdentifier("goal-inspector-title")
                ProgressBar(progress: goal.progress, tint: theme.color(goal.area), height: 8, label: "Goal progress")
                Text("\(Formatters.percent(goal.progress)) complete").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)

                InspectorSection(title: "Details") {
                    Form {
                        AreaPicker(area: $goal.area)
                        Picker("Status", selection: $goal.status) {
                            ForEach(GoalStatus.allCases, id: \.self) { Text($0.displayName).tag($0) }
                        }
                        if goal.horizon != .annual {
                            Picker("Quarter", selection: Binding(get: { goal.quarter ?? 1 }, set: { goal.quarter = $0 })) {
                                ForEach(1...4, id: \.self) { Text("Q\($0)").tag($0) }
                            }
                        }
                        if goal.horizon == .monthly {
                            MonthPicker(label: "Month", month: Binding(get: { goal.month ?? 1 }, set: { goal.month = $0 }))
                        }
                        if goal.horizon == .annual {
                            Toggle("Five biggest accomplishments", isOn: $goal.isHeadline)
                        }
                        TextField("Metric", text: $goal.targetMetric)
                        HStack {
                            Text("Target")
                            Spacer()
                            OptionalNumberField(label: "Target value", value: $goal.targetValue)
                            TextField("Unit", text: $goal.unit).frame(width: 70)
                        }
                        HStack {
                            Text("Current")
                            Spacer()
                            NumberField(label: "Current value", value: $goal.currentValue)
                        }
                        DatePicker("Deadline", selection: Binding(
                            get: { goal.deadline ?? AppCalendar.current.date(year: plan.year, month: 12, day: 31) },
                            set: { goal.deadline = $0 }
                        ), displayedComponents: .date)
                        TextField("Description", text: $goal.detail, axis: .vertical).lineLimit(2...6)
                        TextField("Notes", text: $goal.notes, axis: .vertical).lineLimit(2...8)
                    }
                    .formStyle(.grouped)
                    .onChange(of: goal.statusRaw) { goal.touch() }
                }

                InspectorSection(title: "Log progress") {
                    HStack {
                        NumberField(label: "New value", value: $newValue)
                        TextField("Note", text: $newNote)
                        Button("Log") {
                            PlanOps.logProgress(goal, value: newValue, note: newNote, context: context)
                            newNote = ""
                        }
                        .buttonStyle(QuietButtonStyle())
                    }
                    let history = goal.sortedProgress
                    if history.count > 1 {
                        Chart(history) { entry in
                            LineMark(x: .value("Date", entry.recordedAt), y: .value("Value", entry.value))
                                .foregroundStyle(theme.color(goal.area))
                            PointMark(x: .value("Date", entry.recordedAt), y: .value("Value", entry.value))
                                .foregroundStyle(theme.color(goal.area))
                        }
                        .frame(height: 120)
                        .accessibilityLabel("Progress history chart for \(goal.title)")
                    }
                    if !history.isEmpty {
                        DisclosureGroup("History (\(history.count))", isExpanded: $showsTable) {
                            ForEach(history.reversed()) { entry in
                                HStack {
                                    Text(Formatters.monthDay(entry.recordedAt))
                                    Text(Formatters.metric(entry.value, unit: goal.unit)).monospacedDigit()
                                    Text(entry.note).foregroundStyle(theme.inkSecondary)
                                    Spacer()
                                }
                                .font(theme.font(.caption))
                            }
                        }
                    }
                }

                if goal.horizon != .monthly {
                    InspectorSection(title: goal.horizon == .annual ? "Quarterly goals" : "Monthly goals") {
                        ForEach(goal.sortedChildren) { child in
                            Button {
                                coordinator.inspect(.goal(child.id))
                            } label: {
                                HStack {
                                    Text(child.periodLabel).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary).frame(width: 64, alignment: .leading)
                                    Text(child.title).lineLimit(2)
                                    Spacer()
                                    Text(Formatters.percent(child.progress)).font(theme.font(.caption)).monospacedDigit()
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        Button {
                            coordinator.newGoal(horizon: goal.horizon == .annual ? .quarterly : .monthly, area: goal.area,
                                                quarter: goal.quarter, parentID: goal.id)
                        } label: {
                            Label(goal.horizon == .annual ? "Add a quarterly goal" : "Add a monthly goal", systemImage: "plus")
                        }
                        .buttonStyle(QuietButtonStyle())
                    }
                }

                InspectorSection(title: "Linked priorities and actions") {
                    let priorities = (goal.priorities ?? []).sorted { $0.weekStartDate > $1.weekStartDate }
                    let actions = (goal.actions ?? []).filter { $0.deletedAt == nil }.sorted { $0.date > $1.date }
                    let objectives = goal.objectives ?? []
                    if priorities.isEmpty && actions.isEmpty && objectives.isEmpty {
                        Text("Nothing linked yet. Link priorities and actions to this goal when you create them.")
                            .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    }
                    ForEach(objectives) { o in
                        Label(o.title, systemImage: "calendar").font(theme.font(.callout))
                    }
                    ForEach(priorities.prefix(10)) { p in
                        Label("\(Formatters.monthDay(p.weekStartDate)) · \(p.title)", systemImage: "flag").font(theme.font(.callout))
                    }
                    let done = actions.filter(\.isDone).count
                    if !actions.isEmpty {
                        Text("\(done) of \(actions.count) linked actions done").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    }
                    ForEach(actions.prefix(12)) { a in
                        Label("\(Formatters.monthDay(a.date)) · \(a.title)", systemImage: a.isDone ? "checkmark.square.fill" : "square")
                            .font(theme.font(.callout))
                    }
                }

                Button("Delete Goal…", role: .destructive) { confirmDelete = true }
                    .confirmationDialog("Delete “\(goal.title)”?", isPresented: $confirmDelete) {
                        Button("Delete", role: .destructive) {
                            coordinator.inspector = nil
                            PlanOps.delete(goal, context: context)
                        }
                    } message: {
                        let n = PlanOps.descendantCount(goal)
                        Text(n == 0 ? "Linked objectives, priorities and actions are kept." : "This also deletes \(n) goal\(n == 1 ? "" : "s") nested under it. Linked objectives, priorities and actions are kept.")
                    }
            }
            .padding(theme.space(2))
        }
        .onAppear { newValue = goal.currentValue }
    }
}

struct ActionInspector: View {
    @Bindable var action: DailyAction
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(2)) {
                HStack {
                    CheckButton(isOn: action.isDone, title: action.title, tint: theme.color(action.area)) { coordinator.toggle(action) }
                    TextField("Action", text: $action.title, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(theme.font(.title))
                        .onChange(of: action.title) { action.touch() }
                }
                Form {
                    AreaPicker(area: $action.area)
                    Picker("Status", selection: $action.status) {
                        ForEach(ActionStatus.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    LabeledContent("Day", value: Formatters.day(action.date))
                    if let time = action.scheduledTime { LabeledContent("Time", value: Formatters.time(time)) }
                    if let minutes = action.estimatedMinutes { LabeledContent("Estimate", value: Formatters.minutes(minutes)) }
                    if let rule = action.recurrence { LabeledContent("Repeats", value: rule.summary) }
                    if action.seriesID != nil { LabeledContent("Repeats", value: "Part of a repeating series") }
                    if let completed = action.completedAt { LabeledContent("Completed", value: completed.formatted(date: .abbreviated, time: .shortened)) }
                    TextField("Notes", text: $action.detail, axis: .vertical).lineLimit(3...8)
                }
                .formStyle(.grouped)
                HStack {
                    Button("Edit…") { coordinator.edit(action) }.buttonStyle(QuietButtonStyle())
                    Button("Move to Tomorrow") { coordinator.moveToTomorrow(action) }.buttonStyle(QuietButtonStyle())
                    Spacer()
                    Button("Delete", role: .destructive) { coordinator.trash(action) }
                }
            }
            .padding(theme.space(2))
        }
    }
}

struct ObjectiveInspector: View {
    @Bindable var objective: Objective
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(2)) {
                TextField("Objective", text: $objective.title, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(theme.font(.title))
                    .onChange(of: objective.title) { objective.touch() }
                Form {
                    MonthPicker(label: "Month", month: $objective.month)
                    Picker("Life area", selection: Binding(get: { objective.area }, set: { objective.area = $0 })) {
                        Text("Any area").tag(LifeArea?.none)
                        ForEach(LifeArea.allCases) { Text($0.displayName).tag(Optional($0)) }
                    }
                    Picker("Status", selection: $objective.status) {
                        ForEach(GoalStatus.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Picker("Goal", selection: Binding(get: { objective.goal?.id }, set: { id in
                        objective.goal = id.flatMap { gid in (plan.goals ?? []).first { $0.id == gid } }
                    })) {
                        Text("None").tag(UUID?.none)
                        ForEach(plan.allGoals) { g in Text("\(g.periodLabel) · \(g.title)").tag(Optional(g.id)) }
                    }
                    TextField("Notes", text: $objective.detail, axis: .vertical).lineLimit(3...8)
                }
                .formStyle(.grouped)
                Button("Delete Objective", role: .destructive) {
                    coordinator.inspector = nil
                    context.delete(objective)
                    PlanOps.save(context)
                }
            }
            .padding(theme.space(2))
        }
    }
}

struct PriorityInspector: View {
    @Bindable var priority: WeeklyPriority
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(2)) {
                TextField("Priority", text: $priority.title, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(theme.font(.title))
                    .onChange(of: priority.title) { priority.touch() }
                Text("Week of \(Formatters.weekRange(priority.weekStartDate, calendar: AppCalendar.current))")
                    .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                Form {
                    AreaPicker(area: $priority.area)
                    Picker("Status", selection: $priority.status) {
                        ForEach(GoalStatus.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Picker("Goal", selection: Binding(get: { priority.linkedGoal?.id }, set: { id in
                        priority.linkedGoal = id.flatMap { gid in (plan.goals ?? []).first { $0.id == gid } }
                        priority.touch()
                        PlanOps.save(context)
                    })) {
                        Text("None").tag(UUID?.none)
                        ForEach(plan.allGoals) { g in Text("\(g.periodLabel) · \(g.title)").tag(Optional(g.id)) }
                    }
                    .accessibilityIdentifier("priority-goal-picker")
                    TextField("Notes", text: $priority.detail, axis: .vertical).lineLimit(3...8)
                }
                .formStyle(.grouped)
                let progress = priority.linkedProgress
                Text("\(progress.done) of \(progress.total) linked actions done").font(theme.font(.callout))
                Button("Add an Action Today from This") {
                    PlanOps.addAction(priority.title, area: priority.area, on: AppCalendar.today, plan: plan, context: context, priority: priority)
                }
                .buttonStyle(QuietButtonStyle())
                Button("Delete Priority", role: .destructive) {
                    coordinator.inspector = nil
                    context.delete(priority)
                    PlanOps.save(context)
                }
            }
            .padding(theme.space(2))
        }
    }
}
