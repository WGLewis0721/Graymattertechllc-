import Foundation

/// Everything about how the app looks, as plain data. A theme is a JSON file
/// that a person can edit in Theme Studio, paste from any AI chat, or share.
/// Decoding is forgiving: any field that is missing or invalid falls back to
/// the default, so a partial theme from an AI still applies cleanly.
public struct ThemeSpec: Codable, Sendable, Hashable, Identifiable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var id: UUID
    public var name: String
    public var author: String
    public var light: ThemePalette
    public var dark: ThemePalette
    public var typography: ThemeTypography
    public var shape: ThemeShape
    public var decorations: ThemeDecorations
    /// Optional SF Symbol per life area, keyed by area (`body`, `business`, …).
    public var areaSymbols: [String: String]
    public var copy: ThemeCopy

    public init(
        id: UUID = UUID(), name: String, author: String = "", light: ThemePalette, dark: ThemePalette,
        typography: ThemeTypography = ThemeTypography(), shape: ThemeShape = ThemeShape(),
        decorations: ThemeDecorations = ThemeDecorations(), areaSymbols: [String: String] = [:],
        copy: ThemeCopy = ThemeCopy()
    ) {
        schemaVersion = ThemeSpec.currentSchemaVersion
        self.id = id
        self.name = name
        self.author = author
        self.light = light
        self.dark = dark
        self.typography = typography
        self.shape = shape
        self.decorations = decorations
        self.areaSymbols = areaSymbols
        self.copy = copy
    }

    public func symbol(for area: LifeArea) -> String {
        let custom = areaSymbols[area.rawValue]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return custom.isEmpty ? area.defaultSymbol : custom
    }
}

/// One appearance's colors, all as hex strings.
///
/// The default theme is cream paper, near-black ink, deep burgundy and tan.
/// Names describe the role, so a theme can recolor the whole app:
/// `background` is the paper, `accent` the burgundy, `gold` the tan.
public struct ThemePalette: Codable, Sendable, Hashable {
    /// The page: cream paper.
    public var background: String
    /// The rare container that can't be avoided: deeper paper.
    public var surface: String
    /// Rails, pressed rows and quiet fills: deeper still.
    public var surfaceSecondary: String
    /// Primary text.
    public var ink: String
    /// Helper lines and secondary text.
    public var inkSecondary: String
    /// Microcopy that is never the only way to learn something.
    public var inkTertiary: String
    /// Hairline rules.
    public var hairline: String
    /// Underlines under answers and stronger rules.
    public var hairlineStrong: String
    /// The one deep color: Continue buttons, today's numeral, progress, checks.
    public var accent: String
    public var accentHover: String
    public var accentPressed: String
    /// A lighter accent for italic accent words on paper.
    public var accentSoft: String
    /// Text and icons drawn on the accent.
    public var onAccent: String
    /// Tan: tab-rail marks, the selection bar, chart secondaries.
    public var gold: String
    /// Tan buttons on dark photographs.
    public var goldButton: String
    /// Darker tan for pillar numbers on paper.
    public var goldDeep: String
    /// Text drawn on tan.
    public var onGold: String
    /// Full-width black chapter bands.
    public var band: String
    /// Full-width burgundy chapter bands.
    public var bandAccent: String
    /// Text on bands.
    public var onBand: String
    /// Italic labels on bands.
    public var bandMuted: String
    public var positive: String
    /// Errors and destructive actions.
    public var warning: String
    /// The scrim over dark photographs, with alpha: `#000000A6`.
    public var photoOverlay: String

    public init(background: String, surface: String, surfaceSecondary: String, ink: String, inkSecondary: String,
                inkTertiary: String, hairline: String, hairlineStrong: String, accent: String, accentHover: String,
                accentPressed: String, accentSoft: String, onAccent: String, gold: String, goldButton: String,
                goldDeep: String, onGold: String, band: String, bandAccent: String, onBand: String, bandMuted: String,
                positive: String, warning: String, photoOverlay: String) {
        self.background = background
        self.surface = surface
        self.surfaceSecondary = surfaceSecondary
        self.ink = ink
        self.inkSecondary = inkSecondary
        self.inkTertiary = inkTertiary
        self.hairline = hairline
        self.hairlineStrong = hairlineStrong
        self.accent = accent
        self.accentHover = accentHover
        self.accentPressed = accentPressed
        self.accentSoft = accentSoft
        self.onAccent = onAccent
        self.gold = gold
        self.goldButton = goldButton
        self.goldDeep = goldDeep
        self.onGold = onGold
        self.band = band
        self.bandAccent = bandAccent
        self.onBand = onBand
        self.bandMuted = bandMuted
        self.positive = positive
        self.warning = warning
        self.photoOverlay = photoOverlay
    }

    /// Every color with its JSON key, for editors and the sanitizer.
    public static var keyPaths: [(key: String, label: String, path: WritableKeyPath<ThemePalette, String>)] { [
        ("background", "Paper", \.background),
        ("surface", "Deep paper", \.surface),
        ("surfaceSecondary", "Rail paper", \.surfaceSecondary),
        ("ink", "Ink", \.ink),
        ("inkSecondary", "Secondary ink", \.inkSecondary),
        ("inkTertiary", "Quiet ink", \.inkTertiary),
        ("hairline", "Hairline", \.hairline),
        ("hairlineStrong", "Strong hairline", \.hairlineStrong),
        ("accent", "Accent", \.accent),
        ("accentHover", "Accent hover", \.accentHover),
        ("accentPressed", "Accent pressed", \.accentPressed),
        ("accentSoft", "Soft accent", \.accentSoft),
        ("onAccent", "Text on accent", \.onAccent),
        ("gold", "Tan", \.gold),
        ("goldButton", "Tan button", \.goldButton),
        ("goldDeep", "Deep tan", \.goldDeep),
        ("onGold", "Text on tan", \.onGold),
        ("band", "Black band", \.band),
        ("bandAccent", "Accent band", \.bandAccent),
        ("onBand", "Text on bands", \.onBand),
        ("bandMuted", "Band labels", \.bandMuted),
        ("positive", "Positive", \.positive),
        ("warning", "Warning", \.warning),
        ("photoOverlay", "Photo scrim", \.photoOverlay)
    ] }
}

public enum FontDesignChoice: String, Codable, Sendable, CaseIterable {
    case serif, sansSerif, rounded, monospaced

    public var displayName: String {
        switch self {
        case .serif: "Serif (New York)"
        case .sansSerif: "Sans serif (SF Pro)"
        case .rounded: "Rounded (SF Rounded)"
        case .monospaced: "Monospaced (SF Mono)"
        }
    }
}

public enum FontWeightChoice: String, Codable, Sendable, CaseIterable {
    case regular, medium, semibold, bold, heavy, black
}

public struct ThemeTypography: Codable, Sendable, Hashable {
    /// Headlines, numerals and hero text.
    public var displayDesign: FontDesignChoice
    /// Name of an installed font family for headlines. Empty uses `displayDesign`.
    public var displayFontName: String
    public var displayWeight: FontWeightChoice
    /// Body and interface text.
    public var bodyDesign: FontDesignChoice
    /// Name of an installed font family for body text. Empty uses `bodyDesign`.
    public var bodyFontName: String
    /// Multiplies every text size. 0.85...1.5.
    public var textScale: Double
    /// Sets every headline in italic. The default keeps italic for accent words.
    public var italicDisplay: Bool
    /// Letterspaced capitals for small labels. The default is quiet sentence case.
    public var uppercaseLabels: Bool

    public init(displayDesign: FontDesignChoice = .serif, displayFontName: String = "",
                displayWeight: FontWeightChoice = .semibold, bodyDesign: FontDesignChoice = .sansSerif,
                bodyFontName: String = "", textScale: Double = 1, italicDisplay: Bool = false,
                uppercaseLabels: Bool = false) {
        self.displayDesign = displayDesign
        self.displayFontName = displayFontName
        self.displayWeight = displayWeight
        self.bodyDesign = bodyDesign
        self.bodyFontName = bodyFontName
        self.textScale = textScale
        self.italicDisplay = italicDisplay
        self.uppercaseLabels = uppercaseLabels
    }
}

public enum CardStyle: String, Codable, Sendable, CaseIterable {
    /// Surface fill with a hairline border.
    case outlined
    /// Surface fill, no border.
    case filled
    /// No fill, border only: the most print-like.
    case flat
}

public enum Density: String, Codable, Sendable, CaseIterable {
    case compact, regular, airy

    /// Multiplier on the 8-point spacing grid.
    public var spacingScale: Double {
        switch self {
        case .compact: 0.75
        case .regular: 1
        case .airy: 1.35
        }
    }
}

public struct ThemeShape: Codable, Sendable, Hashable {
    /// Corner radius for the few containers, in points. 0...32. Buttons never
    /// go above 2, whatever this says: they stay rectangular.
    public var cornerRadius: Double
    /// Border width in points. 0...4.
    public var borderWidth: Double
    public var cardStyle: CardStyle
    public var density: Density

    public init(cornerRadius: Double = 0, borderWidth: Double = 1, cardStyle: CardStyle = .flat,
                density: Density = .regular) {
        self.cornerRadius = cornerRadius
        self.borderWidth = borderWidth
        self.cardStyle = cardStyle
        self.density = density
    }
}

public enum PatternChoice: String, Codable, Sendable, CaseIterable {
    case none, dots, grid, lines, hearts, stars, sparkles, flowers, checkers, waves

    public var displayName: String {
        switch self {
        case .none: "None"
        case .dots: "Polka dots"
        case .grid: "Grid paper"
        case .lines: "Ruled lines"
        case .hearts: "Hearts"
        case .stars: "Stars"
        case .sparkles: "Sparkles"
        case .flowers: "Flowers"
        case .checkers: "Checkers"
        case .waves: "Waves"
        }
    }
}

public enum CelebrationChoice: String, Codable, Sendable, CaseIterable {
    case none, confetti, hearts, sparkles, stars, flowers
}

public enum StickerPlacement: String, Codable, Sendable, CaseIterable {
    case topLeading, top, topTrailing, bottomLeading, bottom, bottomTrailing
}

/// A decoration drawn over a section's background. Purely visual: it never
/// takes clicks and is hidden from VoiceOver.
public struct ThemeSticker: Codable, Sendable, Hashable, Identifiable {
    public var id: UUID
    /// An emoji or short text ("🎀", "✨"), or an SF Symbol as `sf:heart.fill`.
    public var content: String
    public var placement: StickerPlacement
    /// Sections the sticker appears in (`today`, `define`, `build`, `execute`,
    /// `budget`, `review`, `settings`). Empty means every section.
    public var sections: [String]
    /// Size in points. 12...200.
    public var size: Double
    /// Rotation in degrees. -180...180.
    public var rotation: Double
    /// 0...1.
    public var opacity: Double
    /// Tint for SF Symbol stickers. Empty uses the accent color.
    public var color: String

    public init(id: UUID = UUID(), content: String, placement: StickerPlacement = .topTrailing, sections: [String] = [],
                size: Double = 48, rotation: Double = 0, opacity: Double = 0.9, color: String = "") {
        self.id = id
        self.content = content
        self.placement = placement
        self.sections = sections
        self.size = size
        self.rotation = rotation
        self.opacity = opacity
        self.color = color
    }

    public var symbolName: String? {
        content.hasPrefix("sf:") ? String(content.dropFirst(3)) : nil
    }

    public func appears(in section: String) -> Bool {
        sections.isEmpty || sections.contains(section)
    }
}

public struct ThemeDecorations: Codable, Sendable, Hashable {
    public var pattern: PatternChoice
    /// Pattern color. Empty uses the accent color.
    public var patternColor: String
    /// 0...0.5. Keep it low so text stays readable.
    public var patternOpacity: Double
    /// 0.5...3.
    public var patternScale: Double
    public var stickers: [ThemeSticker]
    /// Off by default: the planner celebrates quietly, with the check drawing in.
    public var celebration: CelebrationChoice
    /// Shown beside section titles. Empty for none.
    public var headerEmoji: String

    public init(pattern: PatternChoice = .none, patternColor: String = "", patternOpacity: Double = 0.06,
                patternScale: Double = 1, stickers: [ThemeSticker] = [], celebration: CelebrationChoice = .none,
                headerEmoji: String = "") {
        self.pattern = pattern
        self.patternColor = patternColor
        self.patternOpacity = patternOpacity
        self.patternScale = patternScale
        self.stickers = stickers
        self.celebration = celebration
        self.headerEmoji = headerEmoji
    }
}

/// Small pieces of interface copy a theme may personalize.
public struct ThemeCopy: Codable, Sendable, Hashable {
    /// Under the plan title in the sidebar. Empty hides it.
    public var tagline: String
    /// The Today header greeting. Empty uses a time-of-day greeting.
    public var greeting: String
    /// Shown briefly when every action for the day is done.
    public var celebrationMessage: String

    public init(tagline: String = "", greeting: String = "", celebrationMessage: String = "Every action done. Rest well.") {
        self.tagline = tagline
        self.greeting = greeting
        self.celebrationMessage = celebrationMessage
    }
}

/// The app's sections, as used in sticker filters.
public enum AppSectionID: String, CaseIterable, Sendable, Codable {
    case today, contents, define, build, execute, budget, review, settings
}
