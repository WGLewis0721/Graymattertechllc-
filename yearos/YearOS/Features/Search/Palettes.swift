import SwiftData
import SwiftUI
import YearOSCore

/// ⌘K: add an action, priority, objective or goal in one line.
struct QuickAddPalette: View {
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var text = ""
    @State private var kind: QuickAddKind = .action
    @FocusState private var focused: Bool

    private var parsed: QuickAddResult {
        QuickAddParser.parse(text, reference: AppCalendar.today, calendar: AppCalendar.current)
    }

    private var effectiveKind: QuickAddKind { parsed.kind ?? kind }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            HStack(spacing: theme.space(1)) {
                Image(systemName: effectiveKind.symbol).themeFont(.sectionTitle).foregroundStyle(theme.accent).accessibilityHidden(true)
                TextField("Quick add", text: $text, prompt: Text("Run 3 miles #body tomorrow 7am 30m"))
                    .textFieldStyle(.plain)
                    .font(theme.font(.title))
                    .focused($focused)
                    .onSubmit(add)
                    .accessibilityIdentifier("quick-add-field")
            }
            Picker("Add as", selection: $kind) {
                ForEach(QuickAddKind.allCases) { Text($0.displayName).tag($0) }
            }
            .pickerStyle(.segmented)
            preview
            Text("Shorthand: #body #business #brain #bank #being · today, tomorrow or a weekday · 7am or 19:30 · 30m or 1h · start with goal:, objective: or priority: to switch type.")
                .font(theme.font(.caption))
                .foregroundStyle(theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Add") { add() }
                    .buttonStyle(AccentButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .disabled(parsed.title.isEmpty)
            }
        }
        .padding(theme.space(3))
        .frame(width: 600)
        .onAppear { focused = true }
    }

    private var preview: some View {
        let p = parsed
        return HStack(spacing: theme.space(1.5)) {
            Text(p.title.isEmpty ? "Type something to add" : p.title).font(theme.font(.headline))
            if let area = p.area { AreaBadge(area: area) }
            if let day = p.day { Label(Formatters.shortDay(day), systemImage: "calendar").font(theme.font(.caption)) }
            if let h = p.hour { Label(String(format: "%02d:%02d", h, p.minute ?? 0), systemImage: "clock").font(theme.font(.caption)) }
            if let m = p.minutes { Text(Formatters.minutes(m)).font(theme.font(.caption)) }
        }
        .foregroundStyle(theme.inkSecondary)
        .card(padding: theme.space(1.25))
    }

    private func add() {
        let p = parsed
        guard !p.title.isEmpty else { return }
        let area = p.area ?? .being
        let day = p.day ?? AppCalendar.today
        switch effectiveKind {
        case .action:
            let body = text.replacingOccurrences(of: "action:", with: "")
            PlanOps.addAction(fromShorthand: body, defaultDay: AppCalendar.today, defaultArea: .being, plan: plan, context: context)
            coordinator.showToast("Added to \(Formatters.shortDay(day)).")
        case .priority:
            PlanOps.addPriority(p.title, area: area, weekOf: day, plan: plan, context: context)
            coordinator.showToast("Priority added for the week of \(Formatters.monthDay(AppCalendar.current.weekStart(of: day))).")
        case .objective:
            let month = AppCalendar.current.month(of: day)
            PlanOps.addObjective(p.title, month: month, plan: plan, context: context, area: p.area)
            coordinator.showToast("Objective added to \(PlanCalendar.monthName(month)).")
        case .goal:
            let goal = PlanOps.addGoal(p.title, area: area, horizon: .annual, plan: plan, context: context)
            coordinator.showToast("Goal added to \(area.displayName).")
            coordinator.inspect(.goal(goal.id))
        }
        dismiss()
    }
}

/// ⌘F: search goals, objectives, priorities, actions, reviews and answers.
struct SearchPalette: View {
    var plan: YearPlan
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var query = ""
    @State private var index: SearchIndex?
    @State private var selection: UUID?
    @FocusState private var focused: Bool

    private var groups: [SearchResultGroup] {
        index?.groupedSearch(query) ?? []
    }

    private var flatHits: [SearchHit] { groups.flatMap(\.hits) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: theme.space(1)) {
                Image(systemName: "magnifyingglass").foregroundStyle(theme.inkSecondary).accessibilityHidden(true)
                TextField("Search", text: $query, prompt: Text("Search goals, objectives, priorities, actions, reviews…"))
                    .textFieldStyle(.plain)
                    .font(theme.font(.title))
                    .focused($focused)
                    .onSubmit(openSelection)
                    .accessibilityIdentifier("search-field")
            }
            .padding(theme.space(2))
            Divider()
            List(selection: $selection) {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text("Start typing. Results are grouped by type; press Return to jump to the selected one.")
                        .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                        .selectionDisabled()
                } else if groups.isEmpty {
                    Text("No matches for “\(query)”.").font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                        .selectionDisabled()
                }
                ForEach(groups) { group in
                    Section {
                        ForEach(group.hits) { hit in
                            HStack(spacing: theme.space(1)) {
                                Image(systemName: hit.document.kind.symbol).foregroundStyle(theme.accent).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(hit.document.title).lineLimit(1)
                                    if let date = hit.document.date {
                                        Text(Formatters.shortDay(date)).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                                    }
                                }
                                Spacer()
                                if let area = hit.document.area { AreaBadge(area: area, showsName: false) }
                            }
                            .tag(hit.id)
                            .accessibilityElement(children: .combine)
                        }
                    } header: {
                        Text(group.kind.groupTitle)
                    }
                }
            }
            .listStyle(.inset)
            .frame(minHeight: 320)
            .onKeyPress(.return) {
                openSelection()
                return .handled
            }
            HStack {
                Text("\(index?.count ?? 0) items indexed").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            .padding(theme.space(1.5))
        }
        .frame(width: 640, height: 520)
        .onAppear {
            index = SearchService.index(for: plan)
            focused = true
        }
        .onChange(of: query) { selection = flatHits.first?.id }
    }

    private func openSelection() {
        guard let hit = flatHits.first(where: { $0.id == selection }) ?? flatHits.first else { return }
        coordinator.open(hit)
        dismiss()
    }
}
