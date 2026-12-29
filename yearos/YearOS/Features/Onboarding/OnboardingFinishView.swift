import SwiftData
import SwiftUI
import YearOSCore

/// "Your 2027 Operating System is ready." The generated plan as an editable
/// preview: keep, edit or drop each item, optionally redraft with AI, then enter.
struct OnboardingFinishView: View {
    @Bindable var plan: YearPlan
    var answers: OnboardingAnswers
    var onBack: () -> Void
    var onEnter: () -> Void

    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var draft = PlanDraft()
    @State private var excluded: Set<UUID> = []
    @State private var generatedFrom: OnboardingAnswers?
    @State private var aiRunner = AIRunner()
    @State private var usedAI = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.space(3)) {
                    SectionHeading(eyebrow: "Done", title: "Your \(String(plan.year)) Operating System is ready.",
                                   subtitle: "Here's the structure built from your answers. Uncheck anything you don't want and edit any title. Everything stays editable later.")
                        .accessibilityIdentifier("onboarding-ready")
                    summary
                    aiBox
                    goalSection("Five biggest accomplishments", $draft.headlineGoals)
                    goalSection("Area goals", $draft.areaGoals)
                    goalSection("Quarterly goals", $draft.quarterlyGoals, showsQuarter: true)
                    objectivesSection
                    prioritySection
                    actionsSection
                    budgetSection
                }
                .padding(theme.space(6))
                .frame(maxWidth: 960, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            Divider()
            HStack {
                Button("Back", action: onBack).buttonStyle(QuietButtonStyle())
                Spacer()
                Button("Enter my operating system") { enter() }
                    .buttonStyle(AccentButtonStyle())
                    .keyboardShortcut(.return, modifiers: [.command])
                    .accessibilityIdentifier("onboarding-enter")
            }
            .padding(theme.space(2))
            .background(theme.surface.opacity(0.9))
        }
        .onAppear(perform: generateIfNeeded)
        .aiRunner(aiRunner, ai: environment.ai)
    }

    // MARK: Pieces

    private var summary: some View {
        let kept = filteredDraft()
        return HStack(spacing: theme.space(4)) {
            BigNumber(value: "\(kept.headlineGoals.count + kept.areaGoals.count)", caption: "Annual goals", size: 36)
            BigNumber(value: "\(kept.quarterlyGoals.count)", caption: "Quarterly goals", size: 36)
            BigNumber(value: "\(kept.monthlyObjectives.count)", caption: "Monthly objectives", size: 36)
            BigNumber(value: "\(kept.weeklyPriorities.count)", caption: "First-week priorities", size: 36)
            BigNumber(value: "\(kept.budgetItems.count)", caption: "Budget lines", size: 36)
        }
        .card()
    }

    @ViewBuilder
    private var aiBox: some View {
        if environment.ai.isAvailable {
            HStack(alignment: .top, spacing: theme.space(2)) {
                Image(systemName: "sparkles").themeFont(.sectionTitle).foregroundStyle(theme.accent).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    Text(usedAI ? "Drafted with AI. Review it below." : "Want a smarter first draft?").font(theme.font(.headline))
                    Text("AI can write specific quarterly goals, monthly objectives and first-week priorities from your answers. You'll see exactly what's sent first, and you can edit or drop every item.")
                        .font(theme.font(.callout))
                        .foregroundStyle(theme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        AIButton(title: usedAI ? "Redraft with AI" : "Draft with AI", isWorking: aiRunner.isWorking) { draftWithAI() }
                        if usedAI {
                            Button("Use the template instead") { regenerate() }.buttonStyle(QuietButtonStyle())
                        }
                    }
                }
            }
            .card()
        }
    }

    private func goalSection(_ title: String, _ goals: Binding<[GoalDraft]>, showsQuarter: Bool = false) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: theme.space(0.75)) {
                if goals.wrappedValue.isEmpty {
                    Text("Nothing here yet. You can add these later.").font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                }
                ForEach(goals) { $goal in
                    DraftRow(id: goal.id, title: $goal.title, area: goal.area,
                             badge: showsQuarter ? "Q\(goal.quarter ?? 1)" : nil, excluded: $excluded)
                }
            }
            .padding(.top, theme.space(1))
        } label: {
            GroupLabel(text: title, trailing: "\(goals.wrappedValue.filter { !excluded.contains($0.id) }.count) kept")
        }
        .card()
    }

    private var objectivesSection: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                ForEach(1...12, id: \.self) { month in
                    let indices = draft.monthlyObjectives.indices.filter { draft.monthlyObjectives[$0].month == month }
                    if !indices.isEmpty {
                        Text(PlanCalendar.monthName(month)).font(theme.font(.headline)).padding(.top, theme.space(0.5))
                        ForEach(indices, id: \.self) { i in
                            DraftRow(id: draft.monthlyObjectives[i].id, title: $draft.monthlyObjectives[i].title,
                                     area: draft.monthlyObjectives[i].area, badge: nil, excluded: $excluded)
                        }
                    }
                }
            }
            .padding(.top, theme.space(1))
        } label: {
            GroupLabel(text: "Monthly objectives", trailing: "\(draft.monthlyObjectives.filter { !excluded.contains($0.id) }.count) kept")
        }
        .card()
    }

    private var prioritySection: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: theme.space(0.75)) {
                ForEach($draft.weeklyPriorities) { $priority in
                    DraftRow(id: priority.id, title: $priority.title, area: priority.area, badge: nil, excluded: $excluded)
                }
            }
            .padding(.top, theme.space(1))
        } label: {
            GroupLabel(text: "First-week priorities", trailing: "\(draft.weeklyPriorities.filter { !excluded.contains($0.id) }.count) kept")
        }
        .card()
    }

    private var actionsSection: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: theme.space(0.75)) {
                ForEach($draft.dailyActions) { $action in
                    DraftRow(id: action.id, title: $action.title, area: action.area,
                             badge: Formatters.monthDay(action.date), excluded: $excluded)
                }
            }
            .padding(.top, theme.space(1))
        } label: {
            GroupLabel(text: "First actions", trailing: "\(draft.dailyActions.filter { !excluded.contains($0.id) }.count) kept")
        }
        .card()
    }

    private var budgetSection: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: theme.space(0.75)) {
                Text("Dream-life categories start at zero. Price them in Budget.")
                    .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                ForEach($draft.budgetItems) { $item in
                    DraftRow(id: item.id, title: $item.name, area: nil, badge: item.category.displayName, excluded: $excluded)
                }
                ForEach($draft.fundingSources) { $source in
                    DraftRow(id: source.id, title: $source.name, area: nil, badge: "Funding", excluded: $excluded)
                }
            }
            .padding(.top, theme.space(1))
        } label: {
            GroupLabel(text: "Budget and funding skeleton", trailing: "\(draft.budgetItems.count + draft.fundingSources.count) lines")
        }
        .card()
    }

    // MARK: Logic

    private func generateIfNeeded() {
        guard generatedFrom != answers else { return }
        regenerate()
    }

    private func regenerate() {
        draft = PlanTemplateGenerator.generate(from: answers, year: plan.year, today: Date(), calendar: AppCalendar.current)
        excluded = []
        generatedFrom = answers
        usedAI = false
    }

    private func draftWithAI() {
        let request = AIRequest(title: "Draft your plan with AI", system: PlannerPrompts.system,
                                user: PlannerPrompts.onboardingDraft(answers: answers, year: plan.year))
        let weekStart = AppCalendar.current.weekStart(of: AppCalendar.current.planStartDay(year: plan.year, today: Date()))
        let base = PlanTemplateGenerator.generate(from: answers, year: plan.year, today: Date(), calendar: AppCalendar.current)
        aiRunner.start(request, ai: environment.ai) { reply in
            let merged = try PlannerPrompts.applyOnboardingReply(reply, to: base, weekStart: weekStart)
            draft = merged
            excluded = []
            usedAI = true
        }
    }

    private func filteredDraft() -> PlanDraft {
        var d = draft
        d.headlineGoals.removeAll { excluded.contains($0.id) }
        d.areaGoals.removeAll { excluded.contains($0.id) }
        d.quarterlyGoals.removeAll { excluded.contains($0.id) }
        d.monthlyObjectives.removeAll { excluded.contains($0.id) }
        d.weeklyPriorities.removeAll { excluded.contains($0.id) }
        d.dailyActions.removeAll { excluded.contains($0.id) }
        d.budgetItems.removeAll { excluded.contains($0.id) }
        d.fundingSources.removeAll { excluded.contains($0.id) }
        return d
    }

    private func enter() {
        PlanBuilder.store(answers, in: plan, context: context, neutralWording: Prefs.store.bool(forKey: Prefs.neutralWording))
        PlanBuilder.finishOnboarding(plan: plan, draft: filteredDraft(), context: context)
        onEnter()
    }
}

/// One generated item: keep or drop it, and edit its title.
struct DraftRow: View {
    var id: UUID
    @Binding var title: String
    var area: LifeArea?
    var badge: String?
    @Binding var excluded: Set<UUID>
    @Environment(\.theme) private var theme

    var body: some View {
        let kept = !excluded.contains(id)
        HStack(spacing: theme.space(1)) {
            Toggle("Keep", isOn: Binding(
                get: { kept },
                set: { if $0 { excluded.remove(id) } else { excluded.insert(id) } }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .accessibilityLabel(kept ? "Keep “\(title)”" : "Dropped “\(title)”")
            if let area { AreaBadge(area: area, showsName: false) }
            TextField("Title", text: $title)
                .textFieldStyle(.plain)
                .font(theme.font(.body))
                .strikethrough(!kept)
                .foregroundStyle(kept ? theme.ink : theme.inkSecondary)
            if let badge {
                Text(badge).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
        }
    }
}
