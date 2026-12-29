import SwiftData
import SwiftUI
import YearOSCore

/// One daily action: checkbox, title and details, with the full menu of
/// things you can do to it. Every gesture has a menu or keyboard equivalent.
struct ActionRow: View {
    @Bindable var action: DailyAction
    var showsDate: Bool = false
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
            CheckButton(isOn: action.isDone, title: action.title, tint: theme.color(action.area)) {
                coordinator.toggle(action)
            }
            .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + 5 }
            VStack(alignment: .leading, spacing: 3) {
                Text(action.title)
                    .font(theme.font(.body))
                    .strikethrough(action.isDone || action.status == .moved, color: theme.inkSecondary)
                    .foregroundStyle(action.status == .pending ? theme.ink : theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                meta
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAction(named: action.isDone ? "Mark not done" : "Mark done") { coordinator.toggle(action) }
        .accessibilityAction(named: "Move to tomorrow") { coordinator.moveToTomorrow(action) }
        .accessibilityAction(named: "Skip") { coordinator.skip(action) }
        .accessibilityAction(named: "Delete") { coordinator.trash(action) }
        .accessibilityIdentifier("action-\(action.title)")
        .contextMenu { ActionMenu(action: action) }
        .swipeActions(edge: .leading) {
            Button { coordinator.toggle(action) } label: {
                Label(action.isDone ? "Undo" : "Done", systemImage: "checkmark")
            }
            .tint(theme.positive)
        }
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) { coordinator.trash(action) } label: { Label("Delete", systemImage: "trash") }
            Button { coordinator.moveToTomorrow(action) } label: { Label("Tomorrow", systemImage: "arrow.turn.down.right") }
                .tint(theme.accent)
            Button { coordinator.skip(action) } label: { Label("Skip", systemImage: "forward") }
        }
    }

    private var meta: some View {
        HStack(spacing: theme.space(1)) {
            AreaBadge(area: action.area)
            if showsDate {
                Text(Formatters.shortDay(action.date)).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            if let time = action.scheduledTime {
                Label(Formatters.time(time), systemImage: "clock").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            if let minutes = action.estimatedMinutes {
                Text(Formatters.minutes(minutes)).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            if action.isRecurring {
                Image(systemName: "repeat").themeFont(.helper).foregroundStyle(theme.inkSecondary)
                    .accessibilityLabel("Repeats")
            }
            if let priority = action.linkedPriority {
                Label(priority.title, systemImage: "flag").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary).lineLimit(1)
            }
            if action.status == .skipped || action.status == .moved {
                Text(action.status.displayName).font(theme.font(.caption)).foregroundStyle(theme.warning)
            }
            if action.calendarEventID != nil {
                Image(systemName: "calendar.badge.checkmark").themeFont(.helper).foregroundStyle(theme.inkSecondary)
                    .accessibilityLabel("On your calendar")
            }
        }
    }

    private var accessibilityText: String {
        var parts = [action.title, action.status.displayName, action.area.displayName]
        if let time = action.scheduledTime { parts.append("at \(Formatters.time(time))") }
        if let minutes = action.estimatedMinutes { parts.append(Formatters.minutes(minutes)) }
        if action.isRecurring { parts.append("repeats") }
        return parts.joined(separator: ", ")
    }
}

/// The right-click menu for an action (also used by the week and day views).
struct ActionMenu: View {
    var action: DailyAction
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context

    var body: some View {
        Button(action.isDone ? "Mark Not Done" : "Mark Done") { coordinator.toggle(action) }
        Button("Edit…") { coordinator.edit(action) }
        Button("Show Details") { coordinator.inspect(.action(action.id)) }
        Divider()
        Button("Move to Tomorrow") { coordinator.moveToTomorrow(action) }
        Menu("Move to") {
            ForEach(1..<8, id: \.self) { offset in
                let day = AppCalendar.current.addingDays(offset, to: action.date)
                Button(Formatters.shortDay(day)) {
                    if let plan = coordinator.plan {
                        PlanOps.reschedule(action, to: day, plan: plan, context: context)
                    }
                }
            }
        }
        Button("Skip") { coordinator.skip(action) }
        Menu("Life Area") {
            ForEach(LifeArea.allCases) { area in
                Button(area.displayName) {
                    action.area = area
                    action.touch()
                    PlanOps.save(context)
                }
            }
        }
        if environment.calendar.isActive, action.scheduledTime != nil, action.calendarEventID == nil {
            Button("Add to Calendar") {
                if environment.calendar.createEvent(for: action) {
                    PlanOps.save(context)
                    coordinator.showToast("Added to your calendar.")
                }
            }
        }
        if action.isRecurringTemplate, let plan = coordinator.plan {
            Button("Stop Repeating After Today") {
                RecurrenceService.endSeries(action, after: AppCalendar.current.addingDays(1, to: AppCalendar.today), plan: plan, context: context)
            }
        }
        Divider()
        Button("Delete", role: .destructive) { coordinator.trash(action) }
    }
}
