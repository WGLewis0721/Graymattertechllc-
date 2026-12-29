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
        ("The planner", "Sixteen numbered sections, on the tabs down the right edge. Contents lists them all. Today and Contents are always in the top bar, and ⌥⌘[ and ⌥⌘] turn the pages."),
        ("01 to 03: the vision", "Who I'm Becoming holds the identity statement, three words, the belief you're practicing, and what you're leaving behind. Annual Goals sets your goals beside “Now, and next December”. An Ordinary Tuesday is the ideal day, hour by hour."),
        ("04 to 09: six pillars", "Body, Business, Brand, Brain, Bank and Being. Each has a December target, a standard you keep every day, where it stands now, and its goals by quarter."),
        ("10 and 11: the calendar", "Four Quarters gives each quarter a theme and its goals. Monthly Pages shows month calendars with objectives, weeks with up to five priorities, and days with actions. Drag a priority onto a day to plan it."),
        ("Today", "Today's actions and this week's priorities. Space checks off the selected action, Return edits it, Delete moves it to the trash (Undo is right there). After the evening hour, close the day with a short review."),
        ("12 to 14: the money", "The Price Tag shows what the life you described costs. Monthly Breakdown prices it line by line. Funding Strategy shows where the money comes from, the monthly gap, and how long growth takes to close it."),
        ("15 and 16: the reviews", "Weekly and monthly reviews, then quarterly and annual ones, with charts and data tables. The annual review starts next year's plan."),
        ("Shortcuts", "⌘1 Today · ⌘2 Contents · ⌘3 Annual Goals · ⌘4 Monthly Pages · ⌘5 Breakdown · ⌘6 Reviews · ⌘N new action · ⇧⌘N new goal · ⌘K quick add · ⌘F search · ⌘E export PDF · ⌘P print · ⌥⌘I details · ⌥⌘T Theme Studio."),
        ("Your data", "Everything stays on this Mac unless you turn on iCloud sync. No account. Export a JSON backup any time from File → Export JSON.")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(2.5)) {
                SectionHeading(eyebrow: "Guide", title: "How \(Brand.appName) *works*",
                               subtitle: "Write down who you're becoming. Build the year around it, with numbers. Then live it, one ordinary day at a time.")
                ForEach(sections, id: \.0) { section in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(section.0).font(theme.font(.sectionTitle))
                        Text(section.1).font(theme.font(.body)).foregroundStyle(theme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    Text("Make it yours, with your AI").font(theme.font(.sectionTitle))
                    Text("Open Theme Studio and describe the look you want. Copy the prompt into any AI chat (ChatGPT, Claude, Gemini), paste its reply back, and the whole app restyles: colors, fonts, corners and decorations. Your own photographs can replace the setup photographs in Settings → Photographs. For deeper changes, Theme Studio also writes a prompt for a coding agent working in the source folder.")
                        .font(theme.font(.body))
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Open Theme Studio", action: openStudio).buttonStyle(EditorialButtonStyle(kind: .accent))
                }
                .panel()
            }
            .padding(theme.space(4))
        }
        .background(DecoratedBackground(section: .settings))
    }
}
