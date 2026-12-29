import AppKit
import Foundation
import UniformTypeIdentifiers
import YearOSCore

/// Save and open panels for PDF, JSON, CSV and theme files, plus the share sheet.
@MainActor
enum ExportService {
    /// Asks where to save (or, during UI tests, writes into the given folder). Returns the saved file.
    static func save(_ data: Data, suggestedName: String, type: UTType, directory: URL?) -> URL? {
        if let directory {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent(suggestedName)
            return (try? data.write(to: url, options: .atomic)) != nil ? url : nil
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        panel.nameFieldStringValue = suggestedName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            _ = NSAlert(error: error).runModal()
            return nil
        }
    }

    static func exportPDF(plan: YearPlan, theme: ThemeSpec, paper: PaperSize, directory: URL?) -> URL? {
        let data = PlannerPDF.render(plan: plan, theme: theme, paper: paper)
        return save(data, suggestedName: PlannerPDF.fileName(plan, ext: "pdf"), type: .pdf, directory: directory)
    }

    static func exportJSON(plan: YearPlan, directory: URL?) -> URL? {
        guard let data = try? ArchiveCodec.encode(ArchiveService.makeArchive(for: plan)) else { return nil }
        return save(data, suggestedName: PlannerPDF.fileName(plan, ext: "json"), type: .json, directory: directory)
    }

    static func exportCSV(plan: YearPlan, scenario: BudgetScenario) -> URL? {
        let lines = BudgetMath.lines(plan.budgetLines, in: scenario)
        let csv = BudgetMath.csv(BudgetMath.monthlySummaries(lines, funding: plan.fundingLines), year: plan.year)
        return save(Data(csv.utf8), suggestedName: "\(Brand.appName) \(plan.year) budget (\(scenario.displayName)).csv",
                    type: .commaSeparatedText, directory: nil)
    }

    /// Lets the user pick a JSON export and decodes it.
    static func chooseArchive() -> Result<PlanArchive, Error>? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.message = "Choose a \(Brand.appName) JSON export"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return .success(try ArchiveCodec.decode(data))
        } catch {
            return .failure(error)
        }
    }

    static func chooseFile(types: [UTType], message: String) -> URL? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = types
        panel.allowsMultipleSelection = false
        panel.message = message
        return panel.runModal() == .OK ? panel.url : nil
    }

    /// Writes data to a temporary file and opens the system share sheet for it.
    static func share(_ data: Data, fileName: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        guard (try? data.write(to: url, options: .atomic)) != nil,
              let view = NSApp.keyWindow?.contentView else { return }
        let picker = NSSharingServicePicker(items: [url])
        let anchor = NSRect(x: view.bounds.maxX - 60, y: view.bounds.maxY - 10, width: 1, height: 1)
        picker.show(relativeTo: anchor, of: view, preferredEdge: .minY)
    }

    static func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}
