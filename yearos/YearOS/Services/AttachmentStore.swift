import Foundation

/// Files the user adds (such as the Define page photo), stored in the app's
/// own container and referenced by a path relative to it. No remote images.
enum AttachmentStore {
    static var root: URL {
        let folder = URL.applicationSupportDirectory.appendingPathComponent("YearOS", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func url(relativePath: String) -> URL {
        root.appendingPathComponent(relativePath)
    }

    /// Copies data into `Attachments/` and returns its relative path.
    static func save(_ data: Data, fileExtension: String) -> String? {
        let ext = fileExtension.isEmpty ? "png" : fileExtension.lowercased()
        let relative = "Attachments/\(UUID().uuidString).\(ext)"
        return write(data, relativePath: relative) ? relative : nil
    }

    @discardableResult
    static func write(_ data: Data, relativePath: String) -> Bool {
        guard !relativePath.contains(".."), !relativePath.hasPrefix("/") else { return false }
        let target = url(relativePath: relativePath)
        do {
            try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: target, options: .atomic)
            return true
        } catch {
            NSLog("YearOS: couldn't write attachment: \(error.localizedDescription)")
            return false
        }
    }

    static func data(relativePath: String) -> Data? {
        guard !relativePath.contains("..") else { return nil }
        return try? Data(contentsOf: url(relativePath: relativePath))
    }

    static func delete(relativePath: String) {
        guard !relativePath.isEmpty, !relativePath.contains("..") else { return }
        try? FileManager.default.removeItem(at: url(relativePath: relativePath))
    }
}
