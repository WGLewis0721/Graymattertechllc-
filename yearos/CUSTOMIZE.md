# Make YearOS yours

YearOS comes with an editorial look: cream paper, near-black ink, deep burgundy and tan, a fashion serif, and photographs beside the setup questions. You can change almost everything about how it looks. Pick whichever of these three ways suits you; you don't need to write any code.

## 1. By hand, in Theme Studio

Open **Theme Studio** in any of these ways:
- **More → Theme Studio…** in the top bar
- **View → Theme Studio…** (⌥⌘T)
- **Settings → Appearance**

The live preview on the right updates as you go. You can change:

| Tab | What you can change |
|---|---|
| Themes | Start from a preset: Paper & Burgundy, Linen & Espresso, Ink & Paper, Champagne & Cognac. Save your own, export and import theme files. |
| Colors | Every color, for Light Mode and Dark Mode separately: paper, ink, the accent, tan, hairlines and the two band colors. Any color you love is fair game. |
| Type | Headline and body fonts (any font installed on your Mac), weight, italic headlines, capital labels, text size. |
| Shape | Corner roundness, border thickness, card style, spacing. |
| Decorations | Background pattern (polka dots, hearts, stars, sparkles, flowers, grid, waves…), a celebration when the day is done (off by default), an emoji beside titles, and your own tagline, greeting and "all done" message. |
| Stickers | Emoji or SF Symbol stickers in the corners of any section, with size, tilt and fade. |

Under the preview, a contrast check tells you if any text has become hard to read.

**Your own photographs:** every photograph beside the setup questions, and behind the cover and the ready screen, can be replaced in **Settings → Photographs**.

## 2. With any AI chat (ChatGPT, Claude, Gemini…)

No API key needed.

1. Open **Theme Studio → Ask your AI**.
2. Describe the look you want, for example: *"Ivory paper, espresso ink and champagne gold, with a Didot headline."* Or something entirely your own: *"Blush and gold with bows."* Themes can use any colors.
3. Click **Copy prompt for my AI**. Paste it into your AI chat and send it.
4. Copy the AI's whole reply, paste it into step 2 in Theme Studio, and click **Apply theme**.

The prompt teaches the AI the theme format and the readability rules, and includes your current theme as a starting point. If the AI makes a mistake, Theme Studio fixes what it can and tells you. Didn't like it? Pick a theme in **Themes**, or ask the AI for changes: *"Make the accent darker and swap the hearts for stars."*

If you've added an API key in **Settings → AI**, a third step, **Design it with…**, does the same thing in one click.

### A prompt you can use without the app open

Paste this into any AI chat, then add your wish at the end:

> Design a theme for my YearOS planner app. Reply with only a JSON object that uses these fields (all optional): `name`; `light` and `dark` palettes, each with `background` (paper), `surface`, `surfaceSecondary`, `ink`, `inkSecondary`, `inkTertiary`, `hairline`, `hairlineStrong`, `accent`, `accentHover`, `accentPressed`, `accentSoft`, `onAccent`, `gold`, `goldButton`, `goldDeep`, `onGold`, `band`, `bandAccent`, `onBand`, `bandMuted`, `positive`, `warning` and `photoOverlay`, all as `#RRGGBB` (`photoOverlay` with alpha, `#RRGGBBAA`); `typography` (`displayDesign`: serif, sansSerif, rounded or monospaced; `displayFontName`; `displayWeight`; `bodyDesign`; `bodyFontName`; `textScale` 0.85–1.5; `italicDisplay`; `uppercaseLabels`); `shape` (`cornerRadius` 0–32, `borderWidth` 0–4, `cardStyle`: outlined, filled or flat; `density`: compact, regular or airy); `decorations` (`pattern`: none, dots, grid, lines, hearts, stars, sparkles, flowers, checkers or waves; `patternOpacity` up to 0.1; `patternScale`; `stickers`: a list of objects with `content` (an emoji, or `sf:symbol.name`), `placement` (topLeading, top, topTrailing, bottomLeading, bottom or bottomTrailing), `sections` (today, contents, define, build, execute, budget, review, settings), `size`, `rotation`, `opacity`; `celebration`: none, confetti, hearts, sparkles, stars or flowers; `headerEmoji`); `copy` (`tagline`, `greeting`, `celebrationMessage`). Text colors need 4.5:1 contrast against the paper, the accent 3:1, and text on the accent 4.5:1. My wish: …

Save the reply as a `.json` file and import it with **Theme Studio → Themes → Import theme file…**, or paste it into **Ask your AI → step 2**.

## 3. With a coding agent, for bigger changes

Themes change how the app looks. To change how it **works** (a water tracker on Today, a new field on goals, a different layout), open this folder in a coding agent such as Claude Code, Codex or Cursor:

1. In **Theme Studio → Ask your AI**, type what you want under *Bigger changes* and click **Copy prompt for a coding agent**.
2. Paste it into the agent.

The prompt points the agent at `AGENTS.md`. That file explains how the app is built and the rules that keep your saved plan, accessibility and privacy safe. The agent is told to run the tests before it says it's done.

## Rename the app

To call it something other than YearOS:
1. In `YearOSCore/Sources/YearOSCore/Brand.swift`, change `appName`.
2. In `Config/Shared.xcconfig`, change `APP_NAME`.

Then build again. A coding agent can do both if you ask: *"Rename the app to Glow OS."*
