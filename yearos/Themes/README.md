# Themes

Example theme files for YearOS. Import one with **Theme Studio → Themes → Import theme file…**, or paste its contents into **Theme Studio → Ask your AI → step 2**.

- `after-hours.json` is a complete theme: both palettes, type, shape, decorations and copy, in a deeper oxblood.
- `gallery-white.json` is a partial theme: whiter paper with a black accent. It leaves out its dark palette, so that is derived from its light colors.

Every field is optional. The schema is in `../AGENTS.md`; `CustomizationPrompts.themeSchema` in `YearOSCore` is the source of truth. A unit test (`BundledThemeTests`) checks that every file here parses cleanly and passes the contrast rules, so keep new files readable.
