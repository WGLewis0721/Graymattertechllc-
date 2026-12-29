import CoreGraphics
import Foundation

/// UserDefaults keys. Nothing secret is stored here: the AI key lives in the Keychain.
enum Prefs {
    static let selectedPlanID = "selectedPlanID"
    static let neutralWording = "neutralWording"
    static let todayGrouping = "todayGrouping"
    static let endOfDayHour = "endOfDayHour"
    static let appearance = "appearance"
    static let menuBarExtra = "menuBarExtraEnabled"
    static let iCloudSync = "iCloudSyncEnabled"
    static let aiEnabled = "aiEnabled"
    static let aiProvider = "aiProvider"
    static let aiModel = "aiModel"
    static let aiDisclosureAccepted = "aiDisclosureAccepted"
    static let morningReminder = "morningReminderEnabled"
    static let morningMinutes = "morningReminderMinutes"
    static let eveningReminder = "eveningReminderEnabled"
    static let eveningMinutes = "eveningReminderMinutes"
    static let weeklyReminder = "weeklyReminderEnabled"
    static let weeklyWeekday = "weeklyReminderWeekday"
    static let weeklyMinutes = "weeklyReminderMinutes"
    static let calendarEnabled = "calendarEnabled"
    static let calendarCreateEvents = "calendarCreateEvents"
    static let paperSize = "pdfPaperSize"
    static let lastEndOfDayPrompt = "lastEndOfDayPrompt"
    /// "Speak your answer" on the onboarding questions.
    static let voiceInput = "voiceInputEnabled"

    /// The defaults the app reads and writes. UI tests swap in a private
    /// suite so they never touch the user's real settings.
    nonisolated(unsafe) static var store: UserDefaults = .standard
}

enum TodayGrouping: String, CaseIterable, Identifiable {
    case area, time
    var id: String { rawValue }
    var displayName: String { self == .area ? "By life area" : "By time" }
}

enum AppearanceChoice: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .system: "Match the system"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

enum PaperSize: String, CaseIterable, Identifiable {
    case letter, a4
    var id: String { rawValue }
    var displayName: String { self == .letter ? "US Letter" : "A4" }
    /// Page size in points.
    var size: CGSize { self == .letter ? CGSize(width: 612, height: 792) : CGSize(width: 595, height: 842) }
}

/// What the app was launched to do. UI tests pass these as launch arguments.
struct LaunchOptions {
    var isUITesting = false
    var isUnitTesting = false
    /// Running inside an Xcode preview.
    var isPreview = false
    var seedDemo = false
    /// A small, fully onboarded plan, so UI tests see every control without scrolling.
    var seedMinimal = false
    var seedLargeData = false
    var exportDirectory: URL?
    /// Draw each screen to a PNG at 1440 × 900 and quit. See `ScreenCapture`.
    var captureScreens = false

    static func current(_ info: ProcessInfo = .processInfo) -> LaunchOptions {
        let args = info.arguments
        var options = LaunchOptions()
        options.isUITesting = args.contains("-uiTesting")
        options.isUnitTesting = info.environment["XCTestConfigurationFilePath"] != nil && !options.isUITesting
        options.isPreview = info.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        options.seedDemo = args.contains("-seedDemo")
        options.seedMinimal = args.contains("-seedMinimal")
        options.seedLargeData = args.contains("-seedLargeData")
        options.captureScreens = args.contains("-captureScreens")
        if let i = args.firstIndex(of: "-exportDirectory"), i + 1 < args.count {
            options.exportDirectory = URL(fileURLWithPath: args[i + 1], isDirectory: true)
        }
        if args.contains("-exportToTemporary") {
            // Inside the sandbox container, so UI tests can export without a save panel.
            options.exportDirectory = FileManager.default.temporaryDirectory.appendingPathComponent("YearOS-Exports", isDirectory: true)
        }
        return options
    }

    var usesTemporaryStore: Bool { isUITesting || isUnitTesting || isPreview }
}
