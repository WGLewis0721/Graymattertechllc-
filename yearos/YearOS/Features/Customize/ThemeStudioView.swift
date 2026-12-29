import AppKit
import SwiftUI
import UniformTypeIdentifiers
import YearOSCore

/// Theme Studio: make the app look however you like, by hand or with the AI of your choice.
struct ThemeStudioWindow: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        ThemeStudioView()
            .themed(environment.themeStore.current)
            .frame(minWidth: 980, minHeight: 680)
    }
}

enum StudioTab: String, CaseIterable, Identifiable {
    case ai, presets, colors, type, shape, decorations, stickers
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ai: "Ask your AI"
        case .presets: "Themes"
        case .colors: "Colors"
        case .type: "Type"
        case .shape: "Shape"
        case .decorations: "Decorations"
        case .stickers: "Stickers"
        }
    }
    var symbol: String {
        switch self {
        case .ai: "sparkles"
        case .presets: "swatchpalette"
        case .colors: "paintpalette"
        case .type: "textformat"
        case .shape: "square.on.circle"
        case .decorations: "camera.macro"
        case .stickers: "face.smiling"
        }
    }
}

struct ThemeStudioView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme
    @State private var tab: StudioTab = .ai
    @State private var previewDark = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Theme Studio").font(theme.font(.display))
                        Text("Now wearing: \(environment.themeStore.current.name)")
                            .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
                    }
                    Spacer()
                }
                .padding(theme.space(2))
                Picker("Section", selection: $tab) {
                    ForEach(StudioTab.allCases) { t in Label(t.title, systemImage: t.symbol).tag(t) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal, theme.space(2))
                ScrollView {
                    Group {
                        switch tab {
                        case .ai: AskAIThemePanel()
                        case .presets: ThemeLibraryPanel()
                        case .colors: ColorsPanel(editingDark: $previewDark)
                        case .type: TypePanel()
                        case .shape: ShapePanel()
                        case .decorations: DecorationsPanel()
                        case .stickers: StickersPanel()
                        }
                    }
                    .padding(theme.space(2))
                }
            }
            .frame(minWidth: 520, idealWidth: 580)
            .background(theme.surface)
            Divider()
            VStack(spacing: theme.space(1)) {
                HStack {
                    GroupLabel(text: "Live preview")
                    Picker("Preview appearance", selection: $previewDark) {
                        Text("Light").tag(false)
                        Text("Dark").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }
                ThemePreview()
                    .themed(environment.themeStore.current)
                    .environment(\.colorScheme, previewDark ? .dark : .light)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(theme.hairline))
                ContrastSummary(dark: previewDark)
            }
            .padding(theme.space(2))
            .frame(minWidth: 420)
        }
        .background(theme.background)
    }
}

// MARK: - Ask your AI

/// The no-code path: copy a prompt into any AI chat, paste the reply back.
struct AskAIThemePanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme
    @State private var vibe = ""
    @State private var reply = ""
    @State private var result = ""
    @State private var copied = ""
    @State private var codingRequest = ""
    @State private var aiRunner = AIRunner()

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2.5)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Text("Describe the look you want").font(theme.font(.title))
                Text("Anything goes: “soft pink and gold with bows and sparkles”, “like a Parisian stationery shop”, “dark mode with neon accents and stars”.")
                    .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                TextField("Your vibe", text: $vibe, prompt: Text("Blush pink, cream and gold. Hearts in the background, bow stickers, a pretty serif."), axis: .vertical)
                    .lineLimit(3...6)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("studio-vibe")
            }

            step(1, "Copy the prompt", "Paste it into ChatGPT, Claude, Gemini or any AI chat. It explains the theme format so the AI can design for you.") {
                HStack {
                    Button {
                        copy(CustomizationPrompts.chatThemePrompt(vibe: vibe, current: environment.themeStore.current))
                        copied = "Prompt copied. Paste it into your AI chat."
                    } label: {
                        Label("Copy prompt for my AI", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(AccentButtonStyle())
                    .accessibilityIdentifier("studio-copy-prompt")
                    if !copied.isEmpty { Text(copied).font(theme.font(.caption)).foregroundStyle(theme.positive) }
                }
            }

            step(2, "Paste the reply", "Paste the AI's whole answer below. Extra words around the JSON are fine.") {
                VStack(alignment: .leading, spacing: theme.space(1)) {
                    TextEditor(text: $reply)
                        .font(.system(.caption, design: .monospaced))
                        .frame(minHeight: 140)
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(theme.hairline))
                        .accessibilityLabel("AI reply")
                        .accessibilityIdentifier("studio-reply")
                    HStack {
                        Button("Apply theme") { apply() }
                            .buttonStyle(AccentButtonStyle())
                            .disabled(reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .accessibilityIdentifier("studio-apply")
                        Button("Paste from clipboard") {
                            reply = NSPasteboard.general.string(forType: .string) ?? reply
                        }
                        .buttonStyle(QuietButtonStyle())
                    }
                    if !result.isEmpty {
                        Text(result).font(theme.font(.callout)).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if environment.ai.isAvailable {
                step(3, "Or generate it here", "Uses your own API key from Settings → AI. You'll see the prompt first.") {
                    AIButton(title: "Design it with \(environment.ai.provider.displayName)", isWorking: aiRunner.isWorking) {
                        let request = AIRequest(title: "Design a theme", system: CustomizationPrompts.themeSystemPrompt,
                                                user: CustomizationPrompts.themeUserPrompt(vibe: vibe.isEmpty ? "Surprise me" : vibe,
                                                                                           current: environment.themeStore.current))
                        aiRunner.start(request, ai: environment.ai) { text in
                            reply = text
                            apply()
                        }
                    }
                }
            }

            Divider()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Text("Bigger changes, like new screens or fields").font(theme.font(.title))
                Text("Themes cover colors, fonts, corners, patterns, stickers and celebrations. To change how the app works, open the source folder in a coding agent (Claude Code, Codex, Cursor or similar) and give it this prompt. It points the agent at the project's AGENTS.md guide so changes stay safe.")
                    .font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                TextField("What should change?", text: $codingRequest, prompt: Text("Add a water tracker to Today with 8 glasses I can tap"), axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                Button {
                    copy(CustomizationPrompts.codingAgentPrompt(request: codingRequest))
                    copied = "Coding-agent prompt copied."
                } label: {
                    Label("Copy prompt for a coding agent", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                .buttonStyle(QuietButtonStyle())
            }
        }
        .aiRunner(aiRunner, ai: environment.ai)
    }

    private func step<C: View>(_ number: Int, _ title: String, _ detail: String, @ViewBuilder _ content: () -> C) -> some View {
        HStack(alignment: .top, spacing: theme.space(1.5)) {
            Text("\(number)")
                .font(theme.font(.numeral(28)))
                .foregroundStyle(theme.accent)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Text(title).font(theme.font(.headline))
                Text(detail).font(theme.font(.callout)).foregroundStyle(theme.inkSecondary).fixedSize(horizontal: false, vertical: true)
                content()
            }
        }
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Step \(number): \(title)")
    }

    private func apply() {
        do {
            let fixes = try environment.themeStore.applyJSON(reply)
            let theme = environment.themeStore.current
            let failing = theme.contrastReport().filter { !$0.passes }
            var lines = ["Applied “\(theme.name)”. Save it in Themes to keep it in your library."]
            if !fixes.isEmpty { lines.append("Fixed: " + fixes.prefix(4).joined(separator: " ")) }
            if !failing.isEmpty {
                lines.append("Heads up: \(failing.count) color pair\(failing.count == 1 ? "" : "s") are hard to read (see the contrast list). Ask your AI to fix contrast, or adjust them in Colors.")
            }
            result = lines.joined(separator: "\n")
        } catch {
            result = error.localizedDescription
        }
    }

    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

// MARK: - Library

struct ThemeLibraryPanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme
    @State private var saveName = ""
    @State private var note = ""

    var body: some View {
        let store = environment.themeStore
        VStack(alignment: .leading, spacing: theme.space(2)) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: theme.space(1.5))], spacing: theme.space(1.5)) {
                ForEach(store.library) { spec in
                    ThemeSwatch(spec: spec, isCurrent: spec.id == store.current.id) { store.apply(spec) }
                        .contextMenu {
                            if store.saved.contains(where: { $0.id == spec.id }) {
                                Button("Delete Theme", role: .destructive) { store.delete(spec) }
                            }
                        }
                }
            }
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Keep this look")
                HStack {
                    TextField("Name", text: $saveName, prompt: Text(store.current.name))
                        .textFieldStyle(.roundedBorder)
                    Button("Save to my themes") {
                        store.saveCurrent(as: saveName.isEmpty ? store.current.name : saveName)
                        note = "Saved."
                        saveName = ""
                    }
                }
                HStack {
                    Button("Export theme file…") {
                        let panel = NSSavePanel()
                        panel.allowedContentTypes = [.json]
                        panel.nameFieldStringValue = "\(store.current.name).yearos-theme.json"
                        if panel.runModal() == .OK, let url = panel.url {
                            do { try store.exportCurrent(to: url); note = "Exported." } catch { note = error.localizedDescription }
                        }
                    }
                    Button("Import theme file…") {
                        if let url = ExportService.chooseFile(types: [.json], message: "Choose a theme JSON file") {
                            do {
                                let fixes = try store.importFile(url)
                                note = fixes.isEmpty ? "Imported." : "Imported with fixes: \(fixes.joined(separator: " "))"
                            } catch { note = error.localizedDescription }
                        }
                    }
                    Spacer()
                    Button("Reset to default", role: .destructive) { store.resetToDefault() }
                }
                .buttonStyle(QuietButtonStyle())
                if !note.isEmpty { Text(note).font(theme.font(.caption)).foregroundStyle(theme.inkSecondary) }
            }
            .card()
        }
    }
}

private struct ThemeSwatch: View {
    var spec: ThemeSpec
    var isCurrent: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: CGFloat(spec.shape.cornerRadius) / 2 + 4)
                        .fill(Color(hex: spec.light.background))
                        .frame(height: 64)
                        .overlay(alignment: .bottomLeading) {
                            HStack(spacing: 4) {
                                Circle().fill(Color(hex: spec.light.accent)).frame(width: 18, height: 18)
                                ForEach(LifeArea.allCases) { area in
                                    Circle().fill(Color(hex: spec.light.areas[area])).frame(width: 9, height: 9)
                                }
                            }
                            .padding(8)
                        }
                    if let sticker = spec.decorations.stickers.first, sticker.symbolName == nil {
                        Text(sticker.content).font(.system(size: 20)).padding(6)
                    }
                }
                Text(spec.name).font(.callout.weight(.semibold)).foregroundStyle(.primary)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 10).strokeBorder(isCurrent ? Color(hex: spec.light.accent) : Color.secondary.opacity(0.3),
                                                                        lineWidth: isCurrent ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(spec.name) theme\(isCurrent ? ", current" : "")")
    }
}

/// Which color pairs pass WCAG AA for the appearance being previewed.
struct ContrastSummary: View {
    var dark: Bool
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme
    @State private var expanded = false

    var body: some View {
        let checks = environment.themeStore.current.contrastReport().filter { $0.appearance == (dark ? "Dark" : "Light") }
        let failing = checks.filter { !$0.passes }
        DisclosureGroup(isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(checks) { check in
                    HStack {
                        Image(systemName: check.passes ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(check.passes ? theme.positive : theme.warning)
                        Text(check.name)
                        Spacer()
                        Text(String(format: "%.1f:1 (needs %.1f)", check.ratio, check.required)).monospacedDigit()
                    }
                    .font(theme.font(.caption))
                    .accessibilityElement(children: .combine)
                }
            }
        } label: {
            Label(failing.isEmpty ? "All text is readable (WCAG AA)" : "\(failing.count) color pair\(failing.count == 1 ? "" : "s") hard to read",
                  systemImage: failing.isEmpty ? "checkmark.seal" : "exclamationmark.triangle")
                .font(theme.font(.callout))
                .foregroundStyle(failing.isEmpty ? theme.positive : theme.warning)
        }
    }
}
