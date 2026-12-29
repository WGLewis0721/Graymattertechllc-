import SwiftData
import SwiftUI
import YearOSCore

// MARK: - 04 to 09: the six pillars

/// One pillar: its December target, its standard and where it stands now,
/// with its annual and quarterly goals. Identity is typographic: number and name.
struct PillarPage: View {
    @Bindable var plan: YearPlan
    var area: LifeArea
    @Environment(\.modelContext) private var context
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    private var section: PlannerSection { PlannerSection(pillar: area) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                DarkBand(title: "Six pillars, each with a target and a standard", kind: .black, number: section.numberLabel)
                pillarRow
                VStack(alignment: .leading, spacing: theme.space(4)) {
                    header
                    HStack(alignment: .top, spacing: theme.space(6)) {
                        commitments
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                        goals
                            .frame(maxWidth: .infinity, alignment: .topLeading)
                    }
                    neighbors
                }
                .padding(.horizontal, theme.space(7))
                .padding(.vertical, theme.space(5))
                .frame(maxWidth: 1120, alignment: .leading)
                if let next = section.next { NextSectionBand(next: next) }
            }
        }
        .accessibilityIdentifier("pillar-\(area.rawValue)")
    }

    /// 04 Body · 05 Business · … with the current pillar in ink over a tan rule.
    private var pillarRow: some View {
        HStack(spacing: theme.space(3)) {
            ForEach(LifeArea.allCases) { other in
                Button {
                    coordinator.show(PlannerSection(pillar: other))
                } label: {
                    HStack(spacing: 6) {
                        Text(other.numberLabel)
                            .font(theme.font(.printSans(11, .semibold)))
                            .foregroundStyle(theme.goldDeep)
                        Text(other.displayName)
                            .font(theme.font(.body))
                            .foregroundStyle(other == area ? theme.ink : theme.inkSecondary)
                    }
                    .padding(.vertical, theme.space(1.25))
                    .overlay(alignment: .bottom) {
                        if other == area { Rectangle().fill(theme.gold).frame(height: 2) }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(PlannerSection(pillar: other).accessibilityName)
                .accessibilityAddTraits(other == area ? .isSelected : [])
            }
            Spacer()
        }
        .padding(.horizontal, theme.space(7))
        .hairlineBelow()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            HStack(alignment: .firstTextBaseline, spacing: theme.space(2)) {
                Text(area.numberLabel)
                    .font(theme.font(.numeral(44)))
                    .foregroundStyle(theme.goldDeep)
                Text(area.displayName)
                    .font(theme.font(.pageTitle))
                    .foregroundStyle(theme.ink)
            }
            Text(area.summary)
                .font(theme.font(.helper))
                .foregroundStyle(theme.inkSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var commitments: some View {
        VStack(alignment: .leading, spacing: theme.space(3)) {
            EditorialTextField(label: "December 31 target", text: PlanText.page(AnswerKey.pillarTarget(area), plan: plan, context: context),
                               placeholder: "Where this pillar stands when the year ends", role: .answerSerif, minLines: 2, showsLabel: true)
            VStack(alignment: .leading, spacing: theme.space(0.5)) {
                QuietLabel(text: "The standard")
                TextField("Standard", text: PlanText.page(AnswerKey.pillarStandard(area), plan: plan, context: context),
                          prompt: Text(area.defaultStandard).foregroundStyle(theme.inkTertiary), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(theme.font(.statement))
                    .lineLimit(1...4)
                    .paperUnderline(focused: false)
                    .accessibilityLabel("\(area.displayName) standard")
            }
            EditorialTextField(label: "Where it stands now", text: PlanText.page(AnswerKey.pillarNow(area), plan: plan, context: context),
                               placeholder: "An honest sentence about today", role: .answer, minLines: 2, showsLabel: true)
        }
    }

    private var goals: some View {
        VStack(alignment: .leading, spacing: theme.space(3)) {
            VStack(alignment: .leading, spacing: 0) {
                GroupLabel(text: "Annual goals", trailing: "\(plan.goals(horizon: .annual, area: area).count)")
                ForEach(plan.goals(horizon: .annual, area: area)) { goal in GoalLine(goal: goal, showsPillar: false) }
                InlineAddField(placeholder: "Add a \(area.displayName.lowercased()) goal", identifier: "pillar-add-\(area.rawValue)") { title in
                    _ = PlanOps.addGoal(title, area: area, horizon: .annual, plan: plan, context: context)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                GroupLabel(text: "By quarter")
                ForEach(1...4, id: \.self) { q in
                    let quarterly = plan.goals(horizon: .quarterly, area: area).filter { $0.quarter == q }
                    if !quarterly.isEmpty {
                        Text("Q\(q)")
                            .font(theme.font(.numeral(15)))
                            .foregroundStyle(theme.goldDeep)
                            .padding(.top, theme.space(1))
                        ForEach(quarterly) { goal in GoalLine(goal: goal, showsPillar: false) }
                    }
                }
            }
        }
    }

    /// "‹ An Ordinary Tuesday" and "Business ›" in serif.
    private var neighbors: some View {
        HStack {
            if let previous = section.previous {
                Button("‹ \(previous.title)") { coordinator.show(previous) }
                    .buttonStyle(.plain)
                    .font(theme.font(.sectionTitle))
                    .foregroundStyle(theme.inkSecondary)
                    .accessibilityLabel("Previous: \(previous.accessibilityName)")
            }
            Spacer()
            if let next = section.next {
                Button("\(next.title) ›") { coordinator.show(next) }
                    .buttonStyle(.plain)
                    .font(theme.font(.sectionTitle))
                    .foregroundStyle(theme.inkSecondary)
                    .accessibilityLabel("Next: \(next.accessibilityName)")
            }
        }
        .padding(.top, theme.space(2))
        .overlay(alignment: .top) { Hairline() }
    }
}

// MARK: - 10 Four Quarters

/// Four columns, one per quarter: a theme and the quarterly goals.
struct QuartersPage: View {
    @Bindable var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    static func defaultTheme(_ quarter: Int) -> String {
        switch quarter {
        case 1: "Lay the foundation"
        case 2: "Build momentum"
        case 3: "Accelerate"
        default: "Finish strong"
        }
    }

    var body: some View {
        SectionPage(section: .fourQuarters, headline: "Four *quarters*",
                    deck: "Ninety days is long enough to change something and short enough to see it. Give each quarter one theme.",
                    maxWidth: 1240) {
            HStack(alignment: .top, spacing: theme.space(3)) {
                ForEach(1...4, id: \.self) { q in
                    column(q)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                    if q < 4 {
                        Rectangle().fill(theme.hairline).frame(width: theme.hairlineWidth).accessibilityHidden(true)
                    }
                }
            }
        }
    }

    private func column(_ q: Int) -> some View {
        let goals = plan.goals(horizon: .quarterly).filter { $0.quarter == q }
        let first = PlanCalendar.monthName((q - 1) * 3 + 1)
        let last = PlanCalendar.monthName(q * 3)
        return VStack(alignment: .leading, spacing: theme.space(1.5)) {
            Text("Q\(q)")
                .font(theme.font(.stat))
                .foregroundStyle(theme.ink)
            Text("\(first) – \(last)")
                .font(theme.font(.micro))
                .foregroundStyle(theme.inkSecondary)
            EditorialTextField(label: "Quarter \(q) theme", text: PlanText.page(AnswerKey.quarterTheme(q), plan: plan, context: context),
                               placeholder: Self.defaultTheme(q), role: .answerSerif)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(goals) { goal in GoalLine(goal: goal, showsPillar: false) }
                InlineAddField(placeholder: "Add a Q\(q) goal", identifier: "quarter-add-\(q)") { title in
                    let area = AreaClassifier.infer(title) ?? .business
                    _ = PlanOps.addGoal(title, area: area, horizon: .quarterly, plan: plan, context: context, quarter: q)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Quarter \(q)")
    }
}
