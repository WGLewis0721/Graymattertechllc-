# YearOS

Read `AGENTS.md` in this folder before making changes. It explains the theme-or-code decision, the folder layout, the build and test commands, and the rules for data, accessibility, privacy and AI.

Short version:
- Look-and-feel requests → write a theme JSON in `Themes/` (no Swift changes).
- Code changes → read colors and fonts from `@Environment(\.theme)`, change data through `PlanOps`, version the SwiftData schema for breaking model changes, and run `swift test --package-path yearos/YearOSCore` and `xcodebuild -project yearos/YearOS.xcodeproj -scheme YearOS -destination 'platform=macOS' build test`.
