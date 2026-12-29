import AppKit
import SwiftUI
import YearOSCore

/// The theme as SwiftUI needs it: colors and fonts for the current
/// appearance. Every view reads this from the environment, so a theme
/// change restyles the whole app at once. Nothing outside DesignSystem
/// names a color or a font size.
struct ResolvedTheme: Sendable {
    let spec: ThemeSpec
    let isDark: Bool
    let palette: ThemePalette

    init(spec: ThemeSpec, isDark: Bool, accentOverride: String = "") {
        self.spec = spec
        self.isDark = isDark
        var p = isDark ? spec.dark : spec.light
        if let override = ColorMath.normalizedHex(accentOverride), !isDark {
            p.accent = override
            p.accentHover = ColorMath.lighten(override, by: 0.12)
            p.accentPressed = ColorMath.darken(override, by: 0.12)
            p.accentSoft = ColorMath.lighten(override, by: 0.25)
            p.onAccent = ColorMath.readableInk(on: override)
            p.bandAccent = override
        }
        palette = p
    }

    static var standard: ResolvedTheme { ResolvedTheme(spec: .default, isDark: false) }

    // MARK: Colors

    /// The paper.
    var background: Color { Color(hex: palette.background) }
    /// Deeper paper for the few containers.
    var surface: Color { Color(hex: palette.surface) }
    var surfaceSecondary: Color { Color(hex: palette.surfaceSecondary) }
    var ink: Color { Color(hex: palette.ink) }
    var inkSecondary: Color { Color(hex: palette.inkSecondary) }
    var inkTertiary: Color { Color(hex: palette.inkTertiary) }
    var hairline: Color { Color(hex: palette.hairline) }
    var hairlineStrong: Color { Color(hex: palette.hairlineStrong) }
    /// Burgundy in light, tan in dark.
    var accent: Color { Color(hex: palette.accent) }
    var accentHover: Color { Color(hex: palette.accentHover) }
    var accentPressed: Color { Color(hex: palette.accentPressed) }
    var accentSoft: Color { Color(hex: palette.accentSoft) }
    var onAccent: Color { Color(hex: palette.onAccent) }
    var gold: Color { Color(hex: palette.gold) }
    var goldButton: Color { Color(hex: palette.goldButton) }
    var goldDeep: Color { Color(hex: palette.goldDeep) }
    var onGold: Color { Color(hex: palette.onGold) }
    var band: Color { Color(hex: palette.band) }
    var bandAccent: Color { Color(hex: palette.bandAccent) }
    var onBand: Color { Color(hex: palette.onBand) }
    var bandMuted: Color { Color(hex: palette.bandMuted) }
    var positive: Color { Color(hex: palette.positive) }
    var warning: Color { Color(hex: palette.warning) }
    var photoOverlay: Color { Color(hex: palette.photoOverlay) }
    /// Always-dark ink for type set on photographs.
    var photoInk: Color { Color(hex: ThemeSpec.default.light.background) }

    /// Pillars are typographic, not color-coded: every pillar shares the deep tan.
    func color(_ area: LifeArea) -> Color { goldDeep }
    func symbol(_ area: LifeArea) -> String { spec.symbol(for: area) }

    /// The tab rail's alternating colors: ink, burgundy, tan, deep paper.
    func railColor(_ index: Int) -> Color {
        switch index % 4 {
        case 0: Color(hex: isDark ? spec.dark.surfaceSecondary : spec.light.band)
        case 1: Color(hex: isDark ? spec.dark.bandAccent : spec.light.bandAccent)
        case 2: Color(hex: isDark ? spec.dark.goldDeep : spec.light.gold)
        default: surfaceSecondary
        }
    }

    func railText(_ index: Int) -> Color {
        switch index % 4 {
        case 0, 1: onBand
        case 2: onGold
        default: inkSecondary
        }
    }

    /// Chart series: ink, accent, tan and warm grays only.
    var chartColors: [Color] {
        [ink, accent, gold, inkSecondary, goldDeep, hairlineStrong, accentSoft, inkTertiary]
    }

    var patternColor: Color {
        let hex = spec.decorations.patternColor
        return hex.isEmpty ? accent : Color(hex: hex)
    }

    // MARK: Shape and spacing

    /// Containers: the theme's radius (0 by default).
    var cornerRadius: CGFloat { CGFloat(spec.shape.cornerRadius) }
    /// Buttons stay rectangular: 2 points at most, whatever the theme says.
    var buttonRadius: CGFloat { min(CGFloat(spec.shape.cornerRadius), 2) }
    var borderWidth: CGFloat { max(CGFloat(spec.shape.borderWidth), 0.5) }
    var hairlineWidth: CGFloat { 1 }
    var cardStyle: CardStyle { spec.shape.cardStyle }

    /// The 8-point grid, scaled by the theme's density.
    func space(_ steps: Double = 1) -> CGFloat {
        CGFloat((8 * steps * spec.shape.density.spacingScale).rounded())
    }

    // MARK: Type

    enum FontRole {
        /// Cover headline, 72.
        case cover
        /// Onboarding question, 40.
        case question
        /// Page headline, 32.
        case pageTitle
        /// Identity statement, 28, italic.
        case statement
        /// Section heading, 20.
        case sectionTitle
        /// Statistic numerals, 28.
        case stat
        /// Budget hero numeral, 64.
        case heroNumber
        /// Wordmark: small serif capitals.
        case wordmark
        /// Answers, 16 sans.
        case answer
        /// Identity answers, 18 serif.
        case answerSerif
        /// Body, 13.5.
        case body
        /// Buttons, 13 medium.
        case button
        /// Helper lines, 12.
        case helper
        /// Quiet labels, 11 semibold.
        case label
        /// Microcopy, 10.5.
        case micro

        // Names kept so older views read naturally.
        /// = `question`.
        case hero
        /// = `pageTitle`.
        case display
        /// = `sectionTitle`.
        case title
        /// 14 semibold sans.
        case headline
        /// 13.
        case callout
        /// = `helper`.
        case caption
        /// Serif numerals at any size.
        case numeral(CGFloat)
        /// Serif at any size, for print.
        case printSerif(CGFloat)
        /// Sans at any size, for print and the tab rail.
        case printSans(CGFloat, Font.Weight)

        var size: CGFloat {
            switch self {
            case .cover: 72
            case .question, .hero: 40
            case .pageTitle, .display: 32
            case .statement: 28
            case .sectionTitle, .title: 20
            case .stat: 28
            case .heroNumber: 64
            case .wordmark: 13
            case .answer: 16
            case .answerSerif: 18
            case .body: 13.5
            case .button: 13
            case .helper, .caption: 12
            case .label: 11
            case .micro: 10.5
            case .headline: 14
            case .callout: 13
            case .numeral(let s), .printSerif(let s): s
            case .printSans(let s, _): s
            }
        }

        var usesDisplayFace: Bool {
            switch self {
            case .cover, .question, .hero, .pageTitle, .display, .statement, .sectionTitle, .title, .stat,
                 .heroNumber, .wordmark, .answerSerif, .numeral, .printSerif: true
            default: false
            }
        }

        var weight: Font.Weight {
            switch self {
            case .headline, .label: .semibold
            case .button: .medium
            case .printSans(_, let w): w
            default: .regular
            }
        }

        var textStyle: Font.TextStyle {
            switch self {
            case .cover, .question, .hero, .heroNumber: .largeTitle
            case .pageTitle, .display, .statement, .stat: .title
            case .sectionTitle, .title: .title2
            case .headline: .headline
            case .answer, .answerSerif, .body, .button, .callout: .body
            case .helper, .caption: .callout
            case .label, .micro, .wordmark: .caption
            case .numeral, .printSerif, .printSans: .body
            }
        }
    }

    @MainActor
    func font(_ role: FontRole) -> Font {
        let t = spec.typography
        let size = role.size * CGFloat(min(max(t.textScale, 0.85), 1.5))
        if role.usesDisplayFace {
            let weight: Font.Weight
            switch role {
            case .answerSerif, .statement: weight = .regular
            case .wordmark: weight = .semibold
            default: weight = Self.weight(t.displayWeight)
            }
            var font = Self.font(name: t.displayFontName, design: t.displayDesign, size: size, weight: weight,
                                 relativeTo: role.textStyle)
            if case .statement = role { font = font.italic() }
            if t.italicDisplay, !role.isNumeric { font = font.italic() }
            return font
        }
        return Self.font(name: t.bodyFontName, design: t.bodyDesign, size: size, weight: role.weight, relativeTo: role.textStyle)
    }

    /// The display face in italic, for accent words inside headlines.
    @MainActor
    func italic(_ role: FontRole) -> Font { font(role).italic() }

    /// Letter spacing for the wordmark and any letterspaced labels.
    var wordmarkTracking: CGFloat { 2.4 }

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

extension ResolvedTheme.FontRole {
    var isNumeric: Bool {
        switch self {
        case .numeral, .stat, .heroNumber: true
        default: false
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
    /// A color from `#RRGGBB` or `#RRGGBBAA`. Invalid input draws mid-gray.
    init(hex: String) {
        let c = ColorMath.parse(hex) ?? RGBA(red: 0.5, green: 0.5, blue: 0.5)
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

/// Sets a theme font without reaching for the theme: `.themeFont(.helper)`.
struct ThemedFont: ViewModifier {
    @Environment(\.theme) private var theme
    var role: ResolvedTheme.FontRole

    func body(content: Content) -> some View {
        content.font(theme.font(role))
    }
}

extension View {
    func themeFont(_ role: ResolvedTheme.FontRole) -> some View {
        modifier(ThemedFont(role: role))
    }
}
