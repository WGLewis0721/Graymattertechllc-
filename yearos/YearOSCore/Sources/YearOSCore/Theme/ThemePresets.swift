import Foundation

extension ThemeSpec {
    // MARK: Shared area palettes

    static let vividAreasLight = AreaPalette(body: "#D9480F", business: "#1C6FD1", brain: "#7048E8",
                                             bank: "#2B8A3E", being: "#A86F00")
    static let vividAreasDark = AreaPalette(body: "#FF8A4C", business: "#6AA8FF", brain: "#A78BFA",
                                            bank: "#5BD18B", being: "#F2C94C")

    // MARK: Presets

    /// The default look: warm off-white paper, near-black ink, one magenta accent.
    public static let editorial = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000001")!,
        name: "Editorial Magenta",
        author: Brand.appName,
        light: ThemePalette(
            background: "#FAF6F1", surface: "#FFFFFF", surfaceSecondary: "#F2ECE5", ink: "#17131A",
            inkSecondary: "#5B5359", hairline: "#E4DCD3", accent: "#C2185B", onAccent: "#FFFFFF",
            positive: "#2E7D4F", warning: "#B45309", areas: vividAreasLight),
        dark: ThemePalette(
            background: "#141114", surface: "#1E1A1E", surfaceSecondary: "#28222A", ink: "#F7F1EC",
            inkSecondary: "#BDB2B8", hairline: "#3A3239", accent: "#FF5C9E", onAccent: "#1A0710",
            positive: "#5BD18B", warning: "#F5A524", areas: vividAreasDark),
        typography: ThemeTypography(),
        shape: ThemeShape(),
        decorations: ThemeDecorations(pattern: .none, celebration: .confetti),
        copy: ThemeCopy(tagline: "Execution over wishing.")
    )

    public static let blushBow = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000002")!,
        name: "Blush Bow",
        author: Brand.appName,
        light: ThemePalette(
            background: "#FFF4F7", surface: "#FFFFFF", surfaceSecondary: "#FDE7EE", ink: "#2A1520",
            inkSecondary: "#6E4A5B", hairline: "#F4D3DE", accent: "#C92A76", onAccent: "#FFFFFF",
            positive: "#2E7D4F", warning: "#B45309",
            areas: AreaPalette(body: "#D9480F", business: "#1C6FD1", brain: "#7048E8", bank: "#2B8A3E", being: "#B0427E")),
        dark: ThemePalette(
            background: "#1C1016", surface: "#26161F", surfaceSecondary: "#321D29", ink: "#FFEFF5",
            inkSecondary: "#E0B9CA", hairline: "#4A2C3B", accent: "#FF7EB6", onAccent: "#2A0A18",
            positive: "#5BD18B", warning: "#F5A524",
            areas: AreaPalette(body: "#FF8A4C", business: "#6AA8FF", brain: "#A78BFA", bank: "#5BD18B", being: "#FF9FCB")),
        typography: ThemeTypography(displayDesign: .serif, italicDisplay: true),
        shape: ThemeShape(cornerRadius: 18),
        decorations: ThemeDecorations(
            pattern: .hearts, patternOpacity: 0.06, patternScale: 1,
            stickers: [
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000A1")!, content: "🎀",
                             placement: .topTrailing, size: 56, rotation: 12, opacity: 0.95),
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000A2")!, content: "✨",
                             placement: .bottomLeading, size: 32, rotation: -8, opacity: 0.8)
            ],
            celebration: .hearts, checkboxStyle: .heart, headerEmoji: "🎀"),
        copy: ThemeCopy(tagline: "Soft heart, sharp plan.", celebrationMessage: "Every action done. Look at you go.")
    )

    public static let midnightGlam = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000003")!,
        name: "Midnight Glam",
        author: Brand.appName,
        light: ThemePalette(
            background: "#F7F5FB", surface: "#FFFFFF", surfaceSecondary: "#EEEAF6", ink: "#16132B",
            inkSecondary: "#534E70", hairline: "#DEDAEC", accent: "#6D28D9", onAccent: "#FFFFFF",
            positive: "#15803D", warning: "#B45309", areas: vividAreasLight),
        dark: ThemePalette(
            background: "#0D0B1A", surface: "#17142A", surfaceSecondary: "#211D3A", ink: "#F4F1FF",
            inkSecondary: "#B9B3D9", hairline: "#2E2950", accent: "#E9C46A", onAccent: "#1A1406",
            positive: "#5BD18B", warning: "#F5A524", areas: vividAreasDark),
        typography: ThemeTypography(displayDesign: .serif, displayWeight: .heavy),
        shape: ThemeShape(cornerRadius: 14, cardStyle: .filled),
        decorations: ThemeDecorations(
            pattern: .stars, patternOpacity: 0.07, patternScale: 1.2,
            stickers: [
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000B1")!, content: "sf:moon.stars.fill",
                             placement: .topTrailing, size: 44, rotation: 0, opacity: 0.85)
            ],
            celebration: .stars, checkboxStyle: .star, headerEmoji: "✨"),
        copy: ThemeCopy(tagline: "Main character energy, on schedule.")
    )

    public static let matchaMorning = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000004")!,
        name: "Matcha Morning",
        author: Brand.appName,
        light: ThemePalette(
            background: "#F5F7F0", surface: "#FFFFFF", surfaceSecondary: "#E9EEDF", ink: "#1B2117",
            inkSecondary: "#4F5A47", hairline: "#D9E0CC", accent: "#3F7D58", onAccent: "#FFFFFF",
            positive: "#2E7D4F", warning: "#B45309", areas: vividAreasLight),
        dark: ThemePalette(
            background: "#11150F", surface: "#1A2017", surfaceSecondary: "#232B1F", ink: "#EEF3E8",
            inkSecondary: "#B4C0A8", hairline: "#2F3A29", accent: "#8FD19E", onAccent: "#0E1A11",
            positive: "#8FD19E", warning: "#F5A524", areas: vividAreasDark),
        typography: ThemeTypography(displayDesign: .rounded, displayWeight: .semibold, bodyDesign: .rounded),
        shape: ThemeShape(cornerRadius: 16),
        decorations: ThemeDecorations(
            pattern: .dots, patternOpacity: 0.07,
            stickers: [
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000C1")!, content: "🌿",
                             placement: .topTrailing, size: 44, rotation: -10, opacity: 0.9)
            ],
            celebration: .flowers, checkboxStyle: .circle, headerEmoji: "🍵"),
        copy: ThemeCopy(tagline: "Slow mornings, fast progress.")
    )

    public static let lavenderHaze = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000005")!,
        name: "Lavender Haze",
        author: Brand.appName,
        light: ThemePalette(
            background: "#F8F5FF", surface: "#FFFFFF", surfaceSecondary: "#EFE8FD", ink: "#1F1830",
            inkSecondary: "#5A4F73", hairline: "#E3DAF7", accent: "#7C3AED", onAccent: "#FFFFFF",
            positive: "#2E7D4F", warning: "#B45309", areas: vividAreasLight),
        dark: ThemePalette(
            background: "#130F1E", surface: "#1C1729", surfaceSecondary: "#262036", ink: "#F5F0FF",
            inkSecondary: "#C3B6E2", hairline: "#362D4D", accent: "#C4B5FD", onAccent: "#1B1133",
            positive: "#5BD18B", warning: "#F5A524", areas: vividAreasDark),
        typography: ThemeTypography(displayDesign: .serif, italicDisplay: true),
        shape: ThemeShape(cornerRadius: 20),
        decorations: ThemeDecorations(
            pattern: .sparkles, patternOpacity: 0.08,
            stickers: [
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000D1")!, content: "💜",
                             placement: .topTrailing, size: 40, rotation: 10, opacity: 0.9),
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000D2")!, content: "✨",
                             placement: .bottomTrailing, size: 30, rotation: 0, opacity: 0.8)
            ],
            celebration: .sparkles, checkboxStyle: .circle, headerEmoji: "💜"),
        copy: ThemeCopy(tagline: "Dreamy, but on a deadline.")
    )

    public static let sunsetCitrus = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000006")!,
        name: "Sunset Citrus",
        author: Brand.appName,
        light: ThemePalette(
            background: "#FFF8F1", surface: "#FFFFFF", surfaceSecondary: "#FDEBDA", ink: "#24140A",
            inkSecondary: "#6B4A35", hairline: "#F3DCC6", accent: "#C2410C", onAccent: "#FFFFFF",
            positive: "#2E7D4F", warning: "#9A3412",
            areas: AreaPalette(body: "#B91C1C", business: "#1C6FD1", brain: "#7048E8", bank: "#2B8A3E", being: "#A86F00")),
        dark: ThemePalette(
            background: "#1A110B", surface: "#241811", surfaceSecondary: "#302016", ink: "#FFF3E8",
            inkSecondary: "#E3C2A6", hairline: "#45301F", accent: "#FF9F5A", onAccent: "#2A1305",
            positive: "#5BD18B", warning: "#F5A524", areas: vividAreasDark),
        typography: ThemeTypography(displayDesign: .sansSerif, displayWeight: .black),
        shape: ThemeShape(cornerRadius: 12),
        decorations: ThemeDecorations(
            pattern: .waves, patternOpacity: 0.07,
            stickers: [
                ThemeSticker(id: UUID(uuidString: "6F0C2A10-0000-4000-8000-0000000000E1")!, content: "🍊",
                             placement: .topTrailing, size: 44, rotation: 14, opacity: 0.95)
            ],
            celebration: .confetti, checkboxStyle: .circle, headerEmoji: "☀️"),
        copy: ThemeCopy(tagline: "Golden hour, every hour.")
    )

    public static let inkAndPaper = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000007")!,
        name: "Ink & Paper",
        author: Brand.appName,
        light: ThemePalette(
            background: "#FFFFFF", surface: "#FFFFFF", surfaceSecondary: "#F3F3F3", ink: "#111111",
            inkSecondary: "#555555", hairline: "#D6D6D6", accent: "#111111", onAccent: "#FFFFFF",
            positive: "#2E7D4F", warning: "#9A3412", areas: vividAreasLight),
        dark: ThemePalette(
            background: "#0B0B0B", surface: "#151515", surfaceSecondary: "#1F1F1F", ink: "#F5F5F5",
            inkSecondary: "#A8A8A8", hairline: "#2C2C2C", accent: "#F5F5F5", onAccent: "#0B0B0B",
            positive: "#5BD18B", warning: "#F5A524", areas: vividAreasDark),
        typography: ThemeTypography(displayDesign: .serif, displayWeight: .bold, uppercaseLabels: true),
        shape: ThemeShape(cornerRadius: 4, borderWidth: 1, cardStyle: .flat),
        decorations: ThemeDecorations(pattern: .grid, patternColor: "#888888", patternOpacity: 0.06,
                                      celebration: .none, checkboxStyle: .square),
        copy: ThemeCopy(tagline: "")
    )

    public static let `default` = editorial

    public static let presets: [ThemeSpec] = [
        editorial, blushBow, midnightGlam, matchaMorning, lavenderHaze, sunsetCitrus, inkAndPaper
    ]
}

// MARK: - Contrast and sanitizing

public struct ContrastCheck: Sendable, Hashable, Identifiable {
    public var appearance: String
    public var name: String
    public var ratio: Double
    public var required: Double
    public var passes: Bool { ratio + 0.005 >= required }
    public var id: String { appearance + "." + name }
}

extension ThemeSpec {
    /// WCAG AA checks for both appearances: 4.5:1 for text, 3:1 for the
    /// accent and area colors used as large text and graphics.
    public func contrastReport() -> [ContrastCheck] {
        var checks: [ContrastCheck] = []
        for (label, p) in [("Light", light), ("Dark", dark)] {
            func add(_ name: String, _ a: String, _ b: String, _ required: Double) {
                checks.append(ContrastCheck(appearance: label, name: name, ratio: ColorMath.contrast(a, b), required: required))
            }
            add("Text on background", p.ink, p.background, 4.5)
            add("Text on cards", p.ink, p.surface, 4.5)
            add("Secondary text on background", p.inkSecondary, p.background, 4.5)
            add("Secondary text on cards", p.inkSecondary, p.surface, 4.5)
            add("Accent on background", p.accent, p.background, 3)
            add("Button text on accent", p.onAccent, p.accent, 4.5)
            for area in LifeArea.allCases {
                add("\(area.displayName) color on cards", p.areas[area], p.surface, 3)
            }
        }
        return checks
    }

    public var passesContrast: Bool { contrastReport().allSatisfy(\.passes) }

    /// Clamps every number into range and replaces invalid colors with the
    /// default theme's. Returns the clean theme and a list of what changed.
    public func sanitized() -> (theme: ThemeSpec, fixes: [String]) {
        var t = self
        var fixes: [String] = []
        let base = ThemeSpec.default

        func color(_ value: inout String, _ fallback: String, _ label: String) {
            if let normalized = ColorMath.normalizedHex(value) {
                value = normalized
            } else {
                fixes.append("\(label) “\(value)” isn't a hex color, so the default was used.")
                value = fallback
            }
        }
        func palette(_ p: inout ThemePalette, _ f: ThemePalette, _ label: String) {
            color(&p.background, f.background, "\(label) background")
            color(&p.surface, f.surface, "\(label) surface")
            color(&p.surfaceSecondary, f.surfaceSecondary, "\(label) secondary surface")
            color(&p.ink, f.ink, "\(label) ink")
            color(&p.inkSecondary, f.inkSecondary, "\(label) secondary ink")
            color(&p.hairline, f.hairline, "\(label) hairline")
            color(&p.accent, f.accent, "\(label) accent")
            color(&p.onAccent, f.onAccent, "\(label) on-accent")
            color(&p.positive, f.positive, "\(label) positive")
            color(&p.warning, f.warning, "\(label) warning")
            for area in LifeArea.allCases {
                var v = p.areas[area]
                color(&v, f.areas[area], "\(label) \(area.displayName)")
                p.areas[area] = v
            }
        }
        func clamp(_ value: inout Double, _ range: ClosedRange<Double>, _ label: String) {
            guard value.isFinite else {
                value = range.lowerBound
                fixes.append("\(label) wasn't a number.")
                return
            }
            let clamped = min(max(value, range.lowerBound), range.upperBound)
            if clamped != value {
                fixes.append("\(label) was \(value); it must be between \(range.lowerBound) and \(range.upperBound).")
                value = clamped
            }
        }

        palette(&t.light, base.light, "Light")
        palette(&t.dark, base.dark, "Dark")
        clamp(&t.typography.textScale, 0.85...1.5, "Text scale")
        clamp(&t.shape.cornerRadius, 0...32, "Corner radius")
        clamp(&t.shape.borderWidth, 0...4, "Border width")
        clamp(&t.decorations.patternOpacity, 0...0.5, "Pattern opacity")
        clamp(&t.decorations.patternScale, 0.5...3, "Pattern scale")
        if !t.decorations.patternColor.isEmpty, ColorMath.normalizedHex(t.decorations.patternColor) == nil {
            fixes.append("Pattern color “\(t.decorations.patternColor)” isn't a hex color, so the accent is used.")
            t.decorations.patternColor = ""
        }
        if t.decorations.stickers.count > 24 {
            fixes.append("Only the first 24 stickers are kept.")
            t.decorations.stickers = Array(t.decorations.stickers.prefix(24))
        }
        let known = Set(AppSectionID.allCases.map(\.rawValue))
        for i in t.decorations.stickers.indices {
            var s = t.decorations.stickers[i]
            s.content = String(s.content.trimmingCharacters(in: .whitespacesAndNewlines).prefix(s.content.hasPrefix("sf:") ? 64 : 8))
            if s.content.isEmpty { s.content = "✨" }
            s.sections = s.sections.map { $0.lowercased() }.filter { known.contains($0) }
            clamp(&s.size, 12...200, "Sticker size")
            clamp(&s.rotation, -180...180, "Sticker rotation")
            clamp(&s.opacity, 0...1, "Sticker opacity")
            if !s.color.isEmpty, ColorMath.normalizedHex(s.color) == nil { s.color = "" }
            t.decorations.stickers[i] = s
        }
        t.decorations.headerEmoji = String(t.decorations.headerEmoji.prefix(4))
        t.name = t.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.name.isEmpty { t.name = "My theme" }
        t.copy.tagline = String(t.copy.tagline.prefix(80))
        t.copy.greeting = String(t.copy.greeting.prefix(60))
        t.copy.celebrationMessage = String(t.copy.celebrationMessage.prefix(80))
        t.areaSymbols = t.areaSymbols.filter { LifeArea(rawValue: $0.key) != nil && !$0.value.isEmpty }
        return (t, fixes)
    }

    /// Reads a theme from any text that contains a JSON object, such as a
    /// chat reply with a code fence around it.
    public static func parse(fromText text: String) throws -> (theme: ThemeSpec, fixes: [String]) {
        guard let json = JSONExtractor.firstObject(in: text), let data = json.data(using: .utf8) else {
            throw ThemeParseError.noJSON
        }
        do {
            let decoded = try JSONDecoder().decode(ThemeSpec.self, from: data)
            return decoded.sanitized()
        } catch {
            throw ThemeParseError.invalid(String(describing: error))
        }
    }

    public func jsonString() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(self), let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    /// A copy with a fresh id, for saving an edited preset as the user's own.
    public func duplicated(named newName: String) -> ThemeSpec {
        var copy = self
        copy.id = UUID()
        copy.name = newName
        return copy
    }
}

public enum ThemeParseError: Error, LocalizedError, Equatable {
    case noJSON
    case invalid(String)

    public var errorDescription: String? {
        switch self {
        case .noJSON: "There's no theme JSON in that text. Paste the whole reply, including the { and }."
        case .invalid(let detail): "That theme couldn't be read: \(detail)"
        }
    }
}
