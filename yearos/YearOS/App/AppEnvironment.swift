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
        if launch.seedMinimal {
            let context = container.mainContext
            let plan = PlanBuilder.startDraftPlan(year: PlanBuilder.suggestedYear(), carryForward: nil, context: context,
                                                  neutralWording: false)
            var answers = OnboardingAnswers()
            answers.identity = "I keep my promises to myself."
            answers.fiveBiggest[0] = "Save $10,000"
            PlanBuilder.store(answers, in: plan, context: context, neutralWording: false)
            let draft = PlanTemplateGenerator.generate(from: answers, year: plan.year, today: Date(), calendar: AppCalendar.current)
            PlanBuilder.finishOnboarding(plan: plan, draft: draft, context: context)
            Prefs.store.set(plan.id.uuidString, forKey: Prefs.selectedPlanID)
        }
        purgeOldTrash()
        if launch.captureScreens {
            Task { @MainActor [weak self] in
                guard let self else { return }
                await ScreenCapture.run(environment: self)
            }
        }
    }

    private func purgeOldTrash() {
        let context = container.mainContext
        guard let plans = try? context.fetch(FetchDescriptor<YearPlan>()) else { return }
        for plan in plans {
            PlanOps.purgeOldTrash(plan: plan, context: context)
            PlanBuilder.upgradeToSixPillars(plan, context: context)
        }
    }

    /// Refreshes reminders and the widget snapshot after data changes.
    func dataDidChange(plan: YearPlan?) {
        guard !launch.usesTemporaryStore else { return }
        notifications.reschedule(plan: plan)
        WidgetSnapshotWriter.write(plan: plan, theme: themeStore.current)
    }
}
