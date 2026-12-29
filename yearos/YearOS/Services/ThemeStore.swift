import Foundation
import Observation
import YearOSCore

/// The current theme and the user's saved themes, stored as JSON files in
/// Application Support/YearOS/Themes. Edits apply live and save immediately.
@MainActor
@Observable
final class ThemeStore {
    private(set) var current: ThemeSpec
    private(set) var saved: [ThemeSpec]
    /// Problems found the last time a theme was imported or pasted.
    var lastFixes: [String] = []

    private let folder: URL

    init(folder: URL) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        current = ThemeStore.read(folder.appendingPathComponent("current.json")) ?? .default
        saved = ThemeStore.readList(folder.appendingPathComponent("saved.json"))
    }

    static var defaultFolder: URL {
        URL.applicationSupportDirectory.appendingPathComponent("YearOS/Themes", isDirectory: true)
    }

    /// All built-in presets followed by the user's own themes.
    var library: [ThemeSpec] { ThemeSpec.presets + saved }

    func apply(_ theme: ThemeSpec) {
        current = theme.sanitized().theme
        persist()
    }

    /// Changes one part of the current theme, e.g. `update { $0.light.accent = "#FF0080" }`.
    func update(_ change: (inout ThemeSpec) -> Void) {
        var copy = current
        change(&copy)
        current = copy
        persist()
    }

    func resetToDefault() { apply(.default) }

    /// Saves the current theme under a name. Saving an edited preset makes
    /// a copy so the preset itself is never changed.
    func saveCurrent(as name: String) {
        let isPreset = ThemeSpec.presets.contains { $0.id == current.id }
        var theme = isPreset ? current.duplicated(named: name) : current
        theme.name = name
        if let index = saved.firstIndex(where: { $0.id == theme.id }) {
            saved[index] = theme
        } else {
            saved.append(theme)
        }
        current = theme
        persist()
    }

    func delete(_ theme: ThemeSpec) {
        saved.removeAll { $0.id == theme.id }
        persist()
    }

    /// Applies theme JSON pasted from an AI chat or a file. Returns the fixes made.
    @discardableResult
    func applyJSON(_ text: String) throws -> [String] {
        let parsed = try ThemeSpec.parse(fromText: text)
        lastFixes = parsed.fixes
        current = parsed.theme
        persist()
        return parsed.fixes
    }

    func importFile(_ url: URL) throws -> [String] {
        let text = try String(contentsOf: url, encoding: .utf8)
        return try applyJSON(text)
    }

    func exportCurrent(to url: URL) throws {
        try current.jsonString().write(to: url, atomically: true, encoding: .utf8)
    }

    // MARK: Files

    private func persist() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        do {
            try encoder.encode(current).write(to: folder.appendingPathComponent("current.json"), options: .atomic)
            try encoder.encode(saved).write(to: folder.appendingPathComponent("saved.json"), options: .atomic)
        } catch {
            NSLog("YearOS: couldn't save themes: \(error.localizedDescription)")
        }
    }

    private static func read(_ url: URL) -> ThemeSpec? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return (try? JSONDecoder().decode(ThemeSpec.self, from: data))?.sanitized().theme
    }

    private static func readList(_ url: URL) -> [ThemeSpec] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return ((try? JSONDecoder().decode([ThemeSpec].self, from: data)) ?? []).map { $0.sanitized().theme }
    }
}
