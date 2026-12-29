import SwiftUI
import YearOSCore

/// The screens `ScreenCapture` draws, each in light and dark.
@MainActor
enum CaptureShots {
    static func all(environment: AppEnvironment) -> [CaptureShot] {
        // Planner pages first: the onboarding shots below create draft plans,
        // which would otherwise show up in Settings → Plans.
        var shots: [CaptureShot] = []
        let pages: [(String, PlannerPage)] = [
            ("07-contents", .contents),
            ("08-annual-goals", .section(.annualGoals)),
            ("09-pillar-body", .section(.body)),
            ("10-ordinary-tuesday", .section(.ordinaryTuesday)),
            ("11-monthly-page", .section(.monthlyPages)),
            ("12-price-tag", .section(.priceTag)),
            ("13-budget-breakdown", .section(.monthlyBreakdown)),
            ("14-today", .today),
            ("15-identity", .section(.identity)),
            ("16-four-quarters", .section(.fourQuarters)),
            ("17-reviews", .section(.weeklyMonthlyReviews)),
            ("18-settings", .settings)
        ]
        for (name, page) in pages {
            shots.append(CaptureShot(name: name, view: { _ in
                guard let plan = CaptureHelpers.demoPlan(environment) else { return AnyView(Text("No plan")) }
                return AnyView(PlannerWindow(plan: plan, allPlans: CaptureHelpers.allPlans(environment)))
            }, afterAppear: { coordinator in
                coordinator.selection = page
            }))
        }
        shots.append(CaptureShot(name: "01-cover") { _ in
            AnyView(OnboardingFlowView(draftPlan: nil, newYear: nil, carryForward: nil, onFinish: { _ in }, onCancel: nil))
        })
        for (name, step) in [("02-question-01", 1), ("03-question-02", 2), ("04-question-04", 4), ("05-question-09", 9),
                             ("06-ready", OnboardingScript.readyStep)] {
            shots.append(CaptureShot(name: name) { _ in
                let draft = CaptureHelpers.draftPlan(environment, step: OnboardingScript.storedValue(forStep: step))
                return AnyView(OnboardingFlowView(draftPlan: draft, newYear: nil, carryForward: nil, onFinish: { _ in }, onCancel: nil))
            })
        }
        return shots
    }
}
