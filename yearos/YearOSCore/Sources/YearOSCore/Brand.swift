import Foundation

/// The product's name lives here and only here.
///
/// Rename the app by changing `appName`. Every window title, menu, PDF cover,
/// widget and AI prompt reads this constant. To also rename the `.app` bundle
/// on disk, change `APP_NAME` in `Config/Shared.xcconfig`.
public enum Brand {
    public static let appName = "YearOS"

    /// One line of original copy used on the PDF cover and the About panel.
    public static let tagline = "Build the year. Then live it."

    /// The default title of a new year plan.
    public static func defaultPlanTitle(year: Int) -> String {
        "\(year) Is the Year of Execution"
    }
}
