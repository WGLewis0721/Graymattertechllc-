import SwiftUI
import YearOSCore

/// The screens `ScreenCapture` draws.
@MainActor
enum CaptureShots {
    static func all(environment: AppEnvironment) -> [CaptureShot] {
        var shots: [CaptureShot] = [
            CaptureShot(name: "cover", appearances: [false]) { _ in
                AnyView(OnboardingFlowView(draftPlan: nil, newYear: nil, carryForward: nil, onFinish: { _ in }, onCancel: nil))
            },
            CaptureShot(name: "onboarding", appearances: [false]) { _ in
                let draft = CaptureHelpers.draftPlan(environment, step: 1)
                return AnyView(OnboardingFlowView(draftPlan: draft, newYear: nil, carryForward: nil, onFinish: { _ in }, onCancel: nil))
            }
        ]
        let sections: [(String, SidebarItem)] = [
            ("today", .today), ("define", .define), ("build", .build), ("execute", .execute), ("budget", .budget)
        ]
        for (name, item) in sections {
            shots.append(CaptureShot(name: name, appearances: [false], view: { _ in
                guard let plan = CaptureHelpers.demoPlan(environment) else { return AnyView(Text("No plan")) }
                return AnyView(MainSplitView(plan: plan, allPlans: CaptureHelpers.allPlans(environment)))
            }, afterAppear: { coordinator in
                coordinator.selection = item
            }))
        }
        return shots
    }
}
