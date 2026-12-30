# AGENTS.md — working on YearOS with a coding agent

This file is for AI coding agents (Claude Code, Codex, Cursor and others) and for the people who direct them. Read it before you change anything. The person who owns this copy of YearOS wants it to look and work their way. Your job is to make that happen without breaking their saved plan, the accessibility of the app, or its promise to stay private.

## What YearOS is

YearOS is a native macOS planner for one calendar year. It's written in Swift 6 with SwiftUI and SwiftData and targets macOS 14 or later. The user answers twenty onboarding questions, and the app turns the answers into a planner of sixteen numbered sections:

- an identity statement, annual goals, and an ordinary Tuesday, hour by hour
- six pillars, each with a target and a standard: 04 Body, 05 Business, 06 Brand, 07 Brain, 08 Bank, 09 Being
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

- every color, separately for light and dark mode: paper, ink, the accent, tan, hairlines, the black and accent bands
- headline and body fonts (any installed font family), weight, italic, uppercase labels and text size
- corner radius, border width, card style and spacing density
- background pattern (dots, grid, lines, hearts, stars, sparkles, flowers, checkers, waves), its color, opacity and scale
- stickers (emoji or SF Symbols) pinned to section corners, with size, tilt, fade and which sections they appear in
- the celebration when every action is done (off by default; confetti, hearts, sparkles, stars or flowers)
- the header emoji, the tagline, the Today greeting and the "all done" message
- the onboarding photographs (Settings → Photographs), which are files, not theme fields

**If the request fits that list, write a theme JSON file and stop.**
1. Put it in `yearos/Themes/<name>.json`. The schema is below; `YearOSCore/Sources/YearOSCore/Prompts/CustomizationPrompts.swift` (`themeSchema`) is the source of truth.
2. Tell the user to open it with Theme Studio → Themes → Import theme file…, or to paste its contents into Theme Studio → Ask your AI → step 2.
3. Meet the contrast rules. `ThemeSpec.contrastReport()` checks them, and Theme Studio shows the result:
   - text, secondary text and quiet text: 4.5:1 against the paper
   - accent against the paper: 3:1, and text on the accent 4.5:1
   - text on tan buttons and on black bands: 4.5:1; band labels on the accent band: 3:1
   - deep tan numerals against the paper: 3:1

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
                         RootView, AppCommands (menus), Preferences, ScreenCapture and CaptureShots (1440 × 900 screenshots)
    Models/              SwiftData models and Schema.swift (versioned schema and migration plan)
    Services/            PlanOps (every mutation), PlanBuilder, ArchiveService, RecurrenceService, DemoData,
                         SearchService, ThemeStore, AIService, KeychainStore, NotificationService, CalendarService,
                         WidgetSnapshotWriter, ExportService, AttachmentStore, Persistence, PDF/
    DesignSystem/        Theme.swift (ResolvedTheme, tokens, type scale), Components (bands, statistics row,
                         headlines, buttons, hairline progress), Controls (square checkbox, paper inputs), Decorations
    Features/            Planner (window, top bar, tab rail, Contents and the section pages), Onboarding (cover,
                         twenty questions, ready), Today, Execute (monthly pages), Budget, Review, Build (inspector),
                         Settings, Customize (Theme Studio), Search, MenuBar, AI
    Resources/           Assets.xcassets (app icon, accent color, Photos: the onboarding photographs)
  YearOSWidgets/         Widget extension (reads WidgetSnapshot from the shared app group)
  YearOSTests/           App unit tests (in-memory store)
  YearOSUITests/         UI tests (launch with -uiTesting)
  Config/                Shared.xcconfig (APP_NAME, APP_BUNDLE_ID, DEVELOPMENT_TEAM), entitlements, Info.plists
  Themes/                Example theme files
```

The Xcode project uses **folder-synchronized groups** (Xcode 16). A new `.swift` file under `YearOS/`, `YearOSWidgets/`, `YearOSTests/` or `YearOSUITests/` joins its target automatically, so don't edit `project.pbxproj` to add files.

## Rules

### Style and theming
- Read colors, fonts and spacing from `@Environment(\.theme)` (`ResolvedTheme`): `theme.accent`, `theme.gold`, `theme.band`, `theme.font(.pageTitle)` and `theme.space(2)`. Never hard-code a color, a font or a corner radius in a feature view: `scripts/style-audit.py` fails CI if you do, and the user's themes stop working.
- The look is editorial: content sits on paper, separated by hairlines, whitespace and dark bands. No pill buttons, no circle checkboxes, no rounded cards, no shadows, no color-coded pillars (a pillar is its number and name).
- Use the design-system pieces: `SectionPage` and `PageHeader` (a numbered page), `EditorialHeadline` (italic accent words between asterisks), `DarkBand`, `StatisticsRow`, `QuietLabel`, `GroupLabel`, `Hairline`, `.panel()`, `AreaBadge`, `ProgressBar`, `BigNumber`, `CheckButton` (square), `InlineAddField`, `EditorialTextField`, `MoneyField`, `EditorialButtonStyle`, `AccentButtonStyle`, `QuietButtonStyle` and `OutlineButtonStyle`.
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
- Every gesture needs a keyboard or menu equivalent. Every control needs a VoiceOver label (tabs read as "Section 04, Body"). Decorations and photographs must be `.accessibilityHidden(true)`. Color is never the only signal.
- Respect Reduce Motion (`@Environment(\.accessibilityReduceMotion)`), and keep animations under 250 ms.

### Code
- Keep files under about 600 lines; split views before they grow past that.
- Put pure logic (math, parsing, dates, formats) in `YearOSCore`, with an XCTest in `Tests/YearOSCoreTests`.
- The sixteen sections are `PlannerSection` in YearOSCore (`Planner/PlannerSection.swift`). To change one, edit its view in `Features/Planner/` (or the feature folder it points at) and the switch in `PlannerWindow.page`. Page text that isn't an onboarding answer (a pillar's standard, the ordinary Tuesday, quarter themes) is stored as a plan answer through `PlanBuilder.setPageText`, so it needs no schema change and exports with the plan.

## Renaming the app

1. `YearOSCore/Sources/YearOSCore/Brand.swift`: change `appName` (window titles, menus, PDF, prompts, widgets).
2. `Config/Shared.xcconfig`: change `APP_NAME` (the `.app` bundle name and the "About…" and "Quit…" menu items) and `APP_BUNDLE_ID`.

The Swift module stays `YearOS` (`PRODUCT_MODULE_NAME`), so tests keep working.

## Theme JSON schema (summary)

```json
{
  "name": "After Hours",
  "light": { "background": "#F5EFE6", "surface": "#ECE2D3", "surfaceSecondary": "#E3D6C3",
             "ink": "#150F0C", "inkSecondary": "#564A41", "inkTertiary": "#74665A",
             "hairline": "#D8CAB5", "hairlineStrong": "#B3A086",
             "accent": "#3E0A14", "accentHover": "#521220", "accentPressed": "#2E070F", "accentSoft": "#6E1E2E", "onAccent": "#F5EFE6",
             "gold": "#C4A273", "goldButton": "#D6B98C", "goldDeep": "#A07C4F", "onGold": "#150F0C",
             "band": "#150F0C", "bandAccent": "#3E0A14", "onBand": "#F5EFE6", "bandMuted": "#D6B98C",
             "positive": "#3E6B4F", "warning": "#8E1F2F", "photoOverlay": "#000000B3" },
  "dark": { "…": "same keys as light; leave out to derive from light (the tan becomes the accent)" },
  "typography": { "displayDesign": "serif", "displayFontName": "", "displayWeight": "semibold", "bodyDesign": "sansSerif",
                  "bodyFontName": "", "textScale": 1.0, "italicDisplay": false, "uppercaseLabels": false },
  "shape": { "cornerRadius": 0, "borderWidth": 1, "cardStyle": "flat", "density": "regular" },
  "decorations": { "pattern": "none", "patternColor": "", "patternOpacity": 0.06, "patternScale": 1,
                   "stickers": [], "celebration": "none", "headerEmoji": "" },
  "copy": { "tagline": "The quiet part of ambition.", "greeting": "", "celebrationMessage": "Every action done. Rest well." }
}
```

Every field is optional. Anything missing or invalid falls back to the default, and Theme Studio reports what it fixed. Older theme files with `areas` colors or a `checkboxStyle` still open: those keys are ignored.
