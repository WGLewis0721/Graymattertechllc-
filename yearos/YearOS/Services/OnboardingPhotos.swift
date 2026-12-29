import AppKit
import Foundation

/// The photographs beside the onboarding questions and behind the cover and
/// ready screens. Each one can be replaced with the person's own picture in
/// Settings; replacements live in the app's container, never in the plan.
///
/// The bundled photographs are from Pexels (pexels.com), used under the
/// Pexels license. See docs/PHOTO_CREDITS.md for each photo's page.
@MainActor
enum OnboardingPhotos {
    struct Info {
        var focusX: Double
        var pexelsID: Int
    }

    /// Horizontal focus (0 left … 1 right) for cropping, and the source photo.
    static let manifest: [String: Info] = {
        let raw: [String: (focusX: Double, pexelsID: Int)] = [
        "cover": (focusX: 0.5, pexelsID: 8730787),
        "ready": (focusX: 0.5, pexelsID: 19658083),
        "q01-vision": (focusX: 0.5, pexelsID: 8731034),
        "q02-five": (focusX: 0.5, pexelsID: 20562278),
        "q03-why": (focusX: 0.55, pexelsID: 1181649),
        "q04-leaving": (focusX: 0.4, pexelsID: 19399818),
        "q05-standing": (focusX: 0.5, pexelsID: 33944307),
        "q06-identity": (focusX: 0.6, pexelsID: 15523610),
        "q08-standards": (focusX: 0.55, pexelsID: 11025214),
        "q09-business": (focusX: 0.5, pexelsID: 5717199),
        "q10-work": (focusX: 0.6, pexelsID: 5717311),
        "q11-brand": (focusX: 0.5, pexelsID: 19222075),
        "q12-body": (focusX: 0.45, pexelsID: 3059981),
        "q13-strength": (focusX: 0.55, pexelsID: 25599839),
        "q14-brain": (focusX: 0.5, pexelsID: 6077161),
        "q15-being": (focusX: 0.35, pexelsID: 6860405),
        "q16-bank": (focusX: 0.5, pexelsID: 8837187),
        "q17-pricetag": (focusX: 0.55, pexelsID: 16385801),
        "q18-funding": (focusX: 0.6, pexelsID: 8837769),
        "q19-tuesday": (focusX: 0.66, pexelsID: 7901765),
        "q20-return": (focusX: 0.5, pexelsID: 33359326),
        ]
        return raw.mapValues { Info(focusX: $0.focusX, pexelsID: $0.pexelsID) }
    }()

    /// Every replaceable slot, in the order the questions use them.
    static var slots: [String] { manifest.keys.sorted() }

    static func focusX(_ name: String) -> Double { manifest[name]?.focusX ?? 0.5 }

    static var overrideFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("YearOS/Photos", isDirectory: true)
    }

    static func overrideURL(_ name: String) -> URL {
        overrideFolder.appendingPathComponent(name + ".jpg")
    }

    static func hasOverride(_ name: String) -> Bool {
        FileManager.default.fileExists(atPath: overrideURL(name).path)
    }

    private static var cache: [String: NSImage] = [:]

    /// The person's replacement if there is one, otherwise the bundled photograph.
    static func image(_ name: String) -> NSImage? {
        if let cached = cache[name] { return cached }
        let image = (hasOverride(name) ? NSImage(contentsOf: overrideURL(name)) : nil) ?? NSImage(named: name)
        if let image { cache[name] = image }
        return image
    }

    /// Saves a replacement photograph as JPEG. Returns false if the file isn't an image.
    @discardableResult
    static func replace(_ name: String, with source: URL) -> Bool {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        guard let image = NSImage(contentsOf: source),
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85]) else { return false }
        do {
            try FileManager.default.createDirectory(at: overrideFolder, withIntermediateDirectories: true)
            try jpeg.write(to: overrideURL(name), options: .atomic)
            cache[name] = nil
            return true
        } catch {
            return false
        }
    }

    static func restore(_ name: String) {
        try? FileManager.default.removeItem(at: overrideURL(name))
        cache[name] = nil
    }
}
