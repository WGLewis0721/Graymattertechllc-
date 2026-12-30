import XCTest
@testable import YearOSCore

/// Every theme file shipped in `yearos/Themes` must parse cleanly and stay readable.
final class BundledThemeTests: XCTestCase {
    private var themesFolder: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // YearOSCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // YearOSCore
            .deletingLastPathComponent() // yearos
            .appendingPathComponent("Themes", isDirectory: true)
    }

    func testBundledThemeFilesParseAndPassContrast() throws {
        let files = try FileManager.default.contentsOfDirectory(at: themesFolder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
        XCTAssertFalse(files.isEmpty, "No theme files found in \(themesFolder.path)")
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            let (theme, fixes) = try ThemeSpec.parse(fromText: text)
            XCTAssertTrue(fixes.isEmpty, "\(file.lastPathComponent) needed fixes: \(fixes)")
            let failing = theme.contrastReport().filter { !$0.passes }
            XCTAssertTrue(failing.isEmpty, "\(file.lastPathComponent): " + failing.map { "\($0.id) \(String(format: "%.2f", $0.ratio))" }.joined(separator: ", "))
        }
    }
}
