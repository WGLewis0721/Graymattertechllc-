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
                .disabled(coordinator?.plan == nil)
            Button("New Goal") { coordinator?.newGoal() }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(coordinator?.plan == nil)
            Button("Quick Add…") { coordinator?.isQuickAddPresented = true }
                .keyboardShortcut("k")
                .disabled(coordinator?.plan == nil)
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
                .disabled(coordinator?.plan == nil)
            Button("Export JSON…") { coordinator?.exportJSON() }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(coordinator?.plan == nil)
            Button("Import JSON…") { coordinator?.importJSON() }
                .keyboardShortcut("i", modifiers: [.command, .shift])
                .disabled(coordinator == nil)
            Menu("Share") {
                Button("Planner PDF…") { coordinator?.sharePDF() }
                Button("JSON Export…") { coordinator?.shareJSON() }
            }
            .disabled(coordinator?.plan == nil)
        }

        CommandGroup(replacing: .printItem) {
            Button("Print Section…") { coordinator?.printCurrentSection() }
                .keyboardShortcut("p")
                .disabled(coordinator?.plan == nil)
        }

        CommandGroup(after: .textEditing) {
            Divider()
            Button("Search Everything…") { coordinator?.isSearchPresented = true }
                .keyboardShortcut("f")
                .disabled(coordinator?.plan == nil)
        }

        CommandGroup(after: .sidebar) {
            Picker("Appearance", selection: $appearance) {
                ForEach(AppearanceChoice.allCases) { choice in
                    Text(choice.displayName).tag(choice.rawValue)
                }
            }
            Button("Theme Studio…") { openWindow(id: "theme-studio") }
                .keyboardShortcut("t", modifiers: [.command, .option])
            Button("Focus Mode") {
                coordinator?.executeMode = .day
                coordinator?.selection = .execute
                coordinator?.isFocusModeActive = true
            }
            .keyboardShortcut("f", modifiers: [.command, .shift])
            .disabled(coordinator?.plan == nil)
            Divider()
        }

        CommandMenu("Go") {
            ForEach(SidebarItem.allCases) { item in
                if let key = item.shortcut {
                    Button(item.title) { coordinator?.show(item) }
                        .keyboardShortcut(key)
                        .disabled(coordinator?.plan == nil)
                } else {
                    Button(item.title) { coordinator?.show(item) }
                        .keyboardShortcut(",", modifiers: [.command, .shift])
                        .disabled(coordinator?.plan == nil)
                }
            }
            Divider()
            Button("Today's Date") {
                coordinator?.focusDate = AppCalendar.today
            }
            .keyboardShortcut("t", modifiers: [.command, .shift])
            .disabled(coordinator?.plan == nil)
        }

        CommandGroup(replacing: .help) {
            Button("\(Brand.appName) Guide") { openWindow(id: "guide") }
                .keyboardShortcut("?", modifiers: [.command])
            Button("Customize with Your AI…") { openWindow(id: "theme-studio") }
        }
    }
}
