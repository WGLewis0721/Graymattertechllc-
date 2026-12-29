import AppKit
import SwiftUI
import YearOSCore

/// The theme as SwiftUI needs it: colors and fonts for the current
/// appearance. Every view reads this from the environment, so a theme
/// change restyles the whole app at once.
struct ResolvedTheme: Sendable {
    let spec: ThemeSpec
    let isDark: Bool
    let palette: ThemePalette

    init(spec: ThemeSpec, isDark: Bool, accentOverride: String = "") {
        self.spec = spec
        self.isDark = isDark
        var p = isDark ? spec.dark : spec.light
        if let override = ColorMath.normalizedHex(accentOverride) {
            p.accent = isDark ? ColorMath.lighten(override, by: 0.25) : override
            p.onAccent = ColorMath.readableInk(on: p.accent)
        }
        palette = p
    }

    static var standard: ResolvedTheme { ResolvedTheme(spec: .default, isDark: false) }

    // MARK: Colors

    var background: Color { Color(hex: palette.background) }
    var surface: Color { Color(hex: palette.surface) }
    var surfaceSecondary: Color { Color(hex: palette.surfaceSecondary) }
    var ink: Color { Color(hex: palette.ink) }
    var inkSecondary: Color { Color(hex: palette.inkSecondary) }
    var hairline: Color { Color(hex: palette.hairline) }
    var accent: Color { Color(hex: palette.accent) }
    var onAccent: Color { Color(hex: palette.onAccent) }
    var positive: Color { Color(hex: palette.positive) }
    var warning: Color { Color(hex: palette.warning) }

    func color(_ area: LifeArea) -> Color { Color(hex: palette.areas[area]) }
    func symbol(_ area: LifeArea) -> String { spec.symbol(for: area) }

    var patternColor: Color {
        let hex = spec.decorations.patternColor
        return hex.isEmpty ? accent : Color(hex: hex)
    }

    // MARK: Shape and spacing

    var cornerRadius: CGFloat { CGFloat(spec.shape.cornerRadius) }
    var borderWidth: CGFloat { CGFloat(spec.shape.borderWidth) }
    var cardStyle: CardStyle { spec.shape.cardStyle }

    /// The 8-point grid, scaled by the theme's density.
    func space(_ steps: Double = 1) -> CGFloat {
        CGFloat((8 * steps * spec.shape.density.spacingScale).rounded())
    }

    // MARK: Type

    enum FontRole {
        case hero, display, title, headline, body, callout, caption, label
        case numeral(CGFloat)

        var size: CGFloat {
            switch self {
            case .hero: 44
            case .display: 32
            case .title: 22
            case .headline: 15
            case .body: 14
            case .callout: 13
            case .caption: 11
            case .label: 11
            case .numeral(let s): s
            }
        }

        var usesDisplayFace: Bool {
            switch self {
            case .hero, .display, .title, .numeral: true
            default: false
            }
        }

        var textStyle: Font.TextStyle {
            switch self {
            case .hero: .largeTitle
            case .display: .largeTitle
            case .title: .title2
            case .headline: .headline
            case .body: .body
            case .callout: .callout
            case .caption: .caption
            case .label: .caption
            case .numeral: .largeTitle
            }
        }
    }

    @MainActor
    func font(_ role: FontRole) -> Font {
        let t = spec.typography
        let size = role.size * CGFloat(min(max(t.textScale, 0.85), 1.5))
        if role.usesDisplayFace {
            var font = Self.font(name: t.displayFontName, design: t.displayDesign, size: size,
                                 weight: Self.weight(t.displayWeight), relativeTo: role.textStyle)
            var isNumeral = false
            if case .numeral = role { isNumeral = true }
            if t.italicDisplay && !isNumeral { font = font.italic() }
            return font
        }
        let weight: Font.Weight
        switch role {
        case .headline: weight = .semibold
        case .label: weight = .semibold
        default: weight = .regular
        }
        return Self.font(name: t.bodyFontName, design: t.bodyDesign, size: size, weight: weight, relativeTo: role.textStyle)
    }

    var uppercaseLabels: Bool { spec.typography.uppercaseLabels }

    @MainActor
    static func font(name: String, design: FontDesignChoice, size: CGFloat, weight: Font.Weight, relativeTo style: Font.TextStyle) -> Font {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty, isInstalled(trimmed) {
            return Font.custom(trimmed, size: size, relativeTo: style).weight(weight)
        }
        return Font.system(size: size, weight: weight, design: swiftUIDesign(design))
    }

    @MainActor private static var installedFonts: [String: Bool] = [:]

    /// Whether a font or font family with this name is installed. Cached,
    /// because fonts are resolved many times per frame.
    @MainActor
    static func isInstalled(_ name: String) -> Bool {
        if let known = installedFonts[name] { return known }
        let found = NSFont(name: name, size: 12) != nil || NSFontManager.shared.availableMembers(ofFontFamily: name) != nil
        installedFonts[name] = found
        return found
    }

    static func swiftUIDesign(_ d: FontDesignChoice) -> Font.Design {
        switch d {
        case .serif: .serif
        case .sansSerif: .default
        case .rounded: .rounded
        case .monospaced: .monospaced
        }
    }

    static func weight(_ w: FontWeightChoice) -> Font.Weight {
        switch w {
        case .regular: .regular
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        }
    }
}

private struct ThemeKey: EnvironmentKey {
    static var defaultValue: ResolvedTheme { .standard }
}

extension EnvironmentValues {
    var theme: ResolvedTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

extension Color {
    /// A color from `#RRGGBB` or `#RRGGBBAA`. Invalid input draws magenta so it's easy to spot.
    init(hex: String) {
        let c = ColorMath.parse(hex) ?? RGBA(red: 1, green: 0, blue: 1)
        self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: c.alpha)
    }

    /// `#RRGGBB[AA]` for this color in sRGB, used by the color pickers in Theme Studio.
    var hexString: String? {
        guard let ns = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        return ColorMath.hex(RGBA(red: Double(ns.redComponent), green: Double(ns.greenComponent),
                                  blue: Double(ns.blueComponent), alpha: Double(ns.alphaComponent)))
    }
}

/// Resolves the theme for the current appearance and puts it in the environment.
struct ThemedModifier: ViewModifier {
    let spec: ThemeSpec
    let accentOverride: String
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let theme = ResolvedTheme(spec: spec, isDark: colorScheme == .dark, accentOverride: accentOverride)
        content
            .environment(\.theme, theme)
            .tint(theme.accent)
            .foregroundStyle(theme.ink)
    }
}

extension View {
    func themed(_ spec: ThemeSpec, accentOverride: String = "") -> some View {
        modifier(ThemedModifier(spec: spec, accentOverride: accentOverride))
    }
}
