import Foundation
@preconcurrency import WidgetKit
import YearOSCore

/// Writes the small JSON file the widgets and menu bar read. Only active
/// when the app is signed with a team that provisions the shared app group
/// (see README → Widgets); otherwise it quietly does nothing.
@MainActor
enum WidgetSnapshotWriter {
    static func makeSnapshot(plan: YearPlan, theme: ThemeSpec, day: Date = Date()) -> WidgetSnapshot {
        let cal = AppCalendar.current
        let today = cal.startOfDay(day)
        let actions = PlanOps.actions(on: today, in: plan).filter { $0.status.countsTowardPlan }
        let priorities = PlanOps.priorities(weekOf: today, in: plan)
        return WidgetSnapshot(
            generatedAt: Date(),
            day: today,
            planTitle: plan.title,
            identityLine: plan.identityStatement.split(whereSeparator: \.isNewline).first.map(String.init) ?? "",
            actions: actions.prefix(12).map {
                WidgetSnapshot.Action(id: $0.id, title: $0.title, area: $0.area, isDone: $0.isDone, time: $0.scheduledTime)
            },
            priorities: priorities.prefix(5).map {
                let progress = $0.linkedProgress
                return WidgetSnapshot.Priority(id: $0.id, title: $0.title, area: $0.area, linkedDone: progress.done,
                                               linkedTotal: progress.total, isDone: $0.isDone)
            },
            accentHex: theme.light.accent,
            areaHex: Dictionary(uniqueKeysWithValues: LifeArea.allCases.map { ($0.rawValue, theme.light.areas[$0]) })
        )
    }

    static func write(plan: YearPlan?, theme: ThemeSpec) {
        guard let plan, let url = AppGroup.snapshotURL() else { return }
        do {
            try makeSnapshot(plan: plan, theme: theme).encoded().write(to: url, options: .atomic)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            NSLog("YearOS: couldn't update widgets: \(error.localizedDescription)")
        }
    }
}
