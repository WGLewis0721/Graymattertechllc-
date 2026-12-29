import Foundation

/// Prompts that let the user hand customization to the AI of their choice.
///
/// Two paths:
/// - `chatThemePrompt`: paste into any chat assistant (no API key, no code).
///   The assistant answers with theme JSON, which the user pastes back into
///   Theme Studio.
/// - `codingAgentPrompt`: paste into a coding agent working in the source
///   folder, for changes a theme can't express (new screens, layouts, fields).
public enum CustomizationPrompts {
    public static let themeSchema = """
    THEME JSON SCHEMA (every field is optional; anything left out keeps its default)
    {
      "name": string,                       // what to call this theme
      "author": string,
      "light": Palette,                     // colors for Light Mode
      "dark": Palette,                      // colors for Dark Mode (if left out, it is derived from "light")
      "typography": {
        "displayDesign": "serif" | "sansSerif" | "rounded" | "monospaced",   // headlines and big numbers
        "displayFontName": string,          // an installed Mac font family, e.g. "Didot", "Georgia", "Avenir Next"; "" = system
        "displayWeight": "regular" | "medium" | "semibold" | "bold" | "heavy" | "black",
        "bodyDesign": "serif" | "sansSerif" | "rounded" | "monospaced",
        "bodyFontName": string,             // "" = system
        "textScale": number,                // 0.85 to 1.5, 1 = normal size
        "italicDisplay": boolean,           // every headline in italic (default false: italic is kept for accent words)
        "uppercaseLabels": boolean          // small labels in letterspaced capitals (default false: quiet sentence case)
      },
      "shape": {
        "cornerRadius": number,             // 0 to 32 points for the few containers (0 = default). Buttons stay rectangular (2 at most).
        "borderWidth": number,              // 0 to 4 points
        "cardStyle": "outlined" | "filled" | "flat",   // default "flat": content sits on paper, separated by hairlines
        "density": "compact" | "regular" | "airy"
      },
      "decorations": {
        "pattern": "none" | "dots" | "grid" | "lines" | "hearts" | "stars" | "sparkles" | "flowers" | "checkers" | "waves",
        "patternColor": hex,                // "" = the accent color
        "patternOpacity": number,           // 0 to 0.5; keep it at or under 0.1 so text stays readable
        "patternScale": number,             // 0.5 to 3
        "stickers": [ {
          "content": string,                // one emoji like "🎀", or an SF Symbol written "sf:heart.fill"
          "placement": "topLeading" | "top" | "topTrailing" | "bottomLeading" | "bottom" | "bottomTrailing",
          "sections": [string],             // any of "today","contents","define","build","execute","budget","review","settings"; [] = all
          "size": number,                   // 12 to 200 points
          "rotation": number,               // -180 to 180 degrees
          "opacity": number,                // 0 to 1
          "color": hex                      // tint for sf: stickers; "" = accent
        } ],                                // up to 24 stickers
        "celebration": "none" | "confetti" | "hearts" | "sparkles" | "stars" | "flowers",   // default "none"; plays when every action is done
        "headerEmoji": string               // one emoji shown beside section titles, or ""
      },
      "areaSymbols": { "body": sfSymbol, "business": sfSymbol, "brand": sfSymbol, "brain": sfSymbol, "bank": sfSymbol, "being": sfSymbol },
      "copy": {
        "tagline": string,                  // under the plan title, up to 80 characters
        "greeting": string,                 // replaces "Good morning" on Today, up to 60 characters
        "celebrationMessage": string        // shown when every action for the day is done
      }
    }

    Palette = {
      "background": hex,        // the paper
      "surface": hex,           // deeper paper for the rare container
      "surfaceSecondary": hex,  // rails and quiet fills
      "ink": hex,               // main text
      "inkSecondary": hex,      // helper lines
      "inkTertiary": hex,       // quiet microcopy
      "hairline": hex,          // rules between rows
      "hairlineStrong": hex,    // underlines under answers
      "accent": hex,            // the one deep color: Continue buttons, today's date, progress, checks
      "accentHover": hex, "accentPressed": hex,
      "accentSoft": hex,        // italic accent words on paper
      "onAccent": hex,          // text on the accent
      "gold": hex,              // tan: tab rail, selection bar, chart secondaries
      "goldButton": hex,        // tan buttons on dark photographs
      "goldDeep": hex,          // pillar numbers on paper
      "onGold": hex,            // text on tan
      "band": hex,              // full-width black chapter bands
      "bandAccent": hex,        // full-width accent chapter bands
      "onBand": hex,            // text on bands
      "bandMuted": hex,         // italic labels on bands
      "positive": hex,
      "warning": hex,
      "photoOverlay": hex       // the scrim over dark photographs, with alpha, e.g. "#000000A6"
    }
    hex = "#RRGGBB"
    """

    public static let accessibilityRules = """
    RULES THE APP CHECKS (please meet them so the theme stays readable):
    - "ink", "inkSecondary" and "inkTertiary" need at least 4.5:1 contrast against "background"; "ink" and "inkSecondary" also against "surface".
    - "accent" needs at least 3:1 against "background", and "onAccent" at least 4.5:1 against "accent".
    - "onGold" needs 4.5:1 against "goldButton"; "onBand" 4.5:1 against "band"; "bandMuted" 3:1 against "bandAccent".
    - "goldDeep" needs 3:1 against "background" (it is used for large numerals only).
    - Do these for BOTH "light" and "dark". In dark, "accent" is usually the tan so it reads on dark paper.
    - Keep patternOpacity at or under 0.1. Decorations are drawn behind and around content, never over text.
    """

    /// A complete prompt for any chat assistant. The reply is theme JSON.
    public static func chatThemePrompt(vibe: String, current: ThemeSpec) -> String {
        let wish = vibe.trimmingCharacters(in: .whitespacesAndNewlines)
        return """
        You are helping me restyle \(Brand.appName), a Mac planner app for my year. It is themed with a single JSON file. Design a new theme for me.

        WHAT I WANT:
        \(wish.isEmpty ? "Surprise me: something luxurious, feminine and editorial (fashion-magazine serif, warm paper, one deep accent) that still feels calm to plan in every day." : wish)

        \(themeSchema)

        \(accessibilityRules)

        MY CURRENT THEME (change whatever you need, keep what fits):
        \(current.jsonString())

        Reply with ONLY the JSON object for the new theme: no explanation, no Markdown. I will paste your reply into the app's Theme Studio.
        """
    }

    /// The system prompt the app uses when it generates a theme itself with the user's own API key.
    public static let themeSystemPrompt = """
    You design themes for \(Brand.appName), a macOS planner. You answer with one JSON object that follows the schema the user gives you and nothing else.
    """

    public static func themeUserPrompt(vibe: String, current: ThemeSpec) -> String {
        """
        Design a theme for this request: \(vibe)

        \(themeSchema)

        \(accessibilityRules)

        Current theme for reference:
        \(current.jsonString())

        Answer with only the JSON object.
        """
    }

    /// A prompt for a coding agent (Claude Code, Codex, Cursor and others)
    /// opened in the project folder.
    public static func codingAgentPrompt(request: String) -> String {
        let wish = request.trimmingCharacters(in: .whitespacesAndNewlines)
        return """
        I want to customize my copy of \(Brand.appName), a native macOS planner app (Swift, SwiftUI, SwiftData). You are working in its source folder.

        WHAT I WANT:
        \(wish.isEmpty ? "(describe the change here)" : wish)

        BEFORE YOU CHANGE ANYTHING
        1. Read yearos/AGENTS.md. It explains the folders, the theme system, the data model and the rules below in more detail.
        2. If what I want is only colors, fonts, corners, patterns, stickers, celebrations or interface copy, do NOT edit Swift code: write a theme JSON file into yearos/Themes/ (schema in yearos/AGENTS.md) and tell me to import it in Settings → Appearance → Theme Studio. Themes can't break the app.
        3. Otherwise, make the smallest change that does it.

        RULES
        - Keep the app working with AI turned off, with no account and with no network.
        - Read colors and fonts from the theme (`@Environment(\\.theme)`), never hard-code them, so my themes keep working.
        - Keep every control usable with the keyboard and labeled for VoiceOver. Decorations must be `.accessibilityHidden(true)` and `.allowsHitTesting(false)`.
        - Data: if you add a stored property to a SwiftData model, give it a default value. If you rename or remove one, add a new schema version and migration stage in yearos/YearOS/Models/Schema.swift instead of editing the old one, or my saved plan won't open.
        - Keep files under about 600 lines. Put new screens in yearos/YearOS/Features/<Section>/.
        - Pure logic (math, parsing, dates) goes in yearos/YearOSCore with a unit test.

        WHEN YOU'RE DONE
        - Run `swift test` in yearos/YearOSCore.
        - Run `xcodebuild -project yearos/YearOS.xcodeproj -scheme YearOS -destination 'platform=macOS' build test` and fix anything that fails.
        - Tell me in plain words what changed and how to see it in the app.
        """
    }
}
