import AppKit
import SwiftData
import SwiftUI
import YearOSCore

/// The optional menu bar extra: today's remaining actions, with check-off.
struct MenuBarTodayView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Environment(\.openWindow) private var openWindow
    @Query(sort: \YearPlan.year) private var plans: [YearPlan]
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""

    private var plan: YearPlan? {
        plans.first { $0.id.uuidString == selectedPlanID } ?? plans.last(where: \.isOnboarded)
    }

    var body: some View {
        MenuBarContent(plan: plan)
            .themed(environment.themeStore.current)
            .frame(width: 320)
    }
}

private struct MenuBarContent: View {
    var plan: YearPlan?
    @Environment(\.modelContext) private var context
    @Environment(\.openWindow) private var openWindow
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            HStack {
                Text(Formatters.day(AppCalendar.today)).font(theme.font(.headline))
                Spacer()
                Button("Open \(Brand.appName)") {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }
                .buttonStyle(.link)
            }
            if let plan {
                let actions = PlanOps.actions(on: AppCalendar.today, in: plan).filter { $0.status.countsTowardPlan }
                let remaining = actions.filter { $0.status == .pending }
                ProgressBar(progress: actions.isEmpty ? 0 : Double(actions.count - remaining.count) / Double(actions.count),
                            height: 4, label: "Today's completion")
                if remaining.isEmpty {
                    Text(actions.isEmpty ? "Nothing planned today." : "All done for today.")
                        .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                }
                ForEach(remaining.prefix(10)) { action in
                    HStack(spacing: theme.space(1)) {
                        CheckButton(isOn: false, title: action.title, tint: theme.color(action.area), size: 15) {
                            PlanOps.setStatus(action, .done, context: context)
                        }
                        Text(action.title).font(theme.font(.callout)).lineLimit(2)
                        Spacer()
                        AreaBadge(area: action.area, showsName: false)
                    }
                }
                if remaining.count > 10 {
                    Text("and \(remaining.count - 10) more").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                }
            } else {
                Text("Open \(Brand.appName) to build your year.").font(theme.font(.callout))
            }
        }
        .padding(theme.space(1.5))
    }
}

/// A short in-app guide, including how to customize with AI.
struct GuideView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        GuideContent(openStudio: { openWindow(id: "theme-studio") })
            .themed(environment.themeStore.current)
    }
}

private struct GuideContent: View {
    var openStudio: () -> Void
    @Environment(\.theme) private var theme

    private let sections: [(String, String)] = [
        ("Define", "Who you're becoming: your identity statement, five biggest accomplishments, spiritual, mental, physical and emotional goals, what you're leaving behind, and your current routine. Everything edits in place."),
        ("Build", "Annual goals in five life areas (body, business, brain, bank, being), split into quarterly goals. Drag goals between areas or quarters. The year at a glance shows every month."),
        ("Execute", "Month calendars with objectives, weeks with up to five priorities, and days with actions. Drag actions between days, or drag a priority onto a day to plan an action for it. Focus mode shows only the next action."),
        ("Today", "Today's actions and this week's priorities. Space checks off the selected action, Return edits it, Delete moves it to the trash (Undo is right there). After the evening hour, close the day with a short review."),
        ("Budget", "Price the dream life line by line, compare it with life today, list where income comes from, and see the monthly gap and how long growth takes to close it."),
        ("Review", "Weekly, monthly, quarterly and annual reviews, with charts and data tables. Carry unfinished priorities into next week. The annual review starts next year's plan."),
        ("Shortcuts", "⌘1–⌘6 sections · ⌘N new action · ⇧⌘N new goal · ⌘K quick add · ⌘F search · ⌘E export PDF · ⌘P print · ⌘[ and ⌘] previous and next · ⌥⌘T Theme Studio."),
        ("Your data", "Everything stays on this Mac unless you turn on iCloud sync. No account. Export a JSON backup any time from File → Export JSON.")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(2.5)) {
                SectionHeading(eyebrow: "Guide", title: "How \(Brand.appName) works",
                               subtitle: "Define who you're becoming. Build the year around it, with numbers. Execute month by month, week by week, day by day.")
                ForEach(sections, id: \.0) { section in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(section.0).font(theme.font(.title))
                        Text(section.1).font(theme.font(.body)).foregroundStyle(theme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    Text("Make it yours, with your AI").font(theme.font(.title))
                    Text("Open Theme Studio and describe the look you want. Copy the prompt into any AI chat (ChatGPT, Claude, Gemini), paste its reply back, and the whole app restyles: colors, fonts, corners, patterns, stickers and celebrations. For deeper changes, Theme Studio also writes a prompt for a coding agent working in the source folder.")
                        .font(theme.font(.body))
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Open Theme Studio", action: openStudio).buttonStyle(AccentButtonStyle())
                }
                .card()
            }
            .padding(theme.space(4))
        }
        .background(DecoratedBackground(section: .settings))
    }
}
