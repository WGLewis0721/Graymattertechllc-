# Decisions

Judgment calls made where the build spec was silent or where two of its requirements pulled against each other. Each one says what was chosen and why.

## Platform and project

- **The Xcode project uses folder-synchronized groups (objectVersion 77, Xcode 16 or later).** Files dropped into `YearOS/`, `YearOSWidgets/`, `YearOSTests/` or `YearOSUITests/` join their target with no edits to `project.pbxproj`. This matters because the owner will hand changes to AI agents, and hand-edited project files are the most common way agents break a Mac project.
- **The planner rules live in a local Swift package, `YearOSCore`.** It holds the math, parsing, dates, archive format, themes and prompts. It has no UI, builds on macOS and Linux, and is tested on both in CI. The app and the widget extension link it.
- **The language mode is Swift 6 for the app, the widgets and the core.** The two test targets use Swift 5 mode with `@MainActor` test classes, because XCTest's setup overrides and SwiftData fixtures generate strict-concurrency noise that adds risk without catching real bugs.
- **Apple frameworks that aren't yet audited for Sendable are imported with `@preconcurrency`.** These are EventKit, UserNotifications and WidgetKit. All their objects are used on the main actor, and completion-handler APIs are wrapped with continuations so nothing non-Sendable crosses actors.
- **Hardened runtime is on for Release builds and off for Debug.** With ad-hoc signing, library validation would stop the unit-test bundle from loading into the host app. Notarized builds are Release builds, so they always have it.
- **Signing defaults to "Sign to Run Locally" (`CODE_SIGN_IDENTITY = -`).** The friend can build and run with no Apple Developer account. Widgets and iCloud are documented as needing a team.
- **The app name has two homes.** `Brand.appName` is the single constant the code reads. The `.app` bundle name comes from `APP_NAME` in `Config/Shared.xcconfig`, because Xcode build settings can't read Swift. `PRODUCT_MODULE_NAME` is pinned to `YearOS`, so renaming never breaks `@testable import`.
- **The minimum window size is 980 × 660 points.** That fits the five-column annual board and the inspector on a 13-inch screen.

## Data

- **SwiftData models are CloudKit-compatible from day one.** Every attribute has a default, every relationship is optional, and nothing is marked `.unique`. Turning on iCloud later needs no migration.
- **Enums are stored as raw strings**, such as `lifeAreaRaw`, with typed computed properties. SwiftData predicates on Codable enums are unreliable, while string comparisons are solid.
- **Every child record stores `planID` next to its `plan` relationship.** `#Predicate` filters on a UUID attribute are simple and fast. Optional-chained relationship predicates are fragile.
- **The schema is versioned (`SchemaV1`) with an empty `SchemaMigrationPlan`.** Future breaking changes then have a place to go.
- **The spiritual, mental, physical and emotional goals are stored twice.** As text on `YearPlan`, they show on the Define page as written. As annual goals in Being, Brain, Body and Being, they show on the Build board with progress. Editing the answer updates both.
- **The five biggest accomplishments are headline annual goals**, with `isHeadline = true` and a `sourceKey` of `fiveBiggest.N`. This follows the spec. The verbatim answers are kept separately in `PromptAnswer`.
- **"Move to tomorrow" keeps history.** The original action stays on its day with status `moved`, and a fresh copy is created on the next day. Dragging an action between days in the week view reschedules it in place, because that's what dragging means.
- **Completion leaves out moved actions** (they count on their new day). Skipped actions count as not done.
- **The streak is the number of consecutive days with at least one completed action.** If nothing is done yet today, it counts back from yesterday, so the streak isn't shown as broken at 8 a.m.
- **Goal progress comes from the first source available, in this order:**
  1. the status (done is 100%, dropped is 0%)
  2. current ÷ target
  3. the average of child goals
  4. otherwise 0% for not started and 50% for in progress
- **Recurring actions work as a series.** The template action holds the rule, and instances point back to it with `seriesID`. Instances are created only for the days on screen (two months at most). An instance that exists, even one that was deleted or edited, is never regenerated, so editing one day never rewrites another. Stopping a series sets `until` and trashes only untouched future instances.
- **Soft delete only applies to daily actions**, as the spec says. Trashed actions can be restored for 30 days from **Settings → Data**, then they're purged at launch. Goals, objectives and priorities are deleted after a confirmation, with a dialog that says what goes with them.
- **Timestamps are created on whole milliseconds (`Date.nowMillis`).** The JSON archive writes ISO 8601 with milliseconds using integer arithmetic, so export followed by import is exactly lossless, which is tested.
- **Money is written to JSON as a decimal string** (`"2400.5"`), never as a JSON number, so no value ever passes through a `Double`.
- **Merge import works record by record.** It matches by id, keeps the newer `updatedAt` (the incoming copy on a tie), keeps prompt answers unique per question, and merges into the open plan. Replace import swaps out the plan with the same id.
- **Each attachment's bytes go into the JSON export as base64**, so a backup is self-contained.

## Budget

- **"Dream life" and "current life" are a flag on each budget line (`isDreamLife`), not separate budgets.** The price tag adds up the dream-life outflows. The breakdown can switch to current life for comparison.
- **The monthly price tag is the annual outflow ÷ 12.** A line that runs only some months, like a September trip, is averaged honestly instead of overstating a month.
- **The funding strategy uses funding sources only.** Income-kind budget lines (a bonus, a tax refund) appear in the twelve-month summary for the months they occur, but not in the funding gap, so nothing is counted twice.
- **Months to close is the first month in which current income, compounding at the entered monthly growth rate, covers the dream-life cost.** Values are rounded to six places each step. If growth is zero, income is zero, or it would take longer than 50 years, the app says so in plain words instead of showing a number.
- **The review's "budget versus plan" compares the period's planned dream-life cost with planned income.** YearOS doesn't track actual spending; that's listed in the known limitations.
- **The currency defaults to the Mac's region and can be changed per plan.** Amounts are edited as plain numbers, with the currency symbol beside the field, because currency-format parsing rejects plain typing in some locales.

## Onboarding

- **The default year is next year from October on, otherwise this year.** On December 29, 2026 that gives 2027.
- **A draft plan is created when the user presses Begin.** Every keystroke is saved to its `PromptAnswer`s and plan fields, and the current step is saved, so quitting resumes on the same question. An unfinished draft for a new year can be resumed from **Settings → Plans**.
- **The welcome screen offers a sample plan**, which is a separate plan flagged `isDemo`. The spec asks for a deletable demo that's never mixed with real data, and a separate plan is the simplest way to guarantee that.
- **The template generator works like this:**
  - Each headline goal is classified into an area by keywords, with a round-robin fallback.
  - Numeric targets are pulled out of goals like "Save $10,000" or "Read 24 books".
  - Each headline goal gets four quarterly milestones at 25/50/75/100%, and one objective per month linked to that quarter's milestone.
  - First-week priorities come from the headline goals, plus a "read my identity statement" priority if there are fewer than three.
  - First-day actions are dated on the plan's start day.
  - If today is before the plan year, three "get ready" actions are dated today, so Today is never empty on day one.
- **The gender-neutral wording option is off by default and also appears on the welcome screen.** The spec keeps the source wording as the default, and the welcome screen is where someone would first notice it.

## Interface

- **The inspector, sheets and sidebar are SwiftUI-native** (`NavigationSplitView`, `.inspector`, `List(selection:)`), so keyboard navigation, VoiceOver and state restoration come from the system.
- **⌘N is "New Action", as the spec requires.** That takes over the usual New Window shortcut, so New Window moves to ⌥⌘N (**File → New Window**).
- **⌘F opens a search palette**, not the toolbar search field. SwiftUI on macOS 14 can't reliably focus `.searchable` from a command, and the palette groups results by type and jumps on Return.
- **Space, Return and Delete act on the selected action in Today and Day lists.** Every drag has a menu equivalent (Move to Area, Move to Quarter, Move to day), so everything works by keyboard alone.
- **Undo works two ways.** Completing, skipping, moving or deleting an action shows a toast with Undo, which is reliable and discoverable. SwiftData's undo manager still backs ⌘Z for text edits.
- **Scroll position is restored on the long pages** (Define and Budget) with `.scrollPosition(id:)` and `@SceneStorage`. Window size comes from AppKit restoration, and the sidebar selection and Execute mode come from `@SceneStorage`.
- **Dynamic Type:** macOS doesn't give Mac apps a system-wide Dynamic Type setting. All type goes through theme text styles with a user-controlled text size of 85–150% in Theme Studio, and custom fonts use `relativeTo:` so they scale consistently.
- **Charts always come with a data table.** Every chart has an accessible "Show data table" disclosure beside it, and its label says the data is there.
- **The PDF is drawn from the same SwiftUI views** with `ImageRenderer` into a PDF context, page by page, so text stays vector and selectable. Long lists are paginated by fixed counts per page. The PDF always uses the theme's light palette, because it's paper.
- **Print renders the current section as PDF pages** and hands them to the system print panel, with a header showing the app, year, section and date.

## Customization (the owner's main request)

- **A theme is a single JSON value (`ThemeSpec`), and every field is optional.**
  - Decoding is forgiving: it handles any case, synonyms, and strings where numbers belong.
  - A missing dark palette is derived from the light one.
  - `sanitized()` clamps every value and reports what it fixed.
  - This lets a reply from any chat AI apply cleanly even when it's sloppy.
- **Theme Studio offers three paths:**
  - edit by hand, with a live preview and contrast checks
  - "Ask your AI": copy a self-contained prompt for any chat assistant, then paste the reply back (no key, no code)
  - for bigger changes, a prompt for a coding agent that points at `AGENTS.md`
  - If an API key is set, the AI path can also run inside the app.
- **Seven presets, all original:** Editorial Magenta (the default), Blush Bow, Midnight Glam, Matcha Morning, Lavender Haze, Sunset Citrus and Ink & Paper. A unit test checks that every preset passes WCAG AA contrast in both appearances.
- **Decorations are drawn behind content, never over it.** They're hidden from VoiceOver and ignore clicks. Celebrations are skipped under Reduce Motion.
- **Life-area names stay fixed in v1, as the spec says**, while their colors and icons are themeable.

## AI

- **The default Anthropic model is `claude-opus-5-6`.**
  - It's called through the Messages API with `anthropic-version: 2026-10-21`.
  - On families that support it, it uses `output_config.effort: medium` and server-side refusal fallbacks (`fallbacks: "default"`).
  - Replies are read from `text` blocks only.
  - A `refusal` stop reason is reported in plain words.
- **The default OpenAI model is `gpt-5`, through Chat Completions.** Both model names are editable in Settings.
- **Replies are parsed as JSON objects pulled out of the text** (`JSONExtractor`), not with provider-specific structured-output modes. This keeps one parser for both providers and for pasted chat replies.
- **AI is off by default.** The kill switch hides every AI button. The disclosure sheet shows the exact system and user prompt before the first request, with an option to keep showing it every time.

## Integrations

- **Widgets read a small JSON snapshot that the app writes to the shared app-group folder; they don't open the SwiftData store.**
  - This keeps the widget process from ever touching or migrating the database.
  - The app group is used only when it starts with a 10-character team ID. Without a team, macOS would ask permission every time the folder is touched.
  - The spec says "reading from the shared SwiftData store"; this is the safer equivalent.
- **Notifications are scheduled one week ahead as one-shot requests**, rebuilt after data changes. That way the morning reminder can carry that day's top action, which its "Mark top action done" button needs.
- **Calendar uses EventKit full access, which is required to read events.** It's requested only when the user turns the feature on. "Add to Calendar" creates an event only when the user asks.
- **The menu bar extra is off by default**, as the spec says. It lists today's remaining actions with check-off.

## Out of scope for v1

- Localization beyond English.
- Interactive widgets (checking off from a widget). The menu bar extra and the notification action cover quick check-off.
- Monthly or custom recurrence rules; the spec asks only for daily, or weekly on chosen weekdays.
