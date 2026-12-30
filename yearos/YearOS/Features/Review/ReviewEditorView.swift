import Charts
import SwiftData
import SwiftUI
import YearOSCore

/// One review, with the numbers for its period and the narrative fields.
struct ReviewEditorView: View {
    @Bindable var review: Review
    var plan: YearPlan
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var aiRunner = AIRunner()
    @State private var aiSummary: PlannerPrompts.ReviewSummary?
    @State private var carryOverPresented = false

    private var cal: PlanCalendar { AppCalendar.current }
    private var periodEnd: Date { cal.addingDays(1, to: review.periodEnd) }

    private var periodActions: [DailyAction] {
        plan.liveActions.filter { $0.date >= review.periodStart && $0.date < periodEnd }
    }

    var body: some View {
        ScrollView {
            if review.kind == .annual { annualHero }
            VStack(alignment: .leading, spacing: theme.space(3)) {
                SectionHeading(eyebrow: "\(review.kind.displayName) review",
                               title: "\(Formatters.monthDay(review.periodStart)) – \(Formatters.monthDay(review.periodEnd))",
                               subtitle: subtitle)
                switch review.kind {
                case .weekly: weeklyNumbers
                case .monthly, .quarterly: periodNumbers
                case .annual: annualSection
                }
                narrative
                aiSection
                EditedStamp(date: review.updatedAt)
            }
            .padding(theme.space(4))
            .frame(maxWidth: 960, alignment: .leading)
        }
        .aiRunner(aiRunner, ai: environment.ai)
        .sheet(isPresented: $carryOverPresented) {
            CarryOverSheet(plan: plan, fromWeek: review.periodStart)
        }
    }

    /// The annual review opens like the ready screen: a dark stage, cream serif.
    private var annualHero: some View {
        ZStack(alignment: .bottomLeading) {
            PhotoPanel(name: "ready")
            theme.photoOverlay
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Text("THE YEAR,\nIN REVIEW.")
                    .font(theme.font(.cover))
                    .foregroundStyle(theme.photoInk)
                    .lineSpacing(-6)
                    .minimumScaleFactor(0.5)
                Text("Keep what worked. Release the rest, kindly.")
                    .font(theme.font(.answer))
                    .foregroundStyle(theme.photoInk.opacity(0.88))
            }
            .padding(theme.space(5))
        }
        .frame(height: 320)
        .clipped()
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var subtitle: String {
        switch review.kind {
        case .weekly: "What you planned, what you did, and what changes next week."
        case .monthly: "Goal progress, objectives and budget for the month."
        case .quarterly: "Goal progress, objectives and budget for the quarter."
        case .annual: "Score the five biggest, revisit who you're becoming, release what you left behind."
        }
    }

    // MARK: Weekly

    private var weeklyNumbers: some View {
        let facts = periodActions.map(\.fact)
        let total = CompletionStats.completion(facts)
        let byArea = CompletionStats.byArea(facts)
        let priorities = PlanOps.priorities(weekOf: review.periodStart, in: plan)
        return VStack(alignment: .leading, spacing: theme.space(2)) {
            HStack(spacing: theme.space(4)) {
                BigNumber(value: "\(total.done)/\(total.planned)", caption: "Actions completed", size: 40)
                BigNumber(value: Formatters.percent(total.rate), caption: "Completion", size: 40, tint: theme.accent)
                BigNumber(value: "\(priorities.filter(\.isDone).count)/\(priorities.count)", caption: "Priorities hit", size: 40)
            }
            ChartCard(title: "Completed versus planned by area", table: byArea.map { ($0.area.displayName, "\($0.done) of \($0.planned)") }) {
                Chart(byArea) { a in
                    BarMark(x: .value("Area", a.area.displayName), y: .value("Planned", a.planned))
                        .foregroundStyle(theme.color(a.area).opacity(0.25))
                    BarMark(x: .value("Area", a.area.displayName), y: .value("Done", a.done))
                        .foregroundStyle(theme.color(a.area))
                }
            }
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Priorities")
                ForEach(priorities) { p in
                    Label(p.title, systemImage: p.isDone ? "checkmark.square.fill" : "xmark.square")
                        .foregroundStyle(p.isDone ? theme.positive : theme.inkSecondary)
                }
                if priorities.isEmpty { Text("No priorities were set for this week.").foregroundStyle(theme.inkSecondary) }
                Button("Set next week's priorities from unfinished items…") { carryOverPresented = true }
                    .buttonStyle(QuietButtonStyle())
            }
            .card()
            let notes = review.sortedNotes
            if !notes.isEmpty {
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    GroupLabel(text: "Daily notes")
                    ForEach(notes) { note in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Formatters.shortDay(note.date)).font(theme.font(.headline))
                            if !note.wins.isEmpty { Text("Wins: \(note.wins)") }
                            if !note.lesson.isEmpty { Text("Lesson: \(note.lesson)") }
                            if !note.tomorrowTopAction.isEmpty { Text("Next: \(note.tomorrowTopAction)").foregroundStyle(theme.inkSecondary) }
                        }
                        .font(theme.font(.callout))
                    }
                }
                .card()
            }
        }
    }

    // MARK: Monthly and quarterly

    private var periodNumbers: some View {
        let months = monthsInPeriod
        let objectives = (plan.objectives ?? []).filter { months.contains($0.month) && $0.year == plan.year }
        let facts = periodActions.map(\.fact)
        let total = CompletionStats.completion(facts)
        let dream = BudgetMath.lines(plan.budgetLines, in: .dream)
        let summaries = BudgetMath.monthlySummaries(dream, funding: plan.fundingLines).filter { months.contains($0.month) }
        let cost = summaries.reduce(Decimal(0)) { $0 + $1.expenses + $1.savings }
        let income = summaries.reduce(Decimal(0)) { $0 + $1.income }
        let deltas = goalDeltas
        return VStack(alignment: .leading, spacing: theme.space(2)) {
            HStack(spacing: theme.space(4)) {
                BigNumber(value: "\(objectives.filter(\.isDone).count)/\(objectives.count)", caption: "Objectives done", size: 36)
                BigNumber(value: Formatters.percent(total.rate), caption: "Actions completed", size: 36, tint: theme.accent)
                BigNumber(value: Formatters.money(cost, code: plan.currencyCode), caption: "Planned dream-life cost", size: 28)
                BigNumber(value: Formatters.money(income, code: plan.currencyCode), caption: "Planned income", size: 28)
            }
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Goal progress this period")
                if deltas.isEmpty {
                    Text("No goal progress was logged in this period. Log values in each goal's inspector.")
                        .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                }
                ForEach(deltas, id: \.goal.id) { item in
                    HStack {
                        AreaDot(area: item.goal.area)
                        Text(item.goal.title)
                        Spacer()
                        Text("\(Formatters.metric(item.from, unit: item.goal.unit)) → \(Formatters.metric(item.to, unit: item.goal.unit))")
                            .monospacedDigit()
                        Text(item.to >= item.from ? "+\(Formatters.number(item.to - item.from))" : Formatters.number(item.to - item.from))
                            .foregroundStyle(item.to >= item.from ? theme.positive : theme.warning)
                            .monospacedDigit()
                            .frame(width: 80, alignment: .trailing)
                    }
                    .font(theme.font(.callout))
                }
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Objectives")
                ForEach(objectives.sorted { ($0.month, $0.sortOrder) < ($1.month, $1.sortOrder) }) { o in
                    Label("\(PlanCalendar.monthName(o.month, short: true)) · \(o.title)", systemImage: o.isDone ? "checkmark.square.fill" : "square")
                        .font(theme.font(.callout))
                }
            }
            .card()
        }
    }

    private var monthsInPeriod: Set<Int> {
        guard cal.year(of: review.periodStart) == plan.year else { return [] }
        if review.kind == .monthly { return [cal.month(of: review.periodStart)] }
        return Set(PlanCalendar.months(inQuarter: PlanCalendar.quarter(ofMonth: cal.month(of: review.periodStart))))
    }

    private struct GoalDelta {
        var goal: Goal
        var from: Double
        var to: Double
    }

    private var goalDeltas: [GoalDelta] {
        (plan.goals ?? []).compactMap { goal in
            let entries = goal.sortedProgress
            let inPeriod = entries.filter { $0.recordedAt >= review.periodStart && $0.recordedAt < periodEnd }
            guard let last = inPeriod.last else { return nil }
            let before = entries.last { $0.recordedAt < review.periodStart }?.value ?? 0
            return GoalDelta(goal: goal, from: before, to: last.value)
        }
    }

    // MARK: Annual

    private var annualSection: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: theme.space(1.5)) {
                GroupLabel(text: "Score your five biggest accomplishments (1–10)")
                ForEach(Array(plan.headlineGoals.enumerated()), id: \.element.id) { index, goal in
                    HStack {
                        Text("\(index + 1)").font(theme.font(.numeral(24))).foregroundStyle(theme.accent).frame(width: 30)
                        VStack(alignment: .leading) {
                            Text(goal.title).font(theme.font(.headline))
                            Text("\(Formatters.percent(goal.progress)) by the numbers").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                        }
                        Spacer()
                        Picker("Score for \(goal.title)", selection: Binding(
                            get: { review.headlineScores[goal.id.uuidString] ?? 0 },
                            set: { review.headlineScores[goal.id.uuidString] = $0 == 0 ? nil : $0; review.touch() }
                        )) {
                            Text("—").tag(0)
                            ForEach(1...10, id: \.self) { Text("\($0)").tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 80)
                    }
                }
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Who you said you'd become")
                Text(plan.identityStatement.isEmpty ? "No identity statement yet." : plan.identityStatement)
                    .font(theme.font(.statement))
                    .fixedSize(horizontal: false, vertical: true)
                EditorialTextField(label: "How true is this now?", text: $review.identityReflection,
                                   placeholder: "Where you grew into it, and where you didn't yet", minLines: 3)
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Leaving behind in \(String(plan.year - 1)): did you?")
                let items = OnboardingAnswers.leavingBehindItems(plan.leavingBehind)
                if items.isEmpty { Text("Nothing listed in Who I'm Becoming.").foregroundStyle(theme.inkSecondary) }
                ForEach(items, id: \.self) { item in
                    Toggle(item, isOn: Binding(
                        get: { review.leavingBehindChecked.contains(item) },
                        set: { checked in
                            if checked { review.leavingBehindChecked.append(item) } else { review.leavingBehindChecked.removeAll { $0 == item } }
                            review.touch()
                        }
                    ))
                    .toggleStyle(.checkbox)
                }
            }
            .card()
            HStack {
                VStack(alignment: .leading) {
                    Text("Ready for \(String(plan.year + 1))?").font(theme.font(.headline))
                    Text("Start next year's onboarding with your identity statement and leaving-behind list carried forward.")
                        .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                }
                Spacer()
                Button("Build \(String(plan.year + 1))") { coordinator.startNewYearPlan() }
                    .buttonStyle(AccentButtonStyle())
            }
            .card()
        }
    }

    // MARK: Narrative

    private var narrative: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            field("Wins", $review.wins, "What went well?")
            field("Lessons", $review.lessons, "What did you learn?")
            field("Adjustments", $review.adjustments, "What changes from here?")
            HStack {
                GroupLabel(text: "Energy")
                Picker("Energy", selection: Binding(
                    get: { review.energyScore ?? 0 },
                    set: { review.energyScore = $0 == 0 ? nil : $0; review.touch() }
                )) {
                    Text("Not set").tag(0)
                    ForEach(1...10, id: \.self) { Text("\($0) / 10").tag($0) }
                }
                .labelsHidden()
                .frame(width: 120)
                .accessibilityLabel("Energy score")
                Spacer()
            }
        }
        .card()
        .onChange(of: review.wins) { review.touch() }
        .onChange(of: review.lessons) { review.touch() }
        .onChange(of: review.adjustments) { review.touch() }
    }

    private func field(_ label: String, _ text: Binding<String>, _ placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: theme.space(0.5)) {
            GroupLabel(text: label)
            EditorialTextField(label: label, text: text, placeholder: placeholder, minLines: 3)
        }
    }

    // MARK: AI

    @ViewBuilder
    private var aiSection: some View {
        if environment.ai.isAvailable {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                HStack {
                    GroupLabel(text: "Summary")
                    AIButton(title: "Summarize with AI", isWorking: aiRunner.isWorking) { summarize() }
                }
                if let aiSummary {
                    Text(aiSummary.summary).font(theme.font(.body)).fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button("Use this summary") {
                            review.summary = aiSummary.summary
                            if review.wins.isEmpty { review.wins = aiSummary.wins }
                            if review.lessons.isEmpty { review.lessons = aiSummary.lessons }
                            if review.adjustments.isEmpty { review.adjustments = aiSummary.adjustments }
                            review.touch()
                            self.aiSummary = nil
                        }
                        .buttonStyle(AccentButtonStyle())
                        Button("Discard") { self.aiSummary = nil }.buttonStyle(QuietButtonStyle())
                    }
                }
                if !review.summary.isEmpty {
                    EditorialTextField(label: "Summary", text: $review.summary, minLines: 3)
                }
            }
            .card()
        } else if !review.summary.isEmpty {
            field("Summary", $review.summary, "")
        }
    }

    private func summarize() {
        let actions = periodActions
        let request = AIRequest(
            title: "Summarize this review", system: PlannerPrompts.system,
            user: PlannerPrompts.reviewSummary(
                kind: review.kind,
                periodLabel: "\(Formatters.monthDay(review.periodStart)) – \(Formatters.monthDay(review.periodEnd))",
                completed: actions.filter(\.isDone).map(\.title),
                missed: actions.filter { $0.status == .pending || $0.status == .skipped }.map(\.title),
                notes: review.sortedNotes.map { "\($0.wins) \($0.lesson)" } + [review.wins, review.lessons].filter { !$0.isEmpty }
            )
        )
        aiRunner.start(request, ai: environment.ai) { reply in
            aiSummary = try PlannerPrompts.parseReviewSummary(reply)
        }
    }
}

/// Picks which unfinished priorities carry into next week.
struct CarryOverSheet: View {
    var plan: YearPlan
    var fromWeek: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @State private var chosen: Set<UUID> = []

    private var unfinished: [WeeklyPriority] {
        PlanOps.priorities(weekOf: fromWeek, in: plan).filter { !$0.isDone }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Carry over", title: "Next week's priorities",
                           subtitle: "Choose the unfinished priorities to bring into the week of \(Formatters.monthDay(AppCalendar.current.addingDays(7, to: fromWeek))).")
            if unfinished.isEmpty {
                Text("Everything was finished. Nothing to carry over.").foregroundStyle(theme.inkSecondary)
            }
            ForEach(unfinished) { p in
                Toggle(isOn: Binding(get: { chosen.contains(p.id) }, set: { if $0 { chosen.insert(p.id) } else { chosen.remove(p.id) } })) {
                    HStack { AreaBadge(area: p.area, showsName: false); Text(p.title) }
                }
                .toggleStyle(.checkbox)
            }
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Add \(chosen.count) to next week") {
                    let next = AppCalendar.current.addingDays(7, to: fromWeek)
                    for p in unfinished where chosen.contains(p.id) {
                        PlanOps.addPriority(p.title, area: p.area, weekOf: next, plan: plan, context: context, goal: p.linkedGoal)
                    }
                    coordinator.showToast("Carried \(chosen.count) priorities into next week.")
                    dismiss()
                }
                .buttonStyle(AccentButtonStyle())
                .keyboardShortcut(.defaultAction)
                .disabled(chosen.isEmpty)
            }
        }
        .padding(theme.space(3))
        .frame(width: 520)
        .onAppear { chosen = Set(unfinished.map(\.id)) }
    }
}
