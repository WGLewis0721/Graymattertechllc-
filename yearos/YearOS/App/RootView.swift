import SwiftData
import SwiftUI
import YearOSCore

/// Decides what a window shows: onboarding until a plan is built, then the planner.
struct RootView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query(sort: \YearPlan.year) private var plans: [YearPlan]
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""
    @AppStorage(Prefs.appearance) private var appearance = AppearanceChoice.system.rawValue
    @State private var coordinator = WindowCoordinator()
    @State private var changeTask: Task<Void, Never>?

    var body: some View {
        content
            .frame(minWidth: 980, minHeight: 660)
            .themed(environment.themeStore.current, accentOverride: currentPlan?.themeAccent ?? "")
            .environment(coordinator)
            .focusedSceneValue(\.windowCoordinator, coordinator)
            .preferredColorScheme(colorScheme)
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
                scheduleDataChange()
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                AppCalendar.refresh()
            }
            .onChange(of: environment.pendingEveningReview) {
                if environment.pendingEveningReview {
                    coordinator.selection = .today
                    coordinator.isEndOfDayPresented = true
                    environment.pendingEveningReview = false
                }
            }
            .task { scheduleDataChange() }
    }

    @ViewBuilder
    private var content: some View {
        if let year = coordinator.newPlanYear {
            OnboardingFlowView(
                draftPlan: nil, newYear: year, carryForward: currentPlan?.answers.carryForward,
                onFinish: { plan in
                    selectedPlanID = plan.id.uuidString
                    coordinator.newPlanYear = nil
                },
                onCancel: { coordinator.newPlanYear = nil }
            )
            .id("new-\(year)")
        } else if let plan = currentPlan, plan.isOnboarded {
            MainSplitView(plan: plan, allPlans: plans)
                .id(plan.id)
        } else {
            OnboardingFlowView(
                draftPlan: currentPlan, newYear: nil, carryForward: nil,
                onFinish: { plan in selectedPlanID = plan.id.uuidString },
                onCancel: nil
            )
            .id(currentPlan?.id.uuidString ?? "welcome")
        }
    }

    private var currentPlan: YearPlan? {
        if let selected = plans.first(where: { $0.id.uuidString == selectedPlanID }) { return selected }
        return plans.last(where: { $0.isOnboarded && !$0.isDemo && $0.status == .active })
            ?? plans.last(where: { $0.isOnboarded && !$0.isDemo })
            ?? plans.last(where: \.isOnboarded)
            ?? plans.last
    }

    private var colorScheme: ColorScheme? {
        switch AppearanceChoice(rawValue: appearance) ?? .system {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    /// Debounced: refresh reminders and widgets a moment after edits settle.
    private func scheduleDataChange() {
        changeTask?.cancel()
        changeTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            environment.dataDidChange(plan: currentPlan)
        }
    }
}
