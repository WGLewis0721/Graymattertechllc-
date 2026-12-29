import Foundation
import Observation
import SwiftData
import YearOSCore

/// Everything shared by all windows: the data store and the services.
@MainActor
@Observable
final class AppEnvironment {
    let launch: LaunchOptions
    let container: ModelContainer
    /// Shown in a banner when the store didn't open as configured.
    let persistenceNotice: String?
    let isSyncing: Bool
    let themeStore: ThemeStore
    let ai: AIService
    let calendar: CalendarService
    let notifications: NotificationService
    /// Set when the user opens the evening reminder.
    var pendingEveningReview = false

    init() {
        let launch = LaunchOptions.current()
        if launch.usesTemporaryStore {
            let suite = "YearOS.Testing"
            if let defaults = UserDefaults(suiteName: suite) {
                defaults.removePersistentDomain(forName: suite)
                Prefs.store = defaults
            }
        }
        self.launch = launch
        AppCalendar.refresh()

        let outcome = Persistence.makeContainer(inMemory: launch.usesTemporaryStore,
                                                cloudSync: Prefs.store.bool(forKey: Prefs.iCloudSync))
        container = outcome.container
        persistenceNotice = outcome.notice
        isSyncing = outcome.isSyncing

        let themeFolder = launch.usesTemporaryStore
            ? FileManager.default.temporaryDirectory.appendingPathComponent("YearOS-Themes-\(UUID().uuidString)")
            : ThemeStore.defaultFolder
        themeStore = ThemeStore(folder: themeFolder)
        ai = AIService()
        calendar = CalendarService()
        notifications = NotificationService(container: outcome.container)

        if !launch.usesTemporaryStore {
            notifications.activate()
        }
        notifications.onOpenEveningReview = { [weak self] in
            self?.pendingEveningReview = true
        }

        if launch.seedDemo {
            let plan = DemoData.createDemoPlan(year: PlanBuilder.suggestedYear(), context: container.mainContext)
            Prefs.store.set(plan.id.uuidString, forKey: Prefs.selectedPlanID)
            if launch.seedLargeData {
                DemoData.addStressTestActions(count: 5000, to: plan, context: container.mainContext)
            }
        }
        purgeOldTrash()
    }

    private func purgeOldTrash() {
        let context = container.mainContext
        guard let plans = try? context.fetch(FetchDescriptor<YearPlan>()) else { return }
        for plan in plans { PlanOps.purgeOldTrash(plan: plan, context: context) }
    }

    /// Refreshes reminders and the widget snapshot after data changes.
    func dataDidChange(plan: YearPlan?) {
        guard !launch.usesTemporaryStore else { return }
        notifications.reschedule(plan: plan)
        WidgetSnapshotWriter.write(plan: plan, theme: themeStore.current)
    }
}
