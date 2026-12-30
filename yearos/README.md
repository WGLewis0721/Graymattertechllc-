# YearOS

**A personal operating system for one calendar year, for macOS.**

The idea is execution, not wishing. YearOS works in three steps:

1. You answer twenty questions about who you're becoming, one per page, beside a photograph. You can type or speak each answer.
2. It builds a planner of sixteen numbered sections around your answers. There's the identity statement, the annual goals and an ordinary Tuesday. There are six pillars, each with a target and a standard: Body, Business, Brand, Brain, Bank and Being. Then come four quarters, the monthly pages, the price tag of the life you described, its monthly breakdown and funding, and the reviews.
3. You live in Today and the monthly pages, checking things off and reviewing as you go.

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

**Giving it as a gift?** [GIFT_PROMPT.md](GIFT_PROMPT.md) is one prompt to paste into her Claude or ChatGPT. It installs the app, interviews her and writes her twenty answers, designs her theme, gives her a tour, and sets up a weekly rhythm.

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

## Style system

YearOS is an editorial planner. It uses cream paper, near-black ink, deep burgundy and tan, a fashion serif with italic accent words, and photographic split screens. Content sits on paper, separated by hairlines, whitespace and full-width dark bands.

| Token | Light | Dark |
|---|---|---|
| Paper / deep paper | `#F7F2EA` / `#EFE6D8` | `#14100D` / `#1E1712` |
| Ink / secondary / quiet | `#17120F` / `#5A4F47` / `#786A5D` | `#F7F2EA` / `#CBB8A6` / `#9C8A7A` |
| Accent (burgundy) | `#4A0E18`, hover `#5E1622`, pressed `#380A12`, soft `#7A2436` | tan `#D9BE93` (burgundy band `#3A0B14`) |
| Tan | `#C8A97E`, button `#D9BE93`, deep `#A8845A` | `#D9BE93` |
| Hairlines | `#DCD0BE`, strong `#B9A88F` | `#3A2E24` |
| Signals | success `#3E6B4F`, danger `#8E1F2F` | `#7FA88C`, `#D46A78` |

- **Type:** New York (system serif) for display: cover 72, question 40, page headline 32, identity statement 28 italic, section heading 20, statistics 28, budget hero 64. SF Pro for everything else: body 13.5, helper 12, labels 11 semibold in quiet sentence case, microcopy 10.5. The wordmark is small serif capitals, letterspaced.
- **Components:**
  - Buttons are rectangular (2 points of radius at most), 13 pt medium, with an arrow after the label.
  - Inputs are paper: no box, a hairline underline that turns burgundy on focus.
  - Checkboxes are 14-point squares whose check draws in.
  - Progress is a hairline with a burgundy segment.
  - Tables are editorial, with hairline rows and right-aligned tabular money.
  - Dark bands mark chapters.
  - The statistics row is three serif numerals split by hairlines.
- **Motion:**
  - Pages crossfade with a slight shift (250 ms), and questions turn like workbook pages.
  - The cover and ready photographs drift very slowly.
  - Reduce Motion turns all of these off.
  - There's no bounce, no confetti and no sound by default.
- **Photographs:** real photographs from Pexels, listed in [docs/PHOTO_CREDITS.md](docs/PHOTO_CREDITS.md). Each can be replaced in Settings → Photographs.
- **Enforced:** `python3 scripts/style-audit.py` fails CI on pink or blue colors, pill shapes, circle checkboxes, or any color, font or radius set outside the design system.

**Screens** are in `docs/screenshots/after`, rendered at 1440 × 900 in light and dark: the cover, questions 1, 2, 4 and 9, the ready screen, Contents, Annual Goals, the Body pillar, An Ordinary Tuesday, a monthly page, the price tag, the budget breakdown, Today, Who I'm Becoming, Four Quarters, Reviews and Settings. The screens before the patch are in `docs/screenshots/before`, and [PATCH_NOTES.md](PATCH_NOTES.md) compares the two.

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
- **Windows:** each window shows the planner chrome: a quiet top bar (All changes saved, Search, Contents, Today, More) and a numbered tab rail, 01 to 16, down the right edge. Its `WindowCoordinator` holds the current page, the selection, sheets and toasts with undo. Menu commands reach the frontmost window through `FocusedValues`. You can open several windows (⌥⌘N), each on a different page. The app restores window size, the current page and the monthly-pages mode.
- **Design system:** `ResolvedTheme` is in the environment, and every color, font and radius comes from it. See *Style system* below.

### Keyboard

| Shortcut | Action |
|---|---|
| ⌘1 – ⌘6 | Today, Contents, Annual Goals, Monthly Pages, Monthly Breakdown, Reviews |
| ⌥⌘[ / ⌥⌘] | Previous / next section (01–16) |
| ⌥⌘I / Esc | Show / hide the details panel |
| ⌘Return / ⌘[ | Continue / back, on the setup questions |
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
- The six pillars are fixed in v1. Their names aren't editable, and they're identified by number and name rather than by color.
- Voice input needs on-device dictation for your language. Where macOS doesn't offer it, voice input stays off rather than sending audio anywhere.

See [DECISIONS.md](DECISIONS.md) for every judgment call made while building it.
