import AppKit
@preconcurrency import EventKit
import Foundation
import Observation
import YearOSCore

/// A calendar event shown beside daily actions.
struct CalendarEventItem: Identifiable, Hashable {
    var id: String
    var title: String
    var start: Date
    var end: Date
    var isAllDay: Bool
    var calendarTitle: String
}

/// Optional Calendar integration. Off by default, asks permission only when
/// the user turns it on, and only reads events or creates the ones asked for.
@MainActor
@Observable
final class CalendarService {
    private let store = EKEventStore()
    private(set) var hasAccess = false
    /// Bumps whenever the calendar database changes, so views refetch.
    private(set) var revision = 0
    @ObservationIgnored private var changeObserver: NSObjectProtocol?

    var isEnabled: Bool {
        didSet { Prefs.store.set(isEnabled, forKey: Prefs.calendarEnabled) }
    }
    var createsEvents: Bool {
        didSet { Prefs.store.set(createsEvents, forKey: Prefs.calendarCreateEvents) }
    }

    init() {
        isEnabled = Prefs.store.bool(forKey: Prefs.calendarEnabled)
        createsEvents = Prefs.store.bool(forKey: Prefs.calendarCreateEvents)
        refreshStatus()
        changeObserver = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.revision += 1 }
        }
    }

    func refreshStatus() {
        let status = EKEventStore.authorizationStatus(for: .event)
        hasAccess = status == .fullAccess
    }

    func requestAccess() async -> Bool {
        let granted: Bool = await withCheckedContinuation { continuation in
            store.requestFullAccessToEvents { granted, _ in
                continuation.resume(returning: granted)
            }
        }
        refreshStatus()
        return granted
    }

    var isActive: Bool { isEnabled && hasAccess }

    func events(from start: Date, to end: Date) -> [CalendarEventItem] {
        guard isActive else { return [] }
        _ = revision
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        return store.events(matching: predicate)
            .sorted { $0.startDate < $1.startDate }
            .map { CalendarEventItem(id: $0.eventIdentifier ?? UUID().uuidString, title: $0.title ?? "Untitled",
                                     start: $0.startDate, end: $0.endDate, isAllDay: $0.isAllDay,
                                     calendarTitle: $0.calendar?.title ?? "") }
    }

    func events(on day: Date) -> [CalendarEventItem] {
        let range = AppCalendar.current.dayRange(day)
        return events(from: range.lowerBound, to: range.upperBound)
    }

    /// Creates a calendar event for an action with a scheduled time.
    @discardableResult
    func createEvent(for action: DailyAction) -> Bool {
        guard isActive, let start = action.scheduledTime, let calendar = store.defaultCalendarForNewEvents else { return false }
        let event = EKEvent(eventStore: store)
        event.title = action.title
        event.notes = action.detail.isEmpty ? "From \(Brand.appName)" : action.detail
        event.startDate = start
        event.endDate = start.addingTimeInterval(Double(action.estimatedMinutes ?? 30) * 60)
        event.calendar = calendar
        do {
            try store.save(event, span: .thisEvent)
            action.calendarEventID = event.eventIdentifier
            action.touch()
            return true
        } catch {
            NSLog("YearOS: couldn't create a calendar event: \(error.localizedDescription)")
            return false
        }
    }

    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }
}
