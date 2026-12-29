import AppKit
import SwiftUI
import WidgetKit
import YearOSCore

/// Reads the snapshot the app writes to the shared app-group folder.
struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let isPlaceholder: Bool
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: Date(), snapshot: .placeholder, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (SnapshotEntry) -> Void) {
        completion(Self.load())
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<SnapshotEntry>) -> Void) {
        let entry = Self.load()
        // Refresh after midnight so "today" rolls over even if the app isn't opened.
        let calendar = Calendar.current
        let tomorrow = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: Date()) ?? Date())
        completion(Timeline(entries: [entry], policy: .after(tomorrow.addingTimeInterval(60))))
    }

    static func load() -> SnapshotEntry {
        guard let url = AppGroup.snapshotURL(),
              let data = try? Data(contentsOf: url),
              let snapshot = try? WidgetSnapshot.decode(data) else {
            return SnapshotEntry(date: Date(), snapshot: .placeholder, isPlaceholder: true)
        }
        return SnapshotEntry(date: Date(), snapshot: snapshot, isPlaceholder: false)
    }
}

private extension WidgetSnapshot {
    var accent: Color { Color(widgetHex: accentHex) }
}

// MARK: - Today widget

struct TodayWidgetView: View {
    var entry: SnapshotEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let s = entry.snapshot
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today").font(WidgetDesign.label).foregroundStyle(WidgetDesign.inkSecondary)
                Spacer()
                Text("\(s.doneCount) of \(s.actions.count)").font(WidgetDesign.numeral).monospacedDigit()
                    .foregroundStyle(WidgetDesign.ink)
            }
            WidgetProgress(value: s.completion, accent: s.accent)
                .accessibilityLabel("Today's completion")
                .accessibilityValue("\(Int(s.completion * 100)) percent")
            ForEach(s.actions.prefix(family == .systemSmall ? 3 : 6)) { action in
                HStack(spacing: 6) {
                    WidgetCheck(isOn: action.isDone, accent: s.accent)
                    Text(action.title)
                        .font(WidgetDesign.body)
                        .foregroundStyle(action.isDone ? WidgetDesign.inkSecondary : WidgetDesign.ink)
                        .strikethrough(action.isDone)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
            }
            if s.actions.isEmpty {
                Text(entry.isPlaceholder ? "Open \(Brand.appName) to plan today." : "Nothing planned today.")
                    .font(WidgetDesign.micro).foregroundStyle(WidgetDesign.inkSecondary)
            }
            Spacer(minLength: 0)
        }
        .containerBackground(for: .widget) { WidgetDesign.paper }
        .redacted(reason: entry.isPlaceholder && !s.actions.isEmpty ? .placeholder : [])
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "YearOSToday", provider: SnapshotProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Today")
        .description("Today's actions and how many are done.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Priorities widget

struct PrioritiesWidgetView: View {
    var entry: SnapshotEntry

    var body: some View {
        let s = entry.snapshot
        VStack(alignment: .leading, spacing: 6) {
            Text("This week").font(WidgetDesign.label).foregroundStyle(WidgetDesign.inkSecondary)
            ForEach(s.priorities.prefix(5)) { p in
                HStack(spacing: 6) {
                    Text(p.area.numberLabel).font(WidgetDesign.micro).foregroundStyle(WidgetDesign.tanDeep)
                    Text(p.title).font(WidgetDesign.body).foregroundStyle(WidgetDesign.ink).lineLimit(1)
                    Spacer()
                    if p.linkedTotal > 0 {
                        Text("\(p.linkedDone) of \(p.linkedTotal)").font(WidgetDesign.micro).monospacedDigit()
                            .foregroundStyle(WidgetDesign.inkSecondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if s.priorities.isEmpty {
                Text("No priorities set for this week.").font(WidgetDesign.micro).foregroundStyle(WidgetDesign.inkSecondary)
            }
            Spacer(minLength: 0)
        }
        .containerBackground(for: .widget) { WidgetDesign.paper }
        .redacted(reason: entry.isPlaceholder && !s.priorities.isEmpty ? .placeholder : [])
    }
}

struct PrioritiesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "YearOSPriorities", provider: SnapshotProvider()) { entry in
            PrioritiesWidgetView(entry: entry)
        }
        .configurationDisplayName("Weekly priorities")
        .description("Up to five priorities for this week, with linked actions done.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct YearOSWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        PrioritiesWidget()
    }
}
