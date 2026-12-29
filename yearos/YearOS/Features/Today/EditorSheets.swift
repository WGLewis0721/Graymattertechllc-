import SwiftData
import SwiftUI
import YearOSCore

/// The end-of-day check-in. Saved as a daily note on this week's review.
struct EndOfDayReviewSheet: View {
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var wins = ""
    @State private var lesson = ""
    @State private var tomorrow = ""

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: Formatters.day(AppCalendar.today), title: "Close the day",
                           subtitle: "Saved to this week's review.")
            labeled("Wins") { EditorialTextField(label: "Wins", text: $wins, placeholder: "What went right?", minLines: 3) }
            labeled("One lesson") { EditorialTextField(label: "One lesson", text: $lesson, placeholder: "What would you do differently?", minLines: 2) }
            labeled("Tomorrow's top action") {
                TextField("Tomorrow's top action", text: $tomorrow, prompt: Text("The one thing that makes tomorrow a win"))
                    .textFieldStyle(.roundedBorder)
            }
            HStack {
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save") {
                    PlanOps.saveDailyNote(day: AppCalendar.today, wins: wins, lesson: lesson, tomorrowTop: tomorrow,
                                          plan: plan, context: context)
                    coordinator.showToast(tomorrow.isEmpty ? "Day closed." : "Day closed. Tomorrow's top action is set.")
                    dismiss()
                }
                .buttonStyle(AccentButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(theme.space(3))
        .frame(width: 520)
        .onAppear {
            if let note = (plan.dailyNotes ?? []).first(where: { $0.date == AppCalendar.today }) {
                wins = note.wins
                lesson = note.lesson
                tomorrow = note.tomorrowTopAction
            }
        }
    }

    private func labeled<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: theme.space(0.5)) {
            GroupLabel(text: title)
            content()
        }
    }
}

/// Create or edit a daily action, including repeat rules.
struct ActionEditorSheet: View {
    var plan: YearPlan
    var request: ActionEditorRequest
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(AppEnvironment.self) private var environment

    @State private var title = ""
    @State private var detail = ""
    @State private var day = Date()
    @State private var area: LifeArea = .being
    @State private var hasTime = false
    @State private var time = Date()
    @State private var minutes = 0
    @State private var priorityID: UUID?
    @State private var goalID: UUID?
    @State private var repeatChoice = "none"
    @State private var weekdays: Set<Int> = []
    @State private var addToCalendar = false
    @State private var loaded = false

    private var existing: DailyAction? {
        request.actionID.flatMap { id in (plan.actions ?? []).first { $0.id == id } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            Text(existing == nil ? "New action" : "Edit action").font(theme.font(.title))
            Form {
                TextField("Title", text: $title).accessibilityIdentifier("action-editor-title")
                TextField("Notes", text: $detail, axis: .vertical).lineLimit(2...5)
                DatePicker("Day", selection: $day, displayedComponents: .date)
                AreaPicker(area: $area)
                Toggle("Scheduled time", isOn: $hasTime)
                if hasTime {
                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                }
                Stepper(value: $minutes, in: 0...600, step: 5) {
                    Text(minutes == 0 ? "Estimated time: none" : "Estimated time: \(Formatters.minutes(minutes))")
                }
                Picker("Weekly priority", selection: $priorityID) {
                    Text("None").tag(UUID?.none)
                    ForEach(PlanOps.priorities(weekOf: day, in: plan)) { p in
                        Text(p.title).tag(Optional(p.id))
                    }
                }
                Picker("Goal", selection: $goalID) {
                    Text("None").tag(UUID?.none)
                    ForEach(plan.allGoals) { g in
                        Text("\(g.periodLabel) · \(g.title)").tag(Optional(g.id))
                    }
                }
                Picker("Repeat", selection: $repeatChoice) {
                    Text("Never").tag("none")
                    Text("Every day").tag("daily")
                    Text("Every week on…").tag("weekly")
                }
                if repeatChoice == "weekly" {
                    HStack {
                        ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { wd in
                            Toggle(String(PlanCalendar.calendarWeekdayNames[wd - 1].prefix(3)), isOn: Binding(
                                get: { weekdays.contains(wd) },
                                set: { if $0 { weekdays.insert(wd) } else { weekdays.remove(wd) } }
                            ))
                            .toggleStyle(.button)
                        }
                    }
                }
                if environment.calendar.isActive && hasTime && existing?.calendarEventID == nil {
                    Toggle("Add to my calendar", isOn: $addToCalendar)
                }
            }
            .formStyle(.grouped)
            HStack {
                if let existing {
                    Button("Delete", role: .destructive) {
                        existing.deletedAt = .nowMillis
                        PlanOps.save(context)
                        dismiss()
                    }
                }
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(existing == nil ? "Add" : "Save") { save() }
                    .buttonStyle(AccentButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("action-editor-save")
            }
        }
        .padding(theme.space(3))
        .frame(width: 560, height: 640)
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        day = request.day
        if let a = existing {
            title = a.title
            detail = a.detail
            day = a.date
            area = a.area
            hasTime = a.scheduledTime != nil
            time = a.scheduledTime ?? Date()
            minutes = a.estimatedMinutes ?? 0
            priorityID = a.linkedPriority?.id
            goalID = a.linkedGoal?.id
            if let rule = a.recurrence {
                repeatChoice = rule.frequency.rawValue
                weekdays = Set(rule.weekdays)
            }
        } else if let pid = request.priorityID, let p = (plan.priorities ?? []).first(where: { $0.id == pid }) {
            title = p.title
            area = p.area
            priorityID = p.id
            goalID = p.linkedGoal?.id
        }
    }

    private func save() {
        let cal = AppCalendar.current
        let rule: RecurrenceRule? = switch repeatChoice {
        case "daily": .daily
        case "weekly": .weekly(Array(weekdays))
        default: nil
        }
        let priority = priorityID.flatMap { id in (plan.priorities ?? []).first { $0.id == id } }
        let goal = goalID.flatMap { id in (plan.goals ?? []).first { $0.id == id } }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let action: DailyAction
        if let a = existing {
            a.title = trimmed
            a.detail = detail
            if a.date != cal.startOfDay(day) { PlanOps.reschedule(a, to: day, plan: plan, context: context) }
            a.area = area
            a.scheduledTime = hasTime ? cal.combine(day: day, time: time) : nil
            a.estimatedMinutes = minutes == 0 ? nil : minutes
            a.linkedPriority = priority
            a.linkedGoal = goal
            if a.seriesID == nil { a.recurrence = rule }
            a.touch()
            action = a
        } else {
            action = PlanOps.addAction(trimmed, area: area, on: day, plan: plan, context: context, priority: priority, goal: goal,
                                       minutes: minutes == 0 ? nil : minutes, time: hasTime ? time : nil,
                                       recurrence: rule, detail: detail)
        }
        if addToCalendar { environment.calendar.createEvent(for: action) }
        PlanOps.save(context)
        dismiss()
    }
}

/// Create a goal at any horizon.
struct GoalEditorSheet: View {
    var plan: YearPlan
    var request: GoalEditorRequest
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var title = ""
    @State private var area: LifeArea = .business
    @State private var horizon: GoalHorizon = .annual
    @State private var quarter = 1
    @State private var month = 1
    @State private var parentID: UUID?
    @State private var metric = ""
    @State private var target: Double?
    @State private var unit = ""
    @State private var isHeadline = false

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            Text("New goal").font(theme.font(.title))
            Form {
                TextField("Goal", text: $title, prompt: Text("Save $10,000 for an emergency fund"))
                    .accessibilityIdentifier("goal-editor-title")
                AreaPicker(area: $area)
                Picker("Horizon", selection: $horizon) {
                    ForEach(GoalHorizon.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                .pickerStyle(.segmented)
                if horizon == .quarterly {
                    Picker("Quarter", selection: $quarter) { ForEach(1...4, id: \.self) { Text("Q\($0)").tag($0) } }
                }
                if horizon == .monthly {
                    MonthPicker(label: "Month", month: $month)
                }
                if horizon != .annual {
                    Picker("Part of", selection: $parentID) {
                        Text("No parent goal").tag(UUID?.none)
                        ForEach(plan.allGoals.filter { $0.horizon == (horizon == .monthly ? .quarterly : .annual) }) { g in
                            Text("\(g.periodLabel) · \(g.title)").tag(Optional(g.id))
                        }
                    }
                }
                if horizon == .annual {
                    Toggle("One of my five biggest accomplishments", isOn: $isHeadline)
                }
                TextField("Metric", text: $metric, prompt: Text("Saved, books read, clients…"))
                HStack {
                    Text("Target")
                    OptionalNumberField(label: "Target", value: $target, width: 120)
                    TextField("Unit", text: $unit, prompt: Text("$, books, miles"))
                }
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Add Goal") { save() }
                    .buttonStyle(AccentButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("goal-editor-save")
            }
        }
        .padding(theme.space(3))
        .frame(width: 540, height: 600)
        .onAppear {
            area = request.area
            horizon = request.horizon
            quarter = request.quarter ?? 1
            month = PlanCalendar.months(inQuarter: quarter)[0]
            parentID = request.parentID
        }
    }

    private func save() {
        let parent = parentID.flatMap { id in (plan.goals ?? []).first { $0.id == id } }
        let goal = PlanOps.addGoal(title.trimmingCharacters(in: .whitespacesAndNewlines), area: area, horizon: horizon, plan: plan,
                                   context: context, parent: parent,
                                   quarter: horizon == .quarterly ? quarter : nil, month: horizon == .monthly ? month : nil)
        goal.targetMetric = metric
        goal.targetValue = target
        goal.unit = unit
        goal.isHeadline = isHeadline
        PlanOps.save(context)
        coordinator.inspect(.goal(goal.id))
        dismiss()
    }
}
