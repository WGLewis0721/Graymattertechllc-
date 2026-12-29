import AppKit
import SwiftUI
import YearOSCore

// MARK: - Colors

struct ColorsPanel: View {
    @Binding var editingDark: Bool
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme

    private var palette: ThemePalette {
        editingDark ? environment.themeStore.current.dark : environment.themeStore.current.light
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            Picker("Editing", selection: $editingDark) {
                Text("Light Mode colors").tag(false)
                Text("Dark Mode colors").tag(true)
            }
            .pickerStyle(.segmented)
            group("Surfaces and text") {
                row("Background", \.background)
                row("Cards", \.surface)
                row("Inputs and stripes", \.surfaceSecondary)
                row("Text", \.ink)
                row("Secondary text", \.inkSecondary)
                row("Borders", \.hairline)
            }
            group("Brand") {
                row("Accent", \.accent)
                row("Text on accent", \.onAccent)
                row("Positive", \.positive)
                row("Warning", \.warning)
            }
            group("Life areas") {
                ForEach(LifeArea.allCases) { area in
                    row(area.fullName, \.areas[area])
                }
            }
            Text("Tip: the contrast list under the preview tells you if any text becomes hard to read.")
                .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
        }
    }

    private func group<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            GroupLabel(text: title)
            content()
        }
        .card()
    }

    private func row(_ label: String, _ keyPath: WritableKeyPath<ThemePalette, String>) -> some View {
        HexColorRow(label: label, hex: palette[keyPath: keyPath]) { newHex in
            let dark = editingDark
            environment.themeStore.update { spec in
                if dark { spec.dark[keyPath: keyPath] = newHex } else { spec.light[keyPath: keyPath] = newHex }
            }
        }
    }
}

/// A color well and a hex field that stay in sync.
struct HexColorRow: View {
    var label: String
    var hex: String
    var onChange: (String) -> Void
    @State private var text = ""

    var body: some View {
        HStack {
            Text(label).frame(maxWidth: .infinity, alignment: .leading)
            TextField("Hex", text: $text)
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))
                .frame(width: 100)
                .onSubmit {
                    if let normalized = ColorMath.normalizedHex(text) { onChange(normalized) } else { text = hex }
                }
                .accessibilityLabel("\(label) hex code")
            ColorPicker(label, selection: Binding(
                get: { Color(hex: hex) },
                set: { color in if let h = color.hexString { onChange(h) } }
            ), supportsOpacity: false)
            .labelsHidden()
        }
        .onAppear { text = hex }
        .onChange(of: hex) { text = hex }
    }
}

// MARK: - Type

struct TypePanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme

    private var families: [String] { NSFontManager.shared.availableFontFamilies.sorted() }

    var body: some View {
        let t = environment.themeStore.current.typography
        VStack(alignment: .leading, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Headlines and numbers")
                Picker("Style", selection: binding(\.displayDesign)) {
                    ForEach(FontDesignChoice.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                Picker("Installed font", selection: binding(\.displayFontName)) {
                    Text("System (use the style above)").tag("")
                    ForEach(families, id: \.self) { Text($0).tag($0) }
                }
                Picker("Weight", selection: binding(\.displayWeight)) {
                    ForEach(FontWeightChoice.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                Toggle("Italic headlines", isOn: binding(\.italicDisplay))
                Text("The year at a glance").font(theme.font(.display))
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Body and interface text")
                Picker("Style", selection: binding(\.bodyDesign)) {
                    ForEach(FontDesignChoice.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                Picker("Installed font", selection: binding(\.bodyFontName)) {
                    Text("System (use the style above)").tag("")
                    ForEach(families, id: \.self) { Text($0).tag($0) }
                }
                Toggle("Small labels in capitals", isOn: binding(\.uppercaseLabels))
                Text("Read 20 pages before bed. Send two pitches before lunch.").font(theme.font(.body))
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Text size", trailing: "\(Int((t.textScale * 100).rounded()))%")
                Slider(value: binding(\.textScale), in: 0.85...1.5, step: 0.05) {
                    Text("Text size")
                } minimumValueLabel: { Text("A").font(.caption) } maximumValueLabel: { Text("A").font(.title2) }
                Text("Makes every screen easier to read. macOS doesn't offer system-wide Dynamic Type for Mac apps, so this is where text size lives.")
                    .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            .card()
        }
    }

    private func binding<V>(_ keyPath: WritableKeyPath<ThemeTypography, V>) -> Binding<V> {
        Binding(
            get: { environment.themeStore.current.typography[keyPath: keyPath] },
            set: { value in environment.themeStore.update { $0.typography[keyPath: keyPath] = value } }
        )
    }
}

// MARK: - Shape

struct ShapePanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme

    var body: some View {
        let shape = environment.themeStore.current.shape
        VStack(alignment: .leading, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Corners", trailing: "\(Int(shape.cornerRadius)) pt")
                Slider(value: binding(\.cornerRadius), in: 0...32, step: 1) { Text("Corner radius") }
                GroupLabel(text: "Borders", trailing: String(format: "%.1f pt", shape.borderWidth))
                Slider(value: binding(\.borderWidth), in: 0...4, step: 0.5) { Text("Border width") }
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                Picker("Cards", selection: binding(\.cardStyle)) {
                    Text("Filled with a border").tag(CardStyle.outlined)
                    Text("Filled, no border").tag(CardStyle.filled)
                    Text("Border only, like paper").tag(CardStyle.flat)
                }
                Picker("Spacing", selection: binding(\.density)) {
                    Text("Compact").tag(Density.compact)
                    Text("Regular").tag(Density.regular)
                    Text("Airy").tag(Density.airy)
                }
                .pickerStyle(.segmented)
            }
            .card()
        }
    }

    private func binding<V>(_ keyPath: WritableKeyPath<ThemeShape, V>) -> Binding<V> {
        Binding(
            get: { environment.themeStore.current.shape[keyPath: keyPath] },
            set: { value in environment.themeStore.update { $0.shape[keyPath: keyPath] = value } }
        )
    }
}

// MARK: - Decorations

struct DecorationsPanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme

    var body: some View {
        let d = environment.themeStore.current.decorations
        VStack(alignment: .leading, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Background pattern")
                Picker("Pattern", selection: binding(\.pattern)) {
                    ForEach(PatternChoice.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                if d.pattern != .none {
                    HStack {
                        Text("Strength")
                        Slider(value: binding(\.patternOpacity), in: 0...0.3)
                    }
                    HStack {
                        Text("Size")
                        Slider(value: binding(\.patternScale), in: 0.5...3)
                    }
                    HStack {
                        Toggle("Use the accent color", isOn: Binding(
                            get: { d.patternColor.isEmpty },
                            set: { useAccent in environment.themeStore.update { $0.decorations.patternColor = useAccent ? "" : $0.light.accent } }
                        ))
                        if !d.patternColor.isEmpty {
                            HexColorRow(label: "Pattern color", hex: d.patternColor) { hex in
                                environment.themeStore.update { $0.decorations.patternColor = hex }
                            }
                        }
                    }
                }
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Checking things off")
                Picker("Checkbox", selection: binding(\.checkboxStyle)) {
                    Text("Circle").tag(CheckboxStyle.circle)
                    Text("Square").tag(CheckboxStyle.square)
                    Text("Heart").tag(CheckboxStyle.heart)
                    Text("Star").tag(CheckboxStyle.star)
                }
                .pickerStyle(.segmented)
                Picker("Celebration", selection: binding(\.celebration)) {
                    ForEach(CelebrationChoice.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                .pickerStyle(.segmented)
                Text("Celebrations are skipped when Reduce Motion is on.").font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Words and emoji")
                HStack {
                    Text("Emoji beside titles")
                    TextField("Emoji", text: binding(\.headerEmoji), prompt: Text("🎀")).frame(width: 60)
                }
                copyField("Tagline under the plan title", \.tagline, "Soft heart, sharp plan.")
                copyField("Today greeting", \.greeting, "Good morning, gorgeous")
                copyField("When every action is done", \.celebrationMessage, "Every action done.")
            }
            .card()
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Life area icons (SF Symbols)")
                ForEach(LifeArea.allCases) { area in
                    HStack {
                        Image(systemName: environment.themeStore.current.symbol(for: area)).frame(width: 20)
                        Text(area.fullName).frame(width: 140, alignment: .leading)
                        TextField(area.defaultSymbol, text: Binding(
                            get: { environment.themeStore.current.areaSymbols[area.rawValue] ?? "" },
                            set: { value in environment.themeStore.update { $0.areaSymbols[area.rawValue] = value.isEmpty ? nil : value } }
                        ))
                        .textFieldStyle(.roundedBorder)
                    }
                }
                Text("Browse names in Apple's free SF Symbols app. Leave blank for the default.")
                    .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            .card()
        }
    }

    private func copyField(_ label: String, _ keyPath: WritableKeyPath<ThemeCopy, String>, _ placeholder: String) -> some View {
        HStack {
            Text(label).frame(width: 200, alignment: .leading)
            TextField(label, text: Binding(
                get: { environment.themeStore.current.copy[keyPath: keyPath] },
                set: { value in environment.themeStore.update { $0.copy[keyPath: keyPath] = value } }
            ), prompt: Text(placeholder))
            .textFieldStyle(.roundedBorder)
        }
    }

    private func binding<V>(_ keyPath: WritableKeyPath<ThemeDecorations, V>) -> Binding<V> {
        Binding(
            get: { environment.themeStore.current.decorations[keyPath: keyPath] },
            set: { value in environment.themeStore.update { $0.decorations[keyPath: keyPath] = value } }
        )
    }
}

// MARK: - Stickers

struct StickersPanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme
    @State private var custom = ""

    private let quickPicks = ["🎀", "✨", "💖", "🌸", "⭐️", "🦋", "🍓", "🌙", "☁️", "🌿", "💅", "👑", "🌷", "🍒", "💫", "🫶"]

    var body: some View {
        let stickers = environment.themeStore.current.decorations.stickers
        VStack(alignment: .leading, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Add a sticker")
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(40)), count: 8), spacing: 6) {
                    ForEach(quickPicks, id: \.self) { emoji in
                        Button(emoji) { add(emoji) }
                            .font(.system(size: 24))
                            .buttonStyle(.plain)
                            .accessibilityLabel("Add \(emoji) sticker")
                    }
                }
                HStack {
                    TextField("Any emoji, or sf:symbol.name", text: $custom, prompt: Text("🧁 or sf:heart.fill"))
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { add(custom); custom = "" }
                    Button("Add") { add(custom); custom = "" }.disabled(custom.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Text("Stickers sit behind and around your content. They never cover text you need and are hidden from VoiceOver.")
                    .font(theme.font(.caption)).foregroundStyle(theme.inkSecondary)
            }
            .card()
            ForEach(stickers) { sticker in
                StickerEditor(sticker: sticker)
            }
            if stickers.isEmpty {
                EmptyHint(symbol: "face.smiling", title: "No stickers yet", message: "Pick one above.")
            }
        }
    }

    private func add(_ content: String) {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let placements = StickerPlacement.allCases
        let count = environment.themeStore.current.decorations.stickers.count
        environment.themeStore.update {
            $0.decorations.stickers.append(ThemeSticker(content: trimmed, placement: placements[(count + 2) % placements.count],
                                                        size: 44, rotation: Double((count * 17) % 30) - 15))
        }
    }
}

private struct StickerEditor: View {
    var sticker: ThemeSticker
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            HStack {
                StickerView(sticker: { var s = sticker; s.size = 30; s.rotation = 0; s.opacity = 1; return s }())
                    .frame(width: 40, height: 40)
                Picker("Where", selection: binding(\.placement)) {
                    Text("Top left").tag(StickerPlacement.topLeading)
                    Text("Top").tag(StickerPlacement.top)
                    Text("Top right").tag(StickerPlacement.topTrailing)
                    Text("Bottom left").tag(StickerPlacement.bottomLeading)
                    Text("Bottom").tag(StickerPlacement.bottom)
                    Text("Bottom right").tag(StickerPlacement.bottomTrailing)
                }
                Menu(sticker.sections.isEmpty ? "Every section" : "\(sticker.sections.count) section\(sticker.sections.count == 1 ? "" : "s")") {
                    Button("Every section") { update { $0.sections = [] } }
                    Divider()
                    ForEach(AppSectionID.allCases, id: \.self) { section in
                        Toggle(section.rawValue.capitalized, isOn: Binding(
                            get: { sticker.sections.contains(section.rawValue) },
                            set: { on in update { s in
                                if on { s.sections.append(section.rawValue) } else { s.sections.removeAll { $0 == section.rawValue } }
                            } }
                        ))
                    }
                }
                .fixedSize()
                Spacer()
                Button(role: .destructive) {
                    environment.themeStore.update { $0.decorations.stickers.removeAll { $0.id == sticker.id } }
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Remove sticker")
            }
            HStack {
                Text("Size")
                Slider(value: binding(\.size), in: 12...200)
                Text("Tilt")
                Slider(value: binding(\.rotation), in: -45...45)
                Text("Fade")
                Slider(value: binding(\.opacity), in: 0.1...1)
            }
            .font(theme.font(.caption))
        }
        .card()
    }

    private func update(_ change: (inout ThemeSticker) -> Void) {
        environment.themeStore.update { spec in
            if let i = spec.decorations.stickers.firstIndex(where: { $0.id == sticker.id }) {
                change(&spec.decorations.stickers[i])
            }
        }
    }

    private func binding<V>(_ keyPath: WritableKeyPath<ThemeSticker, V>) -> Binding<V> {
        Binding(
            get: { environment.themeStore.current.decorations.stickers.first { $0.id == sticker.id }?[keyPath: keyPath] ?? sticker[keyPath: keyPath] },
            set: { value in update { $0[keyPath: keyPath] = value } }
        )
    }
}
