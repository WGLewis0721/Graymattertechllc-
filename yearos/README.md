# YearOS

**A personal operating system for one calendar year, for macOS.**

The idea is execution, not wishing. YearOS works in three steps:

1. You answer six questions about who you're becoming.
2. It builds the year around that answer, with numbers: annual goals across body, business, brain, bank and being, then quarters, monthly objectives, weekly priorities and daily actions. It also prices the dream life and shows the funding gap.
3. You execute it month by month, week by week and day by day, checking things off and reviewing as you go.

YearOS needs no account and no AI, and it never phones home. It's fully customizable by hand or with the AI of your choice: see **[CUSTOMIZE.md](CUSTOMIZE.md)**.

> The app name is a placeholder. Rename it in one place: `Brand.appName` in `YearOSCore/Sources/YearOSCore/Brand.swift`, plus `APP_NAME` in `Config/Shared.xcconfig` for the bundle name.

---

## Install

On a Mac with macOS 14 or later, paste this into Terminal (or hand it to your AI agent):

```sh
curl -fsSL https://github.com/WGLewis0721/Graymattertechllc-/releases/latest/download/install.sh | bash
```

The installer:
- checks the download's checksum
- installs YearOS into Applications
- clears the "downloaded from the internet" block
- opens the app

It's safe to re-run, and re-running upgrades. See **[INSTALL.md](INSTALL.md)** for options, uninstalling, and how agents read the result.

## Build and run

You need a Mac with **macOS 14 Sonoma or later** and **Xcode 16 or later**. Xcode 26 works too.

1. Open `yearos/YearOS.xcodeproj`.
2. Choose the **YearOS** scheme and **My Mac**, then press **⌘R**.

That's it. The project is set to **Sign to Run Locally**, so no Apple Developer account is needed to build and use the app.

### Or download a ready-built copy

Every successful CI run publishes **YearOS-app-unsigned** (a zipped universal `.app`) under **Actions → YearOS macOS app → the run → Artifacts**:

1. Download and unzip it, then drag **YearOS** into Applications.
2. It isn't notarized, so the first time you open it, macOS blocks it. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to YearOS, then confirm.

After that it opens normally. Widgets and iCloud need a build signed with your own team (below).

### Optional: sign with your team (for widgets and iCloud)

Widgets and iCloud sync need the app signed by an Apple Developer team:

1. Select the project → each target (**YearOS**, **YearOSWidgetsExtension**) → **Signing & Capabilities** → choose your **Team**. Or set `DEVELOPMENT_TEAM` in `Config/Shared.xcconfig`.
2. Change `APP_BUNDLE_ID` in `Config/Shared.xcconfig` to an identifier you own (for example `com.yourname.yearos`).
3. **Widgets:** Xcode registers the app group `<TEAMID>.<bundle id>.shared` automatically. The app writes a small snapshot there, and the Today and Weekly Priorities widgets read it.
4. **iCloud:** add the iCloud capability with CloudKit to the YearOS target, create a container, then turn on **Settings → Data → Sync with iCloud** and restart the app. If iCloud can't start, the app keeps working locally and tells you why.

### Tests

```sh
swift test --package-path yearos/YearOSCore      # 75 tests of the planner rules (macOS or Linux)
xcodebuild -project yearos/YearOS.xcodeproj -scheme YearOS -destination 'platform=macOS' test
```

- `YearOSTests` covers model relationships and cascade deletes, onboarding answer mapping, recurrence generation, move and soft delete, end-of-day notes, budget math through the models, a lossless JSON round trip, merge import, search, PDF page count and size, the widget snapshot, and 5,000-action performance.
- `YearOSUITests` covers completing onboarding, adding and completing an action, creating a goal and linking a priority, editing a budget line and seeing totals change, and exporting the planner PDF.
- `YearOSCoreTests` covers budget and funding-gap math, ISO weeks across year boundaries and daylight-saving changes, recurrence, JSON archive round trip, validation and merge, search speed, the onboarding script and template generator, theme parsing and contrast, quick-add parsing, and completion stats.

CI (`.github/workflows/yearos-macos.yml`) runs all of these on every push that touches `yearos/`, then builds a universal (Apple Silicon and Intel) Release app.

### Distribute it (notarization)

To give the app to someone outside Xcode, notarize it so Gatekeeper opens it without warnings. These steps aren't automated here.

1. Join the Apple Developer Program, and set your team as above.
2. In Xcode: **Product → Archive**, then **Distribute App → Direct Distribution**. Xcode signs with your Developer ID certificate, uploads to Apple's notary service and staples the ticket.
3. Or from the command line:
   ```sh
   xcodebuild -project yearos/YearOS.xcodeproj -scheme YearOS -configuration Release -archivePath build/YearOS.xcarchive archive
   xcodebuild -exportArchive -archivePath build/YearOS.xcarchive -exportPath build/export -exportOptionsPlist ExportOptions.plist   # method: developer-id
   ditto -c -k --keepParent build/export/YearOS.app build/YearOS.zip
   xcrun notarytool submit build/YearOS.zip --keychain-profile "AC_NOTARY" --wait
   xcrun stapler staple build/export/YearOS.app
   ```
   Store your credentials once with `xcrun notarytool store-credentials AC_NOTARY`.

Release builds have the **hardened runtime** on. Debug builds leave it off, so test bundles can load into the ad-hoc-signed app.

---

## Architecture

```
YearOSCore (Swift package, no UI)  ──►  YearOS app (SwiftUI + SwiftData)  ──►  YearOSWidgets (WidgetKit)
  planner rules, archives, themes,        models, services, features,             reads a JSON snapshot
  prompts; tested on Linux and macOS      design system                           from the app group
```

- **YearOSCore** holds every rule that doesn't need a screen:
  - ISO-week and DST-safe calendar math, and recurrence
  - Decimal budget math: price tag, monthly summary, funding gap, months to close
  - search, the onboarding script and template plan generator, and quick-add parsing
  - the JSON archive format with validation, repair and merge
  - themes: forgiving decoding, presets and WCAG contrast checks
  - the prompts for AI chats, coding agents and the planner's AI features
- **Models** are SwiftData `@Model` classes. Every record belongs to a `YearPlan`, with cascade deletes. Schema V1 is versioned with a migration plan. Enums are stored as raw strings, and every child keeps a `planID` for fast `#Predicate` queries. Properties have defaults, relationships are optional, and nothing is marked unique, so the store is CloudKit-ready.
- **Services:**
  - `PlanOps` is the only place data changes.
  - `PlanBuilder` maps onboarding answers to plan fields and verbatim `PromptAnswer`s, and applies drafts.
  - `ArchiveService` handles JSON export and import, `RecurrenceService` creates repeating actions only for the days on screen, and `PlannerPDF` builds the printable planner.
  - `ThemeStore`, `AIService` with `KeychainStore`, `NotificationService`, `CalendarService` and `WidgetSnapshotWriter` cover themes, AI, reminders, Calendar and widgets.
- **Windows:** each window has a `WindowCoordinator` for its section, selection, sheets, toasts with undo, and celebrations. Menu commands reach the frontmost window through `FocusedValues`. You can open several windows (⌥⌘N), each showing a different section. The app restores window size, sidebar selection, Execute mode, and scroll position on Define and Budget.
- **Design system:** `ResolvedTheme` is in the environment, and all colors and fonts come from it. `Components`, `Controls` and `Decorations` provide patterns, stickers and the celebration burst.

### Keyboard

| Shortcut | Action |
|---|---|
| ⌘1 – ⌘6 | Today, Define, Build, Execute, Budget, Review |
| ⌘N / ⇧⌘N | New action / new goal |
| ⌘K | Quick add (`Run #body tomorrow 7am 30m`, `goal: Save $10,000 #bank`) |
| ⌘F | Search everything |
| ⌘E / ⇧⌘E / ⇧⌘I | Export PDF / export JSON / import JSON |
| ⌘P | Print the current section |
| Space / Return / Delete | Toggle / edit / delete the selected action |
| ⌘[ / ⌘] | Previous / next month, week or day |
| ⇧⌘F | Focus mode |
| ⌥⌘T | Theme Studio |
| ⌥⌘N | New window |

---

## Data schema (JSON export)

**File → Export JSON** writes a whole plan as one document. **File → Import JSON** reads it back and asks whether to **merge** or **replace**:
- **Merge** matches records by id and keeps the newer `updatedAt`.
- **Replace** swaps out the plan with the same id.

Round trips are lossless:
- Money is written as a decimal string.
- Timestamps are ISO 8601 with milliseconds, in UTC, and the app creates timestamps on whole milliseconds.

```jsonc
{
  "format": "yearos.plan",
  "schemaVersion": 1,
  "appName": "YearOS",
  "exportedAt": "2027-01-04T15:30:00.000Z",
  "plan": {
    "id": "UUID", "year": 2027, "title": "2027 Is the Year of Execution", "status": "active",
    "identityStatement": "…", "leavingBehind": "…",
    "spiritualGoal": "…", "mentalGoal": "…", "physicalGoal": "…", "emotionalGoal": "…",
    "careerGoals": "…", "revenueTarget": "96000",
    "routineHealth": "…", "routineFitness": "…", "routineNutrition": "…", "routineSleep": "…",
    "onboardingCompletedAt": "…", "onboardingStep": 7, "themeAccent": "", "isDemo": false,
    "monthlyGrowthPercent": "4", "currencyCode": "USD", "createdAt": "…", "updatedAt": "…"
  },
  "goals": [{ "id", "title", "detail", "area": "body|business|brain|bank|being", "horizon": "annual|quarterly|monthly",
              "year", "quarter", "month", "parentID", "targetMetric", "targetValue", "currentValue", "unit", "deadline",
              "status": "notStarted|inProgress|done|dropped", "isHeadline", "sortOrder", "notes", "sourceKey", "createdAt", "updatedAt" }],
  "goalProgress": [{ "id", "goalID", "value", "note", "recordedAt" }],
  "objectives": [{ "id", "title", "detail", "month", "year", "status", "area", "goalID", "sortOrder", "createdAt", "updatedAt" }],
  "priorities": [{ "id", "title", "detail", "isoYear", "weekNumber", "weekStartDate", "area", "status", "goalID", "sortOrder", "createdAt", "updatedAt" }],
  "actions": [{ "id", "title", "detail", "date", "area", "priorityID", "goalID", "estimatedMinutes", "scheduledTime",
                "status": "pending|done|skipped|moved", "completedAt", "sortOrder", "recurrence": "daily | weekly:2,4,6[;until=…]",
                "seriesID", "deletedAt", "calendarEventID", "createdAt", "updatedAt" }],
  "budgetItems": [{ "id", "name", "category", "kind": "income|expense|savingsGoal|debtPayoff", "monthlyAmount": "2400",
                    "startMonth", "endMonth", "notes", "isDreamLife", "sortOrder", "createdAt", "updatedAt" }],
  "fundingSources": [{ "id", "name", "kind", "currentMonthly": "4600", "targetMonthly": "6000", "growthNotes", "goalID", "sortOrder", "createdAt", "updatedAt" }],
  "reviews": [{ "id", "kind": "weekly|monthly|quarterly|annual", "periodStart", "periodEnd", "wins", "lessons", "adjustments",
                "energyScore", "summary", "identityReflection", "leavingBehindChecked": [], "headlineScores": { "goalID": 8 }, "createdAt", "updatedAt" }],
  "dailyNotes": [{ "id", "date", "wins", "lesson", "tomorrowTopAction", "reviewID", "createdAt", "updatedAt" }],
  "promptAnswers": [{ "id", "questionKey": "identity | fiveBiggest.1…5 | innerGoals.spiritual… | leavingBehind | routine.health… | career | career.revenueTarget",
                      "questionText", "answerText", "answeredAt" }],
  "attachments": [{ "id", "kind": "identityPhoto", "relativePath", "originalFilename", "createdAt", "dataBase64" }]
}
```

Imports are validated:
- **Errors** (duplicate ids, a newer schema, a different file) stop the import.
- **Warnings** (dangling references, months out of range) are repaired automatically and listed before you confirm.

Themes are separate JSON files; their schema is in [AGENTS.md](AGENTS.md).

---

## AI disclosure

AI is **optional, off by default and bring-your-own-key**.

- **Providers:** choose Anthropic (default model `claude-opus-5-6`) or OpenAI (default model `gpt-5`) in **Settings → AI**. The model name is editable.
- **Your key:** it's stored in the **macOS Keychain**. It's never stored in preferences, never logged and never exported.
- **What's sent:** only when you press an AI button, the app sends the prompt shown in the preview directly from your Mac to `api.anthropic.com` or `api.openai.com`. There's no YearOS server.
- **Before sending:** before the first request, a disclosure sheet shows exactly what will be sent. You can keep it on for every request.
- **What comes back:** a draft. You accept, edit or discard each item; nothing is saved silently.
- **Where AI can help:** onboarding drafting (quarterly goals, monthly objectives, first-week priorities), weekly priority suggestions, monthly objective suggestions, dream-life budget estimates, review summaries, and designing a theme.
- **Turning it off:** the **Turn on AI features** switch removes every AI button. Everything AI does can also be done by hand.
- **Anthropic data retention:** the default Claude model needs an Anthropic organization with standard (30-day) data retention. With zero data retention, pick another model, such as `claude-opus-5-5`.

## Privacy

Everything is stored on your Mac in the app's sandbox container (`~/Library/Containers/<bundle id>/Data/Library/Application Support/YearOS`). Nothing leaves it except in these cases, which you turn on yourself:
- AI requests you make
- iCloud sync
- files you export

Calendar access is off until you turn it on, and events are only read on the Mac.

## Known limitations

- The UI is in English. Dates and currency follow your Mac's region.
- macOS has no system-wide Dynamic Type for Mac apps. Text size is controlled in **Theme Studio → Type → Text size** (85–150%).
- Widgets and iCloud need the app signed with an Apple Developer team (see above). Unsigned builds show the widgets' placeholder.
- The widgets show today's actions and priorities, but you can't check items off in a widget. You can check them off in the app, the menu bar extra (**Settings → Appearance**) or the morning notification.
- Repeating actions are daily, or weekly on chosen weekdays. Edits apply to one instance at a time, and stopping a series keeps its history.
- The budget is a plan, not a ledger. It doesn't import bank transactions, and the review's "budget versus plan" compares planned cost with planned income.
- Life areas are fixed at five in v1. Their colors and icons are themeable; their names aren't.

See [DECISIONS.md](DECISIONS.md) for every judgment call made while building it.
