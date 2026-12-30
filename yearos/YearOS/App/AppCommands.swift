import SwiftUI
import YearOSCore

/// The menu bar: File, Edit, View, Go, Window and Help, with the planner's shortcuts.
struct YearOSCommands: Commands {
    @FocusedValue(\.windowCoordinator) private var coordinator
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Prefs.appearance, store: Prefs.store) private var appearance = AppearanceChoice.system.rawValue

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Action") { coordinator?.newAction() }
                .keyboardShortcut("n")
                .disabled(coordinator?.hasPlan != true)
            Button("New Goal") { coordinator?.newGoal() }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(coordinator?.hasPlan != true)
            Button("Quick Add…") { coordinator?.isQuickAddPresented = true }
                .keyboardShortcut("k")
                .disabled(coordinator?.hasPlan != true)
            Divider()
            Button("New Window") { openWindow(id: "main") }
                .keyboardShortcut("n", modifiers: [.command, .option])
            Button("New Year Plan…") { coordinator?.startNewYearPlan() }
                .disabled(coordinator == nil)
        }

        CommandGroup(after: .newItem) {
            Divider()
            Button("Export Planner PDF…") { coordinator?.exportPDF() }
                .keyboardShortcut("e")
                .disabled(coordinator?.hasPlan != true)
            Button("Export JSON…") { coordinator?.exportJSON() }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(coordinator?.hasPlan != true)
            Button("Import JSON…") { coordinator?.importJSON() }
                .keyboardShortcut("i", modifiers: [.command, .shift])
                .disabled(coordinator == nil)
            Menu("Share") {
                Button("Planner PDF…") { coordinator?.sharePDF() }
                Button("JSON Export…") { coordinator?.shareJSON() }
            }
            .disabled(coordinator?.hasPlan != true)
        }

        CommandGroup(replacing: .printItem) {
            Button("Print Section…") { coordinator?.printCurrentSection() }
                .keyboardShortcut("p")
                .disabled(coordinator?.hasPlan != true)
        }

        CommandGroup(after: .textEditing) {
            Divider()
            Button("Search Everything…") { coordinator?.isSearchPresented = true }
                .keyboardShortcut("f")
                .disabled(coordinator?.hasPlan != true)
        }

        CommandGroup(after: .sidebar) {
            Picker("Appearance", selection: $appearance) {
                ForEach(AppearanceChoice.allCases) { choice in
                    Text(choice.displayName).tag(choice.rawValue)
                }
            }
            Button(coordinator?.isInspectorPresented == true ? "Hide Details" : "Show Details") {
                coordinator?.isInspectorPresented.toggle()
            }
            .keyboardShortcut("i", modifiers: [.command, .option])
            .disabled(coordinator?.hasPlan != true)
            Button("Theme Studio…") { openWindow(id: "theme-studio") }
                .keyboardShortcut("t", modifiers: [.command, .option])
            Button("Focus Mode") {
                coordinator?.executeMode = .day
                coordinator?.selection = .section(.monthlyPages)
                coordinator?.isFocusModeActive = true
            }
            .keyboardShortcut("f", modifiers: [.command, .shift])
            .disabled(coordinator?.hasPlan != true)
            Divider()
        }

        CommandMenu("Go") {
            Button("Today") { coordinator?.show(.today) }
                .keyboardShortcut("1")
                .disabled(coordinator?.hasPlan != true)
            Button("Contents") { coordinator?.show(.contents) }
                .keyboardShortcut("2")
                .disabled(coordinator?.hasPlan != true)
            Button("Annual Goals") { coordinator?.show(.annualGoals) }
                .keyboardShortcut("3")
                .disabled(coordinator?.hasPlan != true)
            Button("Monthly Pages") { coordinator?.show(.monthlyPages) }
                .keyboardShortcut("4")
                .disabled(coordinator?.hasPlan != true)
            Button("Monthly Breakdown") { coordinator?.show(.monthlyBreakdown) }
                .keyboardShortcut("5")
                .disabled(coordinator?.hasPlan != true)
            Button("Reviews") { coordinator?.show(.weeklyMonthlyReviews) }
                .keyboardShortcut("6")
                .disabled(coordinator?.hasPlan != true)
            Menu("Every Section") {
                ForEach(PlannerSection.allCases) { section in
                    Button("\(section.numberLabel)  \(section.title)") { coordinator?.show(section) }
                        .disabled(coordinator?.hasPlan != true)
                }
            }
            Divider()
            Button("Previous Section") { coordinator?.step(-1) }
                .keyboardShortcut("[", modifiers: [.command, .option])
                .disabled(coordinator?.hasPlan != true)
            Button("Next Section") { coordinator?.step(1) }
                .keyboardShortcut("]", modifiers: [.command, .option])
                .disabled(coordinator?.hasPlan != true)
            Divider()
            Button("Settings") { coordinator?.show(.settings) }
                .keyboardShortcut(",", modifiers: [.command, .shift])
                .disabled(coordinator?.hasPlan != true)
            Button("Today's Date") {
                coordinator?.focusDate = AppCalendar.today
            }
            .keyboardShortcut("t", modifiers: [.command, .shift])
            .disabled(coordinator?.hasPlan != true)
        }

        CommandGroup(replacing: .help) {
            Button("\(Brand.appName) Guide") { openWindow(id: "guide") }
                .keyboardShortcut("?", modifiers: [.command])
            Button("Customize with Your AI…") { openWindow(id: "theme-studio") }
        }
    }
}
