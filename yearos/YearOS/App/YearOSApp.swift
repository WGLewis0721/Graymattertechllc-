import SwiftData
import SwiftUI
import YearOSCore

@main
struct YearOSApp: App {
    @State private var environment = AppEnvironment()
    @AppStorage(Prefs.menuBarExtra, store: Prefs.store) private var showsMenuBarExtra = false

    var body: some Scene {
        WindowGroup(Brand.appName, id: "main") {
            RootView()
                .environment(environment)
                .modelContainer(environment.container)
                .defaultAppStorage(Prefs.store)
        }
        .defaultSize(width: 1280, height: 820)
        .windowResizability(.contentMinSize)
        .commands {
            YearOSCommands()
            SidebarCommands()
            ToolbarCommands()
            InspectorCommands()
        }

        Window("Theme Studio", id: "theme-studio") {
            ThemeStudioWindow()
                .environment(environment)
                .modelContainer(environment.container)
                .defaultAppStorage(Prefs.store)
        }
        .defaultSize(width: 1100, height: 780)

        Window("\(Brand.appName) Guide", id: "guide") {
            GuideView()
                .environment(environment)
                .defaultAppStorage(Prefs.store)
        }
        .defaultSize(width: 760, height: 720)

        Settings {
            SettingsView()
                .environment(environment)
                .modelContainer(environment.container)
                .defaultAppStorage(Prefs.store)
                .themed(environment.themeStore.current)
                .frame(width: 720, height: 600)
        }

        MenuBarExtra(isInserted: $showsMenuBarExtra) {
            MenuBarTodayView()
                .environment(environment)
                .modelContainer(environment.container)
                .defaultAppStorage(Prefs.store)
        } label: {
            Label(Brand.appName, systemImage: "checkmark.circle.fill")
        }
        .menuBarExtraStyle(.window)
    }
}
