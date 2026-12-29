import Foundation

extension ThemeSpec {
    // MARK: Shared dark paper

    /// The stage at night: near-black warm paper, cream text, tan as the accent.
    static func nightPalette(band: String, bandAccent: String) -> ThemePalette {
        ThemePalette(
            background: "#14100D", surface: "#1E1712", surfaceSecondary: "#271E17", ink: "#F7F2EA",
            inkSecondary: "#CBB8A6", inkTertiary: "#9C8A7A", hairline: "#3A2E24", hairlineStrong: "#5A4A3C",
            accent: "#D9BE93", accentHover: "#E4CDA8", accentPressed: "#C8A97E", accentSoft: "#D9BE93",
            onAccent: "#17120F", gold: "#D9BE93", goldButton: "#D9BE93", goldDeep: "#C8A97E", onGold: "#17120F",
            band: band, bandAccent: bandAccent, onBand: "#F7F2EA", bandMuted: "#D9BE93",
            positive: "#7FA88C", warning: "#D46A78", photoOverlay: "#000000BF")
    }

    // MARK: Presets

    /// The default: cream paper, near-black ink, deep burgundy and tan.
    public static let paperAndBurgundy = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000001")!,
        name: "Paper & Burgundy",
        author: Brand.appName,
        light: ThemePalette(
            background: "#F7F2EA", surface: "#EFE6D8", surfaceSecondary: "#E7DCCB", ink: "#17120F",
            inkSecondary: "#5A4F47", inkTertiary: "#786A5D", hairline: "#DCD0BE", hairlineStrong: "#B9A88F",
            accent: "#4A0E18", accentHover: "#5E1622", accentPressed: "#380A12", accentSoft: "#7A2436",
            onAccent: "#F7F2EA", gold: "#C8A97E", goldButton: "#D9BE93", goldDeep: "#A8845A", onGold: "#17120F",
            band: "#17120F", bandAccent: "#4A0E18", onBand: "#F7F2EA", bandMuted: "#D9BE93",
            positive: "#3E6B4F", warning: "#8E1F2F", photoOverlay: "#000000A6"),
        dark: nightPalette(band: "#0C0907", bandAccent: "#3A0B14"),
        copy: ThemeCopy(tagline: "Execution, quietly.")
    )

    /// Warmer linen with an espresso accent.
    public static let linenAndEspresso = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000010")!,
        name: "Linen & Espresso",
        author: Brand.appName,
        light: ThemePalette(
            background: "#FAF6EF", surface: "#F1E9DC", surfaceSecondary: "#E8DDCC", ink: "#1B1511",
            inkSecondary: "#5C5047", inkTertiary: "#7A6B5E", hairline: "#E0D4C2", hairlineStrong: "#BDAA90",
            accent: "#3D2A1E", accentHover: "#4F3727", accentPressed: "#2E1F16", accentSoft: "#6B4A35",
            onAccent: "#FAF6EF", gold: "#CDAE82", goldButton: "#DCC39A", goldDeep: "#A9865B", onGold: "#1B1511",
            band: "#1B1511", bandAccent: "#3D2A1E", onBand: "#FAF6EF", bandMuted: "#DCC39A",
            positive: "#3E6B4F", warning: "#8E1F2F", photoOverlay: "#000000A6"),
        dark: nightPalette(band: "#0C0907", bandAccent: "#2E1F16"),
        copy: ThemeCopy(tagline: "Slow mornings, sharp plans.")
    )

    /// Black and cream only, with tan for the rail.
    public static let inkAndPaper = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000007")!,
        name: "Ink & Paper",
        author: Brand.appName,
        light: ThemePalette(
            background: "#F8F5EF", surface: "#EEE8DE", surfaceSecondary: "#E5DDD0", ink: "#111111",
            inkSecondary: "#4F4A45", inkTertiary: "#6F6860", hairline: "#DAD2C6", hairlineStrong: "#ADA395",
            accent: "#111111", accentHover: "#2A2725", accentPressed: "#000000", accentSoft: "#3D3936",
            onAccent: "#F8F5EF", gold: "#C2AE8F", goldButton: "#D6C4A6", goldDeep: "#9C8669", onGold: "#111111",
            band: "#111111", bandAccent: "#2A2725", onBand: "#F8F5EF", bandMuted: "#D6C4A6",
            positive: "#3E6B4F", warning: "#8E1F2F", photoOverlay: "#000000A6"),
        dark: nightPalette(band: "#0A0A0A", bandAccent: "#1F1C1A"),
        typography: ThemeTypography(displayWeight: .bold),
        copy: ThemeCopy(tagline: "Write it down. Then do it.")
    )

    /// Champagne paper with a cognac accent.
    public static let champagneAndCognac = ThemeSpec(
        id: UUID(uuidString: "6F0C2A10-0000-4000-8000-000000000011")!,
        name: "Champagne & Cognac",
        author: Brand.appName,
        light: ThemePalette(
            background: "#FAF4EA", surface: "#F2E7D6", surfaceSecondary: "#EADCC7", ink: "#1C140E",
            inkSecondary: "#5E4F42", inkTertiary: "#7C6A59", hairline: "#E3D3BC", hairlineStrong: "#C2A985",
            accent: "#5B2C14", accentHover: "#6E3719", accentPressed: "#46210F", accentSoft: "#8A4A28",
            onAccent: "#FAF4EA", gold: "#D2B07A", goldButton: "#E0C595", goldDeep: "#A98650", onGold: "#1C140E",
            band: "#1C140E", bandAccent: "#5B2C14", onBand: "#FAF4EA", bandMuted: "#E0C595",
            positive: "#3E6B4F", warning: "#8E1F2F", photoOverlay: "#000000A6"),
        dark: nightPalette(band: "#0C0907", bandAccent: "#3A1C0D"),
        typography: ThemeTypography(italicDisplay: false),
        copy: ThemeCopy(tagline: "Grace, on schedule.")
    )

    public static let `default` = paperAndBurgundy

    public static let presets: [ThemeSpec] = [paperAndBurgundy, linenAndEspresso, inkAndPaper, champagneAndCognac]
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
            add("Text on paper", p.ink, p.background, 4.5)
            add("Text on deep paper", p.ink, p.surface, 4.5)
            add("Secondary text on paper", p.inkSecondary, p.background, 4.5)
            add("Secondary text on deep paper", p.inkSecondary, p.surface, 4.5)
            add("Quiet text on paper", p.inkTertiary, p.background, 4.5)
            add("Accent on paper", p.accent, p.background, 3)
            add("Button text on accent", p.onAccent, p.accent, 4.5)
            add("Text on tan buttons", p.onGold, p.goldButton, 4.5)
            add("Text on black bands", p.onBand, p.band, 4.5)
            add("Labels on accent bands", p.bandMuted, p.bandAccent, 3)
            add("Deep tan numerals on paper", p.goldDeep, p.background, 3)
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
            for entry in ThemePalette.keyPaths {
                var value = p[keyPath: entry.path]
                color(&value, f[keyPath: entry.path], "\(label) \(entry.label.lowercased())")
                p[keyPath: entry.path] = value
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
