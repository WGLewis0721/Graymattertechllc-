import Foundation

// Forgiving decoding for themes. A theme written by hand or by an AI may
// leave fields out, use a string where a number belongs, or name a color
// badly. None of that should stop it from applying: every field falls back
// to its default, and `sanitized()` reports what it fixed.

extension KeyedDecodingContainer {
    func lenient<T: Decodable>(_ type: T.Type, _ key: Key, _ fallback: T) -> T {
        (try? decodeIfPresent(type, forKey: key)) ?? fallback
    }

    func lenientDouble(_ key: Key, _ fallback: Double) -> Double {
        if let v = try? decodeIfPresent(Double.self, forKey: key) { return v }
        if let s = try? decodeIfPresent(String.self, forKey: key), let v = Double(s) { return v }
        return fallback
    }

    func lenientBool(_ key: Key, _ fallback: Bool) -> Bool {
        if let v = try? decodeIfPresent(Bool.self, forKey: key) { return v }
        if let s = try? decodeIfPresent(String.self, forKey: key) {
            switch s.lowercased() {
            case "true", "yes", "1", "on": return true
            case "false", "no", "0", "off": return false
            default: break
            }
        }
        return fallback
    }

    func lenientEnum<T: RawRepresentable & Decodable>(_ type: T.Type, _ key: Key, _ fallback: T) -> T where T.RawValue == String {
        guard let raw = try? decodeIfPresent(String.self, forKey: key) else { return fallback }
        if let exact = T(rawValue: raw) { return exact }
        let squashed = raw.replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
            .lowercased()
        return lenientEnumMatch(type, squashed) ?? fallback
    }
}

/// Matches the spellings an AI might use for an enum value: any case, with
/// spaces, dashes or underscores, or a few common synonyms.
func lenientEnumMatch<T: RawRepresentable>(_ type: T.Type, _ squashed: String) -> T? where T.RawValue == String {
    if let v = T(rawValue: squashed) { return v }
    let camel: [String: String] = [
        "sansserif": "sansSerif", "topleading": "topLeading", "toptrailing": "topTrailing",
        "bottomleading": "bottomLeading", "bottomtrailing": "bottomTrailing", "topleft": "topLeading",
        "topright": "topTrailing", "bottomleft": "bottomLeading", "bottomright": "bottomTrailing",
        "sans": "sansSerif", "mono": "monospaced", "polkadots": "dots", "semi": "semibold"
    ]
    if let mapped = camel[squashed], let v = T(rawValue: mapped) { return v }
    return nil
}

/// Every field optional, so a partial palette can be laid over a full one.
/// Unknown keys (such as the `areas` colors of older themes) are ignored.
struct PartialPalette: Decodable {
    var values: [String: String] = [:]

    private struct AnyKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        for key in c.allKeys {
            if let value = try? c.decode(String.self, forKey: key) {
                values[key.stringValue] = value
            }
        }
    }

    func laid(over base: ThemePalette) -> ThemePalette {
        var p = base
        for entry in ThemePalette.keyPaths {
            if let value = values[entry.key] { p[keyPath: entry.path] = value }
        }
        // Older themes only named an accent: keep its hover and pressed states in step.
        if let accent = values["accent"], ColorMath.isValidHex(accent) {
            if values["accentHover"] == nil { p.accentHover = ColorMath.lighten(accent, by: 0.12) }
            if values["accentPressed"] == nil { p.accentPressed = ColorMath.darken(accent, by: 0.12) }
            if values["accentSoft"] == nil { p.accentSoft = ColorMath.lighten(accent, by: 0.25) }
            if values["bandAccent"] == nil { p.bandAccent = accent }
        }
        return p
    }
}

extension ThemeSpec {
    private enum Keys: String, CodingKey {
        case schemaVersion, id, name, author, light, dark, typography, shape, decorations, areaSymbols, copy
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let base = ThemeSpec.default
        schemaVersion = ThemeSpec.currentSchemaVersion
        id = c.lenient(UUID.self, .id, UUID())
        name = c.lenient(String.self, .name, "My theme")
        author = c.lenient(String.self, .author, "")
        let partialLight = try? c.decodeIfPresent(PartialPalette.self, forKey: .light)
        let partialDark = try? c.decodeIfPresent(PartialPalette.self, forKey: .dark)
        light = partialLight?.laid(over: base.light) ?? base.light
        if let partialDark {
            dark = partialDark.laid(over: base.dark)
        } else if partialLight != nil {
            dark = ThemeSpec.derivedDark(from: light)
        } else {
            dark = base.dark
        }
        typography = c.lenient(ThemeTypography.self, .typography, ThemeTypography())
        shape = c.lenient(ThemeShape.self, .shape, ThemeShape())
        decorations = c.lenient(ThemeDecorations.self, .decorations, ThemeDecorations())
        areaSymbols = c.lenient([String: String].self, .areaSymbols, [:])
        copy = c.lenient(ThemeCopy.self, .copy, ThemeCopy())
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(author, forKey: .author)
        try c.encode(light, forKey: .light)
        try c.encode(dark, forKey: .dark)
        try c.encode(typography, forKey: .typography)
        try c.encode(shape, forKey: .shape)
        try c.encode(decorations, forKey: .decorations)
        try c.encode(areaSymbols, forKey: .areaSymbols)
        try c.encode(copy, forKey: .copy)
    }

    /// A dark palette built from a light one: the default dark paper with the
    /// light theme's tan as the accent, so buttons and checks stay visible.
    public static func derivedDark(from light: ThemePalette) -> ThemePalette {
        var dark = ThemeSpec.default.dark
        if ColorMath.isValidHex(light.gold) {
            let tan = ColorMath.lighten(light.gold, by: 0.15)
            dark.accent = tan
            dark.accentHover = ColorMath.lighten(tan, by: 0.12)
            dark.accentPressed = light.gold
            dark.accentSoft = tan
            dark.onAccent = ColorMath.readableInk(on: tan)
            dark.gold = tan
            dark.goldButton = tan
            dark.bandMuted = tan
        }
        if ColorMath.isValidHex(light.accent) {
            dark.bandAccent = ColorMath.darken(light.accent, by: 0.2)
        }
        return dark
    }
}

extension ThemeTypography {
    private enum Keys: String, CodingKey {
        case displayDesign, displayFontName, displayWeight, bodyDesign, bodyFontName, textScale, italicDisplay, uppercaseLabels
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let d = ThemeTypography()
        self.init(
            displayDesign: c.lenientEnum(FontDesignChoice.self, .displayDesign, d.displayDesign),
            displayFontName: c.lenient(String.self, .displayFontName, d.displayFontName),
            displayWeight: c.lenientEnum(FontWeightChoice.self, .displayWeight, d.displayWeight),
            bodyDesign: c.lenientEnum(FontDesignChoice.self, .bodyDesign, d.bodyDesign),
            bodyFontName: c.lenient(String.self, .bodyFontName, d.bodyFontName),
            textScale: c.lenientDouble(.textScale, d.textScale),
            italicDisplay: c.lenientBool(.italicDisplay, d.italicDisplay),
            uppercaseLabels: c.lenientBool(.uppercaseLabels, d.uppercaseLabels)
        )
    }
}

extension ThemeShape {
    private enum Keys: String, CodingKey { case cornerRadius, borderWidth, cardStyle, density }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let d = ThemeShape()
        self.init(
            cornerRadius: c.lenientDouble(.cornerRadius, d.cornerRadius),
            borderWidth: c.lenientDouble(.borderWidth, d.borderWidth),
            cardStyle: c.lenientEnum(CardStyle.self, .cardStyle, d.cardStyle),
            density: c.lenientEnum(Density.self, .density, d.density)
        )
    }
}

extension ThemeDecorations {
    private enum Keys: String, CodingKey {
        case pattern, patternColor, patternOpacity, patternScale, stickers, celebration, headerEmoji
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let d = ThemeDecorations()
        var stickers: [ThemeSticker] = []
        if var list = try? c.nestedUnkeyedContainer(forKey: .stickers) {
            while !list.isAtEnd {
                if let sticker = try? list.decode(ThemeSticker.self) {
                    stickers.append(sticker)
                } else {
                    _ = try? list.decode(DiscardedValue.self)
                }
            }
        }
        self.init(
            pattern: c.lenientEnum(PatternChoice.self, .pattern, d.pattern),
            patternColor: c.lenient(String.self, .patternColor, d.patternColor),
            patternOpacity: c.lenientDouble(.patternOpacity, d.patternOpacity),
            patternScale: c.lenientDouble(.patternScale, d.patternScale),
            stickers: stickers,
            celebration: c.lenientEnum(CelebrationChoice.self, .celebration, d.celebration),
            headerEmoji: c.lenient(String.self, .headerEmoji, d.headerEmoji)
        )
    }
}

/// Consumes one JSON value of any shape so a bad array element can be skipped.
private struct DiscardedValue: Decodable {
    init(from decoder: Decoder) throws {}
}

extension ThemeSticker {
    private enum Keys: String, CodingKey { case id, content, emoji, symbol, placement, sections, size, rotation, opacity, color }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let d = ThemeSticker(content: "✨")
        var content = c.lenient(String.self, .content, "")
        if content.isEmpty { content = c.lenient(String.self, .emoji, "") }
        if content.isEmpty, let symbol = try? c.decodeIfPresent(String.self, forKey: .symbol), !symbol.isEmpty {
            content = "sf:" + symbol
        }
        guard !content.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .content, in: c, debugDescription: "A sticker needs content")
        }
        self.init(
            id: c.lenient(UUID.self, .id, UUID()),
            content: content,
            placement: c.lenientEnum(StickerPlacement.self, .placement, d.placement),
            sections: c.lenient([String].self, .sections, []),
            size: c.lenientDouble(.size, d.size),
            rotation: c.lenientDouble(.rotation, d.rotation),
            opacity: c.lenientDouble(.opacity, d.opacity),
            color: c.lenient(String.self, .color, "")
        )
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Keys.self)
        try c.encode(id, forKey: .id)
        try c.encode(content, forKey: .content)
        try c.encode(placement, forKey: .placement)
        try c.encode(sections, forKey: .sections)
        try c.encode(size, forKey: .size)
        try c.encode(rotation, forKey: .rotation)
        try c.encode(opacity, forKey: .opacity)
        try c.encode(color, forKey: .color)
    }
}

extension ThemeCopy {
    private enum Keys: String, CodingKey { case tagline, greeting, celebrationMessage }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let d = ThemeCopy()
        self.init(
            tagline: c.lenient(String.self, .tagline, d.tagline),
            greeting: c.lenient(String.self, .greeting, d.greeting),
            celebrationMessage: c.lenient(String.self, .celebrationMessage, d.celebrationMessage)
        )
    }
}
