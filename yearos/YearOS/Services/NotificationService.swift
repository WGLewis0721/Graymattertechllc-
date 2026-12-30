import Foundation
import SwiftData
@preconcurrency import UserNotifications
import YearOSCore

/// Optional local reminders: morning planning, evening review and a weekly
/// review. The morning reminder can mark today's top action done straight
/// from the notification. Everything is scheduled on this Mac; nothing is sent anywhere.
@MainActor
final class NotificationService: NSObject {
    static let categoryMorning = "YEAROS_MORNING"
    static let actionMarkDone = "YEAROS_MARK_TOP_DONE"
    static let idPrefix = "yearos."

    private let container: ModelContainer
    /// Set when the user opens the evening reminder, so the window can show the review.
    var onOpenEveningReview: (() -> Void)?

    init(container: ModelContainer) {
        self.container = container
        super.init()
    }

    private var center: UNUserNotificationCenter { UNUserNotificationCenter.current() }

    func activate() {
        center.delegate = self
        let markDone = UNNotificationAction(identifier: Self.actionMarkDone, title: "Mark top action done", options: [])
        let morning = UNNotificationCategory(identifier: Self.categoryMorning, actions: [markDone], intentIdentifiers: [], options: [])
        center.setNotificationCategories([morning])
    }

    func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                continuation.resume(returning: granted)
            }
        }
    }

    /// Replaces every pending YearOS reminder with the next week's worth.
    func reschedule(plan: YearPlan?) {
        let defaults = Prefs.store
        let morning = defaults.bool(forKey: Prefs.morningReminder)
        let evening = defaults.bool(forKey: Prefs.eveningReminder)
        let weekly = defaults.bool(forKey: Prefs.weeklyReminder)
        let morningMinutes = defaults.object(forKey: Prefs.morningMinutes) as? Int ?? 7 * 60 + 30
        let eveningMinutes = defaults.object(forKey: Prefs.eveningMinutes) as? Int ?? 20 * 60 + 30
        let weeklyMinutes = defaults.object(forKey: Prefs.weeklyMinutes) as? Int ?? 17 * 60
        let weeklyWeekday = defaults.object(forKey: Prefs.weeklyWeekday) as? Int ?? 1

        var requests: [UNNotificationRequest] = []
        let cal = AppCalendar.current
        let today = cal.startOfDay(Date())
        for offset in 0..<7 {
            let day = cal.addingDays(offset, to: today)
            if morning {
                let top = plan.flatMap { PlanOps.actions(on: day, in: $0).first { $0.status == .pending } }
                let content = UNMutableNotificationContent()
                content.title = "Plan your day"
                content.body = top.map { "Top action: \($0.title)" } ?? "Open \(Brand.appName) and choose today's actions."
                content.sound = .default
                if let top {
                    content.categoryIdentifier = Self.categoryMorning
                    content.userInfo = ["actionID": top.id.uuidString]
                }
                if let request = makeRequest(id: "morning.\(offset)", day: day, minutes: morningMinutes, content: content) {
                    requests.append(request)
                }
            }
            if evening {
                let content = UNMutableNotificationContent()
                content.title = "How did today go?"
                content.body = "Two minutes: wins, one lesson, tomorrow's top action."
                content.sound = .default
                content.userInfo = ["route": "eveningReview"]
                if let request = makeRequest(id: "evening.\(offset)", day: day, minutes: eveningMinutes, content: content) {
                    requests.append(request)
                }
            }
            if weekly, cal.weekday(of: day) == weeklyWeekday {
                let content = UNMutableNotificationContent()
                content.title = "Weekly review"
                content.body = "Look back at the week and set next week's priorities."
                content.sound = .default
                if let request = makeRequest(id: "weekly.\(offset)", day: day, minutes: weeklyMinutes, content: content) {
                    requests.append(request)
                }
            }
        }

        let center = self.center
        center.getPendingNotificationRequests { pending in
            let ours = pending.map(\.identifier).filter { $0.hasPrefix(NotificationService.idPrefix) }
            center.removePendingNotificationRequests(withIdentifiers: ours)
            for request in requests {
                center.add(request) { error in
                    if let error { NSLog("YearOS: couldn't schedule a reminder: \(error.localizedDescription)") }
                }
            }
        }
    }

    private func makeRequest(id: String, day: Date, minutes: Int, content: UNNotificationContent) -> UNNotificationRequest? {
        let cal = AppCalendar.current
        let fire = cal.date(year: cal.year(of: day), month: cal.month(of: day), day: cal.dayOfMonth(of: day),
                            hour: minutes / 60, minute: minutes % 60)
        guard fire > Date() else { return nil }
        let comps = cal.calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        return UNNotificationRequest(identifier: Self.idPrefix + id, content: content, trigger: trigger)
    }

    func handle(actionIdentifier: String, actionID: String?, route: String?) {
        if actionIdentifier == Self.actionMarkDone, let actionID, let uuid = UUID(uuidString: actionID) {
            let context = container.mainContext
            let descriptor = FetchDescriptor<DailyAction>(predicate: #Predicate<DailyAction> { $0.id == uuid })
            if let action = try? context.fetch(descriptor).first {
                PlanOps.setStatus(action, .done, context: context)
            }
            return
        }
        if route == "eveningReview" { onOpenEveningReview?() }
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                            withCompletionHandler completionHandler: @escaping () -> Void) {
        let identifier = response.actionIdentifier
        let info = response.notification.request.content.userInfo
        let actionID = info["actionID"] as? String
        let route = info["route"] as? String
        Task { @MainActor in
            self.handle(actionIdentifier: identifier, actionID: actionID, route: route)
        }
        completionHandler()
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
