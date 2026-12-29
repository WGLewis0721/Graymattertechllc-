import Foundation

/// What the widgets show, written by the app to the shared app-group folder
/// whenever today's actions or this week's priorities change. The widget
/// only reads this small file, so it never opens the database.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public struct Action: Codable, Sendable, Equatable, Identifiable {
        public var id: UUID
        public var title: String
        public var area: LifeArea
        public var isDone: Bool
        public var time: Date?

        public init(id: UUID, title: String, area: LifeArea, isDone: Bool, time: Date? = nil) {
            self.id = id
            self.title = title
            self.area = area
            self.isDone = isDone
            self.time = time
        }
    }

    public struct Priority: Codable, Sendable, Equatable, Identifiable {
        public var id: UUID
        public var title: String
        public var area: LifeArea
        public var linkedDone: Int
        public var linkedTotal: Int
        public var isDone: Bool

        public init(id: UUID, title: String, area: LifeArea, linkedDone: Int, linkedTotal: Int, isDone: Bool) {
            self.id = id
            self.title = title
            self.area = area
            self.linkedDone = linkedDone
            self.linkedTotal = linkedTotal
            self.isDone = isDone
        }
    }

    public static let fileName = "widget-snapshot.json"

    public var generatedAt: Date
    public var day: Date
    public var planTitle: String
    public var identityLine: String
    public var actions: [Action]
    public var priorities: [Priority]
    public var accentHex: String
    public var areaHex: [String: String]

    public init(generatedAt: Date, day: Date, planTitle: String, identityLine: String, actions: [Action],
                priorities: [Priority], accentHex: String, areaHex: [String: String]) {
        self.generatedAt = generatedAt
        self.day = day
        self.planTitle = planTitle
        self.identityLine = identityLine
        self.actions = actions
        self.priorities = priorities
        self.accentHex = accentHex
        self.areaHex = areaHex
    }

    public var doneCount: Int { actions.filter(\.isDone).count }

    public var completion: Double {
        actions.isEmpty ? 0 : Double(doneCount) / Double(actions.count)
    }

    public static var placeholder: WidgetSnapshot {
        WidgetSnapshot(
            generatedAt: Date(), day: Date(), planTitle: Brand.defaultPlanTitle(year: 2027),
            identityLine: "Open \(Brand.appName) to build your year.",
            actions: [
                Action(id: UUID(), title: "Morning walk", area: .body, isDone: true),
                Action(id: UUID(), title: "Send two client pitches", area: .business, isDone: false),
                Action(id: UUID(), title: "Read 20 pages", area: .brain, isDone: false)
            ],
            priorities: [
                Priority(id: UUID(), title: "Launch the website", area: .business, linkedDone: 1, linkedTotal: 3, isDone: false),
                Priority(id: UUID(), title: "Move my body 4 times", area: .body, linkedDone: 2, linkedTotal: 4, isDone: false)
            ],
            accentHex: ThemeSpec.default.light.accent,
            areaHex: Dictionary(uniqueKeysWithValues: LifeArea.allCases.map { ($0.rawValue, ThemeSpec.default.light.areas[$0]) })
        )
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> WidgetSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(WidgetSnapshot.self, from: data)
    }
}

/// The app-group folder shared by the app and its widgets.
public enum AppGroup {
    /// Info.plist key whose value is the app-group identifier, so the
    /// identifier is set in one build setting instead of in code.
    public static let infoKey = "YearOSAppGroupIdentifier"

    public static func identifier(bundle: Bundle = .main) -> String? {
        guard let value = bundle.object(forInfoDictionaryKey: infoKey) as? String else { return nil }
        return validated(value)
    }

    /// Accepts only a group prefixed with a 10-character Apple team ID
    /// (`ABCDE12345.com.example.shared`). Without a team the app is signed
    /// to run locally, the group isn't provisioned, and touching its folder
    /// would make macOS ask the user for permission on every launch, so the
    /// widgets fall back to their placeholder instead.
    public static func validated(_ value: String) -> String? {
        guard !value.isEmpty, !value.contains("$(") else { return nil }
        let parts = value.split(separator: ".")
        guard parts.count >= 2, let team = parts.first, team.count == 10,
              team.allSatisfy({ $0.isLetter || $0.isNumber }) else { return nil }
        return value
    }

    #if os(macOS)
    public static func containerURL(bundle: Bundle = .main) -> URL? {
        guard let id = identifier(bundle: bundle) else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }

    public static func snapshotURL(bundle: Bundle = .main) -> URL? {
        containerURL(bundle: bundle)?.appendingPathComponent(WidgetSnapshot.fileName)
    }
    #endif
}
