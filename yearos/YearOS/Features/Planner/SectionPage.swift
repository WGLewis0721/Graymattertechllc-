import SwiftData
import SwiftUI
import YearOSCore

/// The shared page: section number, serif headline with an italic accent,
/// a helper line, the page's content on paper, and a dark band that turns
/// to the next section.
struct SectionPage<Content: View>: View {
    var section: PlannerSection
    /// Accent words go between asterisks: "Who I'm *becoming*".
    var headline: String
    var deck: String?
    var maxWidth: CGFloat = 1080
    var showsNextBand = true
    @ViewBuilder var content: () -> Content
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: theme.space(4)) {
                    PageHeader(section: section, headline: headline, deck: deck)
                    content()
                }
                .padding(.horizontal, theme.space(7))
                .padding(.top, theme.space(5))
                .padding(.bottom, theme.space(6))
                .frame(maxWidth: maxWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if showsNextBand, let next = section.next {
                    NextSectionBand(next: next)
                }
            }
        }
        .scrollIndicators(.automatic)
    }
}

/// "Section 02" over the page headline and its deck.
struct PageHeader: View {
    var section: PlannerSection
    var headline: String
    var deck: String?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1.25)) {
            HStack(spacing: theme.space(1)) {
                Text(section.numberLabel)
                    .font(theme.font(.printSans(11, .semibold)))
                    .monospacedDigit()
                    .foregroundStyle(theme.goldDeep)
                QuietLabel(text: section.part)
            }
            EditorialHeadline(text: headline, role: .pageTitle)
                .foregroundStyle(theme.ink)
            if let deck {
                Text(deck)
                    .font(theme.font(.helper))
                    .foregroundStyle(theme.inkSecondary)
                    .frame(maxWidth: 620, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityLabel("\(section.accessibilityName). \(headline.replacingOccurrences(of: "*", with: ""))")
    }
}

/// The band at the foot of a page that turns to the next section.
struct NextSectionBand: View {
    var next: PlannerSection
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        Button {
            coordinator.show(next)
        } label: {
            DarkBand(title: next.title, kind: next.number.isMultiple(of: 2) ? .accent : .black, number: next.numberLabel) {
                Text("Turn the page →")
                    .font(theme.font(.label))
                    .foregroundStyle(theme.bandMuted)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Next: \(next.accessibilityName)")
    }
}

// MARK: - Plan text

/// Bindings for planner text stored as plan answers.
@MainActor
enum PlanText {
    /// Text that belongs to a page, such as a pillar's standard.
    static func page(_ key: String, plan: YearPlan, context: ModelContext) -> Binding<String> {
        Binding(
            get: { PlanBuilder.pageText(key, plan: plan) },
            set: { PlanBuilder.setPageText($0, key: key, plan: plan, context: context) }
        )
    }

    /// An onboarding answer, kept in step with the plan's own fields.
    static func answer(_ key: String, plan: YearPlan, context: ModelContext, neutral: Bool) -> Binding<String> {
        Binding(
            get: { plan.answers.value(forKey: key) },
            set: { PlanBuilder.setAnswer($0, key: key, plan: plan, context: context, neutralWording: neutral) }
        )
    }
}

/// A row in an editorial list: square checkbox, title, pillar number, hairline below.
struct GoalLine: View {
    var goal: Goal
    var showsPillar = true
    @Environment(\.modelContext) private var context
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: theme.space(1)) {
            CheckButton(isOn: goal.status == .done, title: goal.title) {
                goal.status = goal.status == .done ? .inProgress : .done
                goal.touch()
                PlanOps.save(context)
            }
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
            VStack(alignment: .leading, spacing: 3) {
                Text(goal.title)
                    .font(theme.font(.body))
                    .strikethrough(goal.status == .done, color: theme.inkTertiary)
                    .foregroundStyle(goal.status == .done ? theme.inkSecondary : theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if goal.hasMetric || goal.progress > 0 {
                    ProgressBar(progress: goal.progress, label: "Progress on \(goal.title)")
                        .frame(maxWidth: 220)
                }
            }
            Spacer(minLength: theme.space(1))
            if showsPillar { AreaBadge(area: goal.area) }
            Button("Details") { coordinator.inspect(.goal(goal.id)) }
                .buttonStyle(QuietButtonStyle())
                .font(theme.font(.micro))
        }
        .padding(.vertical, theme.space(1))
        .hairlineBelow()
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Contents

/// The table of contents: sixteen sections in five parts, serif numerals, hairlines.
struct ContentsPage: View {
    var plan: YearPlan
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    private var parts: [(String, [PlannerSection])] {
        var result: [(String, [PlannerSection])] = []
        for section in PlannerSection.allCases {
            if let index = result.firstIndex(where: { $0.0 == section.part }) {
                result[index].1.append(section)
            } else {
                result.append((section.part, [section]))
            }
        }
        return result
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(4)) {
                VStack(alignment: .leading, spacing: theme.space(1.25)) {
                    QuietLabel(text: "\(String(plan.year)) · \(plan.title)")
                    EditorialHeadline(text: "Contents, *in sixteen sections*", role: .pageTitle)
                    Text("Read it front to back once. After that, live in Today and come back here when a week needs a wider view.")
                        .font(theme.font(.helper))
                        .foregroundStyle(theme.inkSecondary)
                }
                HStack(alignment: .top, spacing: theme.space(6)) {
                    column(parts.filter { ["The Vision", "Six Pillars"].contains($0.0) })
                    column(parts.filter { !["The Vision", "Six Pillars"].contains($0.0) })
                }
            }
            .padding(.horizontal, theme.space(7))
            .padding(.vertical, theme.space(5))
            .frame(maxWidth: 1120, alignment: .leading)
        }
        .accessibilityIdentifier("contents-page")
    }

    private func column(_ groups: [(String, [PlannerSection])]) -> some View {
        VStack(alignment: .leading, spacing: theme.space(3)) {
            ForEach(groups, id: \.0) { group in
                VStack(alignment: .leading, spacing: 0) {
                    GroupLabel(text: group.0)
                    ForEach(group.1) { section in
                        Button {
                            coordinator.show(section)
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: theme.space(2)) {
                                Text(section.numberLabel)
                                    .font(theme.font(.numeral(22)))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.goldDeep)
                                    .frame(width: 34, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(section.title)
                                        .font(theme.font(.sectionTitle))
                                        .foregroundStyle(theme.ink)
                                    Text(section.subtitle)
                                        .font(theme.font(.helper))
                                        .foregroundStyle(theme.inkSecondary)
                                }
                                Spacer()
                                Text("→")
                                    .font(theme.font(.body))
                                    .foregroundStyle(theme.inkTertiary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, theme.space(1.25))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .hairlineBelow()
                        .accessibilityLabel(section.accessibilityName)
                        .accessibilityHint(section.subtitle)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
