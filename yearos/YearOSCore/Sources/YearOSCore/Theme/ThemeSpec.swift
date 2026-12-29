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

public struct AreaPalette: Codable, Sendable, Hashable {
    public var body: String
    public var business: String
    public var brain: String
    public var bank: String
    public var being: String

    public init(body: String, business: String, brain: String, bank: String, being: String) {
        self.body = body
        self.business = business
        self.brain = brain
        self.bank = bank
        self.being = being
    }

    public subscript(area: LifeArea) -> String {
        get {
            switch area {
            case .body: body
            case .business: business
            case .brain: brain
            case .bank: bank
            case .being: being
            }
        }
        set {
            switch area {
            case .body: body = newValue
            case .business: business = newValue
            case .brain: brain = newValue
            case .bank: bank = newValue
            case .being: being = newValue
            }
        }
    }
}

/// One appearance's colors, all as hex strings.
public struct ThemePalette: Codable, Sendable, Hashable {
    /// Window background.
    public var background: String
    /// Cards and panels.
    public var surface: String
    /// Secondary panels, table stripes, inputs.
    public var surfaceSecondary: String
    /// Primary text.
    public var ink: String
    /// Secondary text.
    public var inkSecondary: String
    /// Hairline borders and dividers.
    public var hairline: String
    /// The one saturated brand color: buttons, selection, rings.
    public var accent: String
    /// Text and icons drawn on top of `accent`.
    public var onAccent: String
    public var positive: String
    public var warning: String
    public var areas: AreaPalette

    public init(background: String, surface: String, surfaceSecondary: String, ink: String, inkSecondary: String,
                hairline: String, accent: String, onAccent: String, positive: String, warning: String,
                areas: AreaPalette) {
        self.background = background
        self.surface = surface
        self.surfaceSecondary = surfaceSecondary
        self.ink = ink
        self.inkSecondary = inkSecondary
        self.hairline = hairline
        self.accent = accent
        self.onAccent = onAccent
        self.positive = positive
        self.warning = warning
        self.areas = areas
    }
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
    public var italicDisplay: Bool
    public var uppercaseLabels: Bool

    public init(displayDesign: FontDesignChoice = .serif, displayFontName: String = "",
                displayWeight: FontWeightChoice = .bold, bodyDesign: FontDesignChoice = .sansSerif,
                bodyFontName: String = "", textScale: Double = 1, italicDisplay: Bool = false,
                uppercaseLabels: Bool = true) {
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
    /// Card corner radius in points. 0...32.
    public var cornerRadius: Double
    /// Border width in points. 0...4.
    public var borderWidth: Double
    public var cardStyle: CardStyle
    public var density: Density

    public init(cornerRadius: Double = 12, borderWidth: Double = 1, cardStyle: CardStyle = .outlined,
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

public enum CheckboxStyle: String, Codable, Sendable, CaseIterable {
    case circle, square, heart, star

    /// SF Symbols for the unchecked and checked states.
    public var symbols: (off: String, on: String) {
        switch self {
        case .circle: ("circle", "checkmark.circle.fill")
        case .square: ("square", "checkmark.square.fill")
        case .heart: ("heart", "heart.fill")
        case .star: ("star", "star.fill")
        }
    }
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
    public var celebration: CelebrationChoice
    public var checkboxStyle: CheckboxStyle
    /// Shown beside section titles. Empty for none.
    public var headerEmoji: String

    public init(pattern: PatternChoice = .none, patternColor: String = "", patternOpacity: Double = 0.06,
                patternScale: Double = 1, stickers: [ThemeSticker] = [], celebration: CelebrationChoice = .confetti,
                checkboxStyle: CheckboxStyle = .circle, headerEmoji: String = "") {
        self.pattern = pattern
        self.patternColor = patternColor
        self.patternOpacity = patternOpacity
        self.patternScale = patternScale
        self.stickers = stickers
        self.celebration = celebration
        self.checkboxStyle = checkboxStyle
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

    public init(tagline: String = "", greeting: String = "", celebrationMessage: String = "Every action done. That's execution.") {
        self.tagline = tagline
        self.greeting = greeting
        self.celebrationMessage = celebrationMessage
    }
}

/// The app's sections, as used in sticker filters and the sidebar.
public enum AppSectionID: String, CaseIterable, Sendable, Codable {
    case today, define, build, execute, budget, review, settings
}
