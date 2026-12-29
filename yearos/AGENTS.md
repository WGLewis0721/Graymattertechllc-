# AGENTS.md — working on YearOS with a coding agent

This file is for AI coding agents (Claude Code, Codex, Cursor and others) and for the people who direct them. Read it before you change anything. The person who owns this copy of YearOS wants it to look and work their way. Your job is to make that happen without breaking their saved plan, the accessibility of the app, or its promise to stay private.

## What YearOS is

YearOS is a native macOS planner for one calendar year. It's written in Swift 6 with SwiftUI and SwiftData and targets macOS 14 or later. The user answers six onboarding prompts, and the app turns the answers into:

- annual goals across five life areas (body, business, brain, bank, being)
- quarterly goals, monthly objectives, weekly priorities and daily actions
- a budget that prices the dream life, and a funding strategy that shows the gap

The app is local-first. It has no account and no server, and AI is optional (bring your own key).

## Installing it for someone

```sh
curl -fsSL https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/install.sh | bash
```

- It's non-interactive and needs no sudo.
- The last line of output is `YEAROS_INSTALL_RESULT status=ok version=… path=…`.
- Options: `-s -- --no-launch`, `--dir PATH`, `--version TAG`, `--uninstall`.
- Machine-readable release details are in `releases/latest/download/yearos-release.json`.

Details are in `INSTALL.md`. To publish a new version, publish a GitHub release whose tag starts with `yearos-v`. The release workflow builds it, attaches it, and test-installs it on a clean Mac.

## First decide: theme or code?

Most requests about how the app looks are **theme** changes. Theme changes need **no Swift edits**, and they can't break anything. A theme covers:

- every color, separately for light and dark mode, including the five life-area colors
- headline and body fonts (any installed font family), weight, italic, uppercase labels and text size
- corner radius, border width, card style and spacing density
- background pattern (dots, grid, lines, hearts, stars, sparkles, flowers, checkers, waves), its color, opacity and scale
- stickers (emoji or SF Symbols) pinned to section corners, with size, tilt, fade and which sections they appear in
- the check-off celebration (confetti, hearts, sparkles, stars, flowers) and the checkbox shape (circle, square, heart, star)
- the header emoji, the life-area icons, the tagline, the Today greeting and the "all done" message

**If the request fits that list, write a theme JSON file and stop.**
1. Put it in `yearos/Themes/<name>.json`. The schema is below; `YearOSCore/Sources/YearOSCore/Prompts/CustomizationPrompts.swift` (`themeSchema`) is the source of truth.
2. Tell the user to open it with Theme Studio → Themes → Import theme file…, or to paste its contents into Theme Studio → Ask your AI → step 2.
3. Meet the contrast rules. `ThemeSpec.contrastReport()` checks them, and Theme Studio shows the result:
   - text: 4.5:1 against background and cards
   - accent against the background: 3:1
   - text on the accent: 4.5:1
   - each area color against cards: 3:1

Only edit Swift when the request changes **behavior or structure**: new screens, new fields, new data, new layouts, or new kinds of decoration.

## Build and test

```sh
# Pure logic (fast, runs on macOS or Linux)
swift test --package-path yearos/YearOSCore

# The app, its unit tests and UI tests (macOS with Xcode 16 or later)
xcodebuild -project yearos/YearOS.xcodeproj -scheme YearOS -destination 'platform=macOS' build test
```

Run both before you say you're done. CI (`.github/workflows/yearos-macos.yml`) runs the same commands on a macOS runner.

## Where things live

```
yearos/
  YearOSCore/            Swift package: every rule that doesn't need a screen (tested on Linux and macOS)
    Sources/YearOSCore/
      Brand.swift        The app's name. Change Brand.appName to rename it.
      Domain/            LifeArea, statuses, budget categories and kinds
      Dates/             PlanCalendar (ISO weeks, DST-safe days), ISO8601Millis
      Recurrence/        RecurrenceRule and RecurrenceEngine
      Budget/            BudgetMath: price tag, category totals, monthly summary, funding gap, months to close, CSV
      Search/            SearchIndex
      Onboarding/        OnboardingScript (the six prompts), answers, PlanTemplateGenerator, heuristics
      Archive/           PlanArchive (JSON export schema), ArchiveCodec (validate, repair), ArchiveMerger
      Theme/             ThemeSpec, forgiving decoding, presets, contrast checks
      Prompts/           CustomizationPrompts (AI-chat and coding-agent prompts), PlannerPrompts, JSONExtractor
      QuickAdd/          QuickAddParser ("Run #body tomorrow 7am 30m")
      Stats/             CompletionStats, GoalProgressMath
      Widget/            WidgetSnapshot, AppGroup
    Tests/YearOSCoreTests/
  YearOS/                The app target (every file in this folder is compiled in automatically)
    App/                 YearOSApp (scenes), AppEnvironment (services), WindowCoordinator (per-window state),
                         RootView, MainSplitView (sidebar, toolbar, inspector, sheets), AppCommands (menus), Preferences
    Models/              SwiftData models and Schema.swift (versioned schema and migration plan)
    Services/            PlanOps (every mutation), PlanBuilder, ArchiveService, RecurrenceService, DemoData,
                         SearchService, ThemeStore, AIService, KeychainStore, NotificationService, CalendarService,
                         WidgetSnapshotWriter, ExportService, AttachmentStore, Persistence, PDF/
    DesignSystem/        Theme.swift (ResolvedTheme, fonts, Color(hex:)), Components, Controls, Decorations
    Features/            One folder per section: Onboarding, Today, Define, Build, Execute, Budget, Review,
                         Settings, Customize (Theme Studio), Search, MenuBar, AI
    Resources/           Assets.xcassets (app icon, accent color)
  YearOSWidgets/         Widget extension (reads WidgetSnapshot from the shared app group)
  YearOSTests/           App unit tests (in-memory store)
  YearOSUITests/         UI tests (launch with -uiTesting)
  Config/                Shared.xcconfig (APP_NAME, APP_BUNDLE_ID, DEVELOPMENT_TEAM), entitlements, Info.plists
  Themes/                Example theme files
```

The Xcode project uses **folder-synchronized groups** (Xcode 16). A new `.swift` file under `YearOS/`, `YearOSWidgets/`, `YearOSTests/` or `YearOSUITests/` joins its target automatically, so don't edit `project.pbxproj` to add files.

## Rules

### Style and theming
- Read colors, fonts and spacing from `@Environment(\.theme)` (`ResolvedTheme`): `theme.accent`, `theme.color(area)`, `theme.font(.title)` and `theme.space(2)`. Never hard-code a color or a font size in a feature view, or the user's themes stop working.
- Use the design-system pieces: `.card()`, `SectionHeading`, `GroupLabel`, `AreaBadge`, `ProgressRing`, `ProgressBar`, `BigNumber`, `CheckButton`, `InlineAddField`, `EditorialTextField`, `MoneyField`, `AccentButtonStyle` and `QuietButtonStyle`.
- To add a **new theme option**, update all of these together:
  1. add a field to `ThemeSpec` (or one of its parts) with a default
  2. decode it leniently in `ThemeDecoding.swift`
  3. clamp it in `sanitized()`
  4. describe it in `CustomizationPrompts.themeSchema`
  5. add a control in `Features/Customize/ThemeStudioControls.swift`
  6. use it through `ResolvedTheme`
  7. add a test in `ThemeAndPromptTests.swift`

### Data
- Change data only through `PlanOps` (or `PlanBuilder` for onboarding answers), so timestamps, sort order and soft delete stay right.
- Money is `Decimal`, never `Double`. Days are stored as the start of the day in the user's time zone. Use `AppCalendar.current` (a `PlanCalendar`) for date math.
- Every model has a `planID` attribute next to its `plan` relationship. Use it in `#Predicate` filters.
- Adding a stored property to a `@Model`: give it a default value. That's a lightweight migration and needs nothing else.
- Renaming, removing or changing the type of a stored property: create `SchemaV2` in `Models/Schema.swift` and add a `MigrationStage` and the new schema to `YearOSMigrationPlan`. Never edit `SchemaV1` in place once a real plan exists, or the user's saved plan won't open.
- A new model also goes in the JSON archive: add a record to `PlanArchive.swift`, map it in `ArchiveService` both ways, extend `ArchiveCodec.validate` and `repaired`, and extend the round-trip tests.

### Behavior
- The app must work fully with AI turned off, with no account and offline. Nothing may contact a server except the user's chosen AI provider, and only when they press an AI button.
- AI output is always a preview the user accepts, edits or discards. Never write it silently. Show the prompt (`AIRunner` handles the disclosure sheet).
- The API key lives in the Keychain (`KeychainStore`). Never put it in UserDefaults, logs or exports.
- Every gesture needs a keyboard or menu equivalent. Every control needs a VoiceOver label. Decorations must be `.accessibilityHidden(true)` and `.allowsHitTesting(false)`. Color is never the only signal: pair area colors with a symbol or name.
- Respect Reduce Motion (`@Environment(\.accessibilityReduceMotion)`), and keep animations under 250 ms.

### Code
- Keep files under about 600 lines; split views before they grow past that.
- Put pure logic (math, parsing, dates, formats) in `YearOSCore`, with an XCTest in `Tests/YearOSCoreTests`.
- To add a section, add a case to `SidebarItem` (`App/WindowCoordinator.swift`), its view in `Features/<Name>/`, a case in `MainSplitView.section`, and (optionally) a printable PDF section in `Services/PDF/`.

## Renaming the app

1. `YearOSCore/Sources/YearOSCore/Brand.swift`: change `appName` (window titles, menus, PDF, prompts, widgets).
2. `Config/Shared.xcconfig`: change `APP_NAME` (the `.app` bundle name and the "About…" and "Quit…" menu items) and `APP_BUNDLE_ID`.

The Swift module stays `YearOS` (`PRODUCT_MODULE_NAME`), so tests keep working.

## Theme JSON schema (summary)

```json
{
  "name": "Strawberry Milk",
  "light": { "background": "#FFF4F7", "surface": "#FFFFFF", "surfaceSecondary": "#FDE7EE", "ink": "#2A1520",
             "inkSecondary": "#6E4A5B", "hairline": "#F4D3DE", "accent": "#C92A76", "onAccent": "#FFFFFF",
             "positive": "#2E7D4F", "warning": "#B45309",
             "areas": { "body": "#D9480F", "business": "#1C6FD1", "brain": "#7048E8", "bank": "#2B8A3E", "being": "#B0427E" } },
  "dark": { "…": "same keys as light; leave out to derive from light" },
  "typography": { "displayDesign": "serif", "displayFontName": "", "displayWeight": "bold", "bodyDesign": "sansSerif",
                  "bodyFontName": "", "textScale": 1.0, "italicDisplay": true, "uppercaseLabels": true },
  "shape": { "cornerRadius": 18, "borderWidth": 1, "cardStyle": "outlined", "density": "regular" },
  "decorations": { "pattern": "hearts", "patternColor": "", "patternOpacity": 0.06, "patternScale": 1,
                   "stickers": [ { "content": "🎀", "placement": "topTrailing", "sections": [], "size": 56, "rotation": 12, "opacity": 0.95, "color": "" } ],
                   "celebration": "hearts", "checkboxStyle": "heart", "headerEmoji": "🎀" },
  "areaSymbols": { "being": "heart.fill" },
  "copy": { "tagline": "Soft heart, sharp plan.", "greeting": "", "celebrationMessage": "Every action done." }
}
```

Every field is optional. Anything missing or invalid falls back to the default, and Theme Studio reports what it fixed.
