import SwiftUI
import YearOSCore

/// The widgets' small design system: the default theme's paper, ink and
/// accent, serif numerals, square checks. Widgets can't read the app's
/// environment theme, so they use the snapshot's accent and the default paper.
enum WidgetDesign {
    static var paper: Color { Color(widgetHex: ThemeSpec.default.light.background) }
    static var ink: Color { Color(widgetHex: ThemeSpec.default.light.ink) }
    static var inkSecondary: Color { Color(widgetHex: ThemeSpec.default.light.inkSecondary) }
    static var hairline: Color { Color(widgetHex: ThemeSpec.default.light.hairline) }
    static var tanDeep: Color { Color(widgetHex: ThemeSpec.default.light.goldDeep) }

    static let label = Font.system(size: 10, weight: .semibold)
    static let body = Font.system(size: 12)
    static let micro = Font.system(size: 10)
    static let numeral = Font.system(size: 22, weight: .semibold, design: .serif)
}

extension Color {
    init(widgetHex hex: String) {
        let c = ColorMath.parse(hex) ?? RGBA(red: 0.5, green: 0.5, blue: 0.5)
        self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: c.alpha)
    }
}

/// A 12-point square: ink stroke, accent fill with a cream check when done.
struct WidgetCheck: View {
    var isOn: Bool
    var accent: Color

    var body: some View {
        ZStack {
            Rectangle().fill(isOn ? accent : Color.clear)
            Rectangle().strokeBorder(isOn ? accent : WidgetDesign.ink, lineWidth: 1)
            if isOn {
                Image(systemName: "checkmark")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(WidgetDesign.paper)
            }
        }
        .frame(width: 12, height: 12)
        .accessibilityHidden(true)
    }
}

/// A hairline with an accent segment.
struct WidgetProgress: View {
    var value: Double
    var accent: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(WidgetDesign.hairline).frame(height: 1)
                Rectangle().fill(accent).frame(width: geo.size.width * min(max(value, 0), 1), height: 2)
            }
        }
        .frame(height: 2)
    }
}
