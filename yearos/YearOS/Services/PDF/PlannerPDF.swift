import AppKit
import PDFKit
import SwiftUI
import YearOSCore

/// Which parts of the planner go into a PDF.
enum PlannerSection: String, CaseIterable, Identifiable {
    case cover, define, annual, quarterly, monthly, budget, reviews
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cover: "Cover"
        case .define: "Define"
        case .annual: "Annual goals"
        case .quarterly: "Quarterly goals"
        case .monthly: "Monthly calendars"
        case .budget: "Budget"
        case .reviews: "Reviews"
        }
    }

    /// The sections that make up the printout of one app section.
    static func forPrinting(_ section: AppSectionID) -> [PlannerSection] {
        switch section {
        case .today, .execute: [.monthly]
        case .define: [.define]
        case .build: [.annual, .quarterly]
        case .budget: [.budget]
        case .review: [.reviews]
        case .settings: allCases
        }
    }
}

/// Renders the planner as a print-ready PDF from live data. Each page is a
/// SwiftUI view drawn with `ImageRenderer` into a PDF context, so text
/// stays vector and selectable.
@MainActor
enum PlannerPDF {
    static func render(plan: YearPlan, theme: ThemeSpec, paper: PaperSize,
                       sections: [PlannerSection] = PlannerSection.allCases, headerSection: String? = nil) -> Data {
        let resolved = ResolvedTheme(spec: theme, isDark: false)
        let pages = PDFPageFactory(plan: plan, theme: resolved, paper: paper, headerSection: headerSection).pages(for: sections)
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: paper.size)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        for page in pages {
            let renderer = ImageRenderer(content:
                page
                    .frame(width: paper.size.width, height: paper.size.height)
                    .environment(\.theme, resolved)
                    .environment(\.colorScheme, .light)
            )
            renderer.proposedSize = ProposedViewSize(paper.size)
            renderer.render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return data as Data
    }

    /// Writes the PDF into the temporary folder for sharing and returns its URL.
    static func temporaryFile(plan: YearPlan, theme: ThemeSpec, paper: PaperSize) -> URL? {
        let data = render(plan: plan, theme: theme, paper: paper)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(plan, ext: "pdf"))
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    static func fileName(_ plan: YearPlan, ext: String) -> String {
        let safe = plan.title.components(separatedBy: CharacterSet(charactersIn: "/\\:?%*|\"<>")).joined()
        return "\(Brand.appName) \(plan.year) – \(safe).\(ext)"
    }

    /// Prints the given sections with the system print panel.
    static func print(plan: YearPlan, theme: ThemeSpec, paper: PaperSize, sections: [PlannerSection], headerSection: String) {
        let data = render(plan: plan, theme: theme, paper: paper, sections: sections, headerSection: headerSection)
        guard let document = PDFDocument(data: data) else { return }
        let info = NSPrintInfo.shared.copy() as? NSPrintInfo ?? NSPrintInfo.shared
        info.paperSize = NSSize(width: paper.size.width, height: paper.size.height)
        info.topMargin = 0
        info.bottomMargin = 0
        info.leftMargin = 0
        info.rightMargin = 0
        guard let operation = document.printOperation(for: info, scalingMode: .pageScaleToFit, autoRotate: true) else { return }
        operation.jobTitle = fileName(plan, ext: "pdf")
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        _ = operation.run()
    }
}
