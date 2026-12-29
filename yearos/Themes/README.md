# Themes

Example theme files for YearOS. Import one with **Theme Studio → Themes → Import theme file…**, or paste its contents into **Theme Studio → Ask your AI → step 2**.

- `strawberry-milk.json` is a complete theme: both palettes, type, shape, pattern, stickers, celebration and copy.
- `night-shift.json` is a partial theme. Anything it leaves out falls back to the default, and its dark palette is derived from its light colors.

Every field is optional. The schema is in `../AGENTS.md`; `CustomizationPrompts.themeSchema` in `YearOSCore` is the source of truth. A unit test (`BundledThemeTests`) checks that every file here parses cleanly and passes the contrast rules, so keep new files readable.
