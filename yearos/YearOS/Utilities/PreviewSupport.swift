#if DEBUG
import SwiftData
import SwiftUI
import YearOSCore

/// Hosts a screen in an Xcode preview with an in-memory store holding the
/// sample plan. Previews never touch real data (see `LaunchOptions.isPreview`).
struct PreviewHost<Content: View>: View {
    @State private var environment: AppEnvironment
    @State private var coordinator: WindowCoordinator
    private let plan: YearPlan
    private let content: (YearPlan) -> Content

    init(@ViewBuilder content: @escaping (YearPlan) -> Content) {
        let environment = AppEnvironment()
        let context = environment.container.mainContext
        let existing = (try? context.fetch(FetchDescriptor<YearPlan>()))?.first
        let plan = existing ?? DemoData.createDemoPlan(year: PlanBuilder.suggestedYear(), context: context)
        let coordinator = WindowCoordinator()
        coordinator.attach(plan: plan, context: context, environment: environment)
        _environment = State(initialValue: environment)
        _coordinator = State(initialValue: coordinator)
        self.plan = plan
        self.content = content
    }

    var body: some View {
        content(plan)
            .environment(environment)
            .environment(coordinator)
            .modelContainer(environment.container)
            .themed(environment.themeStore.current)
            .frame(width: 1100, height: 760)
    }
}

#Preview("Today") {
    PreviewHost { plan in TodayView(plan: plan) }
}

#Preview("Define") {
    PreviewHost { plan in IdentityPage(plan: plan) }
}

#Preview("Build") {
    PreviewHost { plan in AnnualGoalsPage(plan: plan) }
}

#Preview("Budget") {
    PreviewHost { plan in BudgetView(plan: plan) }
}

#Preview("Theme preview") {
    ThemePreview()
        .themed(.paperAndBurgundy)
        .frame(width: 460, height: 620)
}
#endif
