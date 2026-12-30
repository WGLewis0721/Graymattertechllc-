# Patch notes: the editorial restyle

This patch restyles and restructures the existing build to match the reference screens. The look becomes cream paper, near-black ink, deep burgundy and tan, a fashion serif and photographic split screens. Nothing was started over: every feature, data model and test from the first build is kept, and saved plans open unchanged.

## What existed before

- **The app:**
  - a Swift 6 / SwiftUI / SwiftData macOS app (macOS 14 or later) with a widget extension, a pure Swift core package (85 tests after this patch, 75 before), 16 app unit tests and 5 UI tests, all green in CI
  - a sidebar with Today, Define, Build, Execute, Budget and Review, a six-question onboarding, and five life areas
  - a hot-pink default theme (magenta `#C2185B` accent), six more presets (several pink, mint, lavender and citrus), and pink and blue example themes
- **The audit** (`python3 scripts/style-audit.py`, run against the code before the patch) found 377 defects:

| Defect | Before | After |
|---|---|---|
| Pink hex values | 18 | 0 |
| Blue hex values | 29 | 0 |
| Green or mint hex values | 24 | 0 |
| Capsule (pill) shapes | 6 | 0 |
| Circle checkbox symbols | 13 | 0 |
| `Circle()` shapes (rings, dots) | 7 | 0 |
| Colors hardcoded outside the design system | 5 | 0 |
| Fonts hardcoded outside the design system | 247 | 0 |
| Corner radii over 2 points outside the design system | 18 | 0 |

The audit now runs in CI and fails the build if any of these come back. The only exceptions, marked `style-audit: allow`, are Theme Studio's swatches and color pickers, which draw a theme's own colors.

- **The before screens** (1440 × 900, captured by the app at the commit before the patch) are in `docs/screenshots/before`: the cover, onboarding, Today, Define, Build, Execute and Budget. The Build board rendered empty at the time. That was a layout bug in the old board, which the patch replaced.

## What changed

1. **Tokens.**
   - The whole palette is replaced: paper, deep paper, ink (three levels), burgundy (hover, pressed, soft), tan (button, deep), hairlines, bands, success and danger, and a photo scrim.
   - Dark mode is the stage at night.
   - Pillars are no longer color-coded, and charts use ink, burgundy, tan and warm grays only.
   - The type scale follows the patch: New York for display with italic accent words, SF Pro for text, and labels in quiet sentence case.
   - The accent color asset and the app icon are no longer pink.
2. **Components.**
   - Buttons are rectangular, with arrows. Inputs are paper underlines. Checkboxes are 14-point squares whose check draws in.
   - Cards are gone: content sits on hairline-separated paper, and the few containers are sharp, shadowless deep-paper panels.
   - Progress is a hairline with a burgundy segment.
   - Other pieces: dark bands, a statistics row, a wordmark, editorial tables, and quiet link buttons.
3. **Onboarding.**
   - There are now twenty questions, beside photographs (38 percent of the width, or a top band in narrow windows). Each has a section label, "Question N of 20", a hairline progress rule, a serif question, a helper line, and a starter phrase or placeholder.
   - Answers autosave as she writes, with a "Saved" note. Voice input transcribes on the Mac ("Speak your answer" and "Stop listening").
   - Continue, Back, "I don't know yet" and Skip are on every question.
   - New cover and ready screens bookend the questions.
   - Old answers migrate by key, and drafts resume on the matching question.
4. **Planner chrome.**
   - The sidebar is replaced by a top bar (All changes saved, Search, Contents, Today, More) and a numbered tab rail, 01 to 16.
   - New pages: a Contents page, Annual Goals with "Now, and next December", An Ordinary Tuesday, six pillar pages (Body, Business, Brand, Brain, Bank, Being, each with a target and a standard), and Four Quarters.
   - Brand is new, and audience and content goals move to it.
5. **Every page restyled.**
   - Today has a serif date, an italic identity line and a thin completion rule.
   - The monthly pages have an editorial calendar with today's numeral in burgundy, and the objectives rail is a deep-paper panel.
   - The budget is split into the Price Tag (hero numeral, statistics row, thin bars), the Monthly Breakdown (an editorial table) and Funding Strategy.
   - Reviews are journal pages, and the annual review opens on a dark stage.
   - Settings gains photograph replacement and a voice toggle.
   - The widgets and the PDF follow the same system: the PDF has a photographic cover, black bands with section numbers, tab numbers on the edge, serif heads and hairlines.
6. **Motion and copy.**
   - Pages crossfade with a 14-point shift in 250 ms, and questions slide in like workbook pages.
   - The cover and ready photographs drift very slowly.
   - Reduce Motion turns all of this off.
   - Confetti is off by default.
   - Copy is calm and literary, with no exclamation marks.

## Tests

- **Core (Linux and macOS):** 85 tests. New ones cover:
  - the twenty questions, starter phrases, resuming the six-question flow, and old answers migrating without loss
  - the sixteen sections, the six pillars, and parsing the ordinary day
  - the generator filling pillars, budget, funding and the day
  - the default tokens, every preset passing contrast with no pink or blue, and old themes still opening
- **App unit tests:** updated for six pillars and a 31-page PDF. A new test checks that a plan saved before six pillars upgrades without losing anything.
- **UI tests:**
  - Onboarding is completed by keyboard through all twenty questions, then the test opens 04 Body from the tab rail and Contents with ⌘2.
  - The goal, budget, export and daily-action flows are kept.

## The after screens

`docs/screenshots/after` holds the cover, questions 1, 2, 4 and 9, the ready screen, Contents, Annual Goals, the Body pillar, An Ordinary Tuesday, a monthly page, the Price Tag, the budget breakdown, Today, Who I'm Becoming, Four Quarters, Reviews and Settings, in light and dark, at 1440 × 900.

## What couldn't be matched exactly, and why

- **No reference photographs or copy were reused.** The photographs are original stock photographs from Pexels, picked for the owner's direction. They are not the reference product's images, and the owner asked for found photos rather than generated ones. A few show a stock model's face, which is a deliberate trade-off against "no identifiable real person": none is a public figure, and all can be replaced in Settings.
- **The cover's deck, the button labels and the ready-screen line are original wording.** That keeps the app clear of another product's marketing copy. The headline uses the patch's words.
- **Two colors were adjusted for accessibility.** The quiet ink is a little darker than specified, so microcopy passes WCAG AA. In dark mode the accent is tan rather than burgundy, so checks and buttons stay visible. Both are in DECISIONS.md.
- **The window draws its own top bar under a hidden title bar,** so the macOS traffic lights sit at its left. A borderless window would lose standard window behavior.
- **Screens are rendered by the app at 1440 × 900 in an offscreen window**, because the CI display is 1024 × 768. Native controls (pickers, segmented controls) render as AppKit draws them offscreen. A few, like vibrancy, can look flatter than on a real display.
