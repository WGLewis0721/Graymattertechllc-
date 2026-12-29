import AppKit
import Observation
import SwiftData
import SwiftUI
import YearOSCore

enum SidebarItem: String, CaseIterable, Identifiable, Hashable {
    case today, define, build, execute, budget, review, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "Today"
        case .define: "Define"
        case .build: "Build"
        case .execute: "Execute"
        case .budget: "Budget"
        case .review: "Review"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .define: "person.crop.circle"
        case .build: "square.stack.3d.up"
        case .execute: "calendar.circle"
        case .budget: "dollarsign.circle"
        case .review: "chart.line.uptrend.xyaxis.circle"
        case .settings: "gearshape"
        }
    }

    /// The filled symbol shown for the selected item.
    var selectedSymbol: String { symbol + ".fill" }

    var caption: String {
        switch self {
        case .today: "Actions and priorities"
        case .define: "Who you're becoming"
        case .build: "Goals by area and quarter"
        case .execute: "Months, weeks, days"
        case .budget: "Price the dream life"
        case .review: "Look back, adjust"
        case .settings: "Plans, AI, data"
        }
    }

    /// Command-1 through Command-6.
    var shortcut: KeyEquivalent? {
        switch self {
        case .today: "1"
        case .define: "2"
        case .build: "3"
        case .execute: "4"
        case .budget: "5"
        case .review: "6"
        case .settings: nil
        }
    }

    var sectionID: AppSectionID { AppSectionID(rawValue: rawValue) ?? .today }
}

enum InspectorTarget: Hashable {
    case goal(UUID), action(UUID), objective(UUID), priority(UUID)
}

enum ExecuteMode: String, CaseIterable, Identifiable {
    case month, week, day
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum BuildTab: String, CaseIterable, Identifiable {
    case annual, quarterly, glance
    var id: String { rawValue }
    var title: String {
        switch self {
        case .annual: "Annual goals"
        case .quarterly: "Quarterly"
        case .glance: "Year at a glance"
        }
    }
}

struct Toast: Identifiable {
    let id = UUID()
    var message: String
    var undo: (() -> Void)?
}

/// Requests to open an editor sheet.
struct ActionEditorRequest: Identifiable {
    let id = UUID()
    var actionID: UUID?
    var day: Date
    var priorityID: UUID?
}

struct GoalEditorRequest: Identifiable {
    let id = UUID()
    var horizon: GoalHorizon
    var area: LifeArea
    var quarter: Int?
    var parentID: UUID?
}

struct ImportRequest: Identifiable {
    let id = UUID()
    var archive: PlanArchive
    var issues: [ArchiveIssue]
}

/// The state of one window: which section is showing, what is selected,
/// which sheet is open. Menu commands reach the frontmost window's
/// coordinator through `FocusedValues`.
@MainActor
@Observable
final class WindowCoordinator {
    var selection: SidebarItem = .today
    var inspector: InspectorTarget?
    var isInspectorPresented = false
    var executeMode: ExecuteMode = .month
    var focusDate: Date = AppCalendar.today
    var buildTab: BuildTab = .annual

    var isQuickAddPresented = false
    var isSearchPresented = false
    var isEndOfDayPresented = false
    var isFocusModeActive = false
    var actionEditor: ActionEditorRequest?
    var goalEditor: GoalEditorRequest?
    var importRequest: ImportRequest?
    var alertMessage: String?
    /// Set to start onboarding for a new year from inside the app.
    var newPlanYear: Int?

    var toast: Toast?
    var celebrationTrigger = 0
    /// Observed by the menu bar, so commands enable as soon as a plan is open.
    private(set) var hasPlan = false

    @ObservationIgnored weak var plan: YearPlan?
    @ObservationIgnored var context: ModelContext?
    @ObservationIgnored weak var environment: AppEnvironment?
    @ObservationIgnored private var toastTask: Task<Void, Never>?

    func attach(plan: YearPlan, context: ModelContext, environment: AppEnvironment) {
        self.plan = plan
        self.context = context
        self.environment = environment
        hasPlan = true
    }

    // MARK: Navigation

    func show(_ item: SidebarItem) {
        selection = item
    }

    func inspect(_ target: InspectorTarget) {
        inspector = target
        isInspectorPresented = true
    }

    func openMonth(_ month: Int, year: Int) {
        focusDate = AppCalendar.current.monthStart(year: year, month: month)
        executeMode = .month
        selection = .execute
    }

    func openDay(_ day: Date) {
        focusDate = AppCalendar.current.startOfDay(day)
        executeMode = .day
        selection = .execute
    }

    /// Jumps to a search result.
    func open(_ hit: SearchHit) {
        let doc = hit.document
        switch doc.kind {
        case .goal:
            selection = .build
            inspect(.goal(doc.id))
        case .objective:
            if let date = doc.date { focusDate = date }
            executeMode = .month
            selection = .execute
            inspect(.objective(doc.id))
        case .priority:
            if let date = doc.date { focusDate = date }
            executeMode = .week
            selection = .execute
            inspect(.priority(doc.id))
        case .action:
            if let date = doc.date { focusDate = date }
            executeMode = .day
            selection = .execute
            inspect(.action(doc.id))
        case .review:
            selection = .review
        case .answer:
            selection = .define
        }
    }

    // MARK: Creating

    func newAction(on day: Date? = nil, priorityID: UUID? = nil) {
        let target = day ?? (selection == .execute ? focusDate : AppCalendar.today)
        actionEditor = ActionEditorRequest(actionID: nil, day: target, priorityID: priorityID)
    }

    func edit(_ action: DailyAction) {
        actionEditor = ActionEditorRequest(actionID: action.id, day: action.date, priorityID: nil)
    }

    func newGoal(horizon: GoalHorizon = .annual, area: LifeArea = .business, quarter: Int? = nil, parentID: UUID? = nil) {
        goalEditor = GoalEditorRequest(horizon: horizon, area: area, quarter: quarter, parentID: parentID)
    }

    func startNewYearPlan() {
        let year = plan.map { $0.year + 1 } ?? PlanBuilder.suggestedYear()
        newPlanYear = year
    }

    // MARK: Feedback

    func showToast(_ message: String, undo: (() -> Void)? = nil) {
        toast = Toast(message: message, undo: undo)
        toastTask?.cancel()
        let id = toast?.id
        toastTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled, let self, self.toast?.id == id else { return }
            self.toast = nil
        }
    }

    func celebrate() { celebrationTrigger += 1 }

    // MARK: Actions on the plan

    /// Toggles an action with celebration and an undo.
    func toggle(_ action: DailyAction) {
        guard let context else { return }
        let before = action.status
        let after = PlanOps.toggle(action, context: context)
        if after == .done {
            celebrate()
            if let plan, PlanOps.actions(on: action.date, in: plan).filter({ $0.status.countsTowardPlan }).allSatisfy(\.isDone),
               let message = environment?.themeStore.current.copy.celebrationMessage, !message.isEmpty {
                showToast(message, undo: { [weak self] in self?.restoreStatus(action, before) })
                return
            }
            showToast("Done: \(action.title)", undo: { [weak self] in self?.restoreStatus(action, before) })
        }
    }

    func restoreStatus(_ action: DailyAction, _ status: ActionStatus) {
        guard let context else { return }
        PlanOps.setStatus(action, status, context: context)
    }

    func skip(_ action: DailyAction) {
        guard let context else { return }
        let before = action.status
        PlanOps.setStatus(action, .skipped, context: context)
        showToast("Skipped: \(action.title)", undo: { [weak self] in self?.restoreStatus(action, before) })
    }

    func moveToTomorrow(_ action: DailyAction) {
        guard let context, let plan else { return }
        let before = action.status
        let copy = PlanOps.move(action, to: AppCalendar.current.addingDays(1, to: action.date), plan: plan, context: context)
        showToast("Moved to tomorrow: \(action.title)", undo: { [weak self] in
            guard let self, let context = self.context else { return }
            PlanOps.purge(copy, context: context)
            PlanOps.setStatus(action, before, context: context)
        })
    }

    func trash(_ action: DailyAction) {
        guard let context else { return }
        PlanOps.trash(action, context: context)
        if case .action(action.id) = inspector { inspector = nil }
        showToast("Deleted: \(action.title)", undo: { [weak self] in
            guard let context = self?.context else { return }
            PlanOps.restore(action, context: context)
        })
    }

    // MARK: Files

    var paper: PaperSize {
        PaperSize(rawValue: Prefs.store.string(forKey: Prefs.paperSize) ?? "") ?? (Locale.current.region?.identifier == "US" ? .letter : .a4)
    }

    func exportPDF() {
        guard let plan, let environment else { return }
        if let url = ExportService.exportPDF(plan: plan, theme: environment.themeStore.current, paper: paper,
                                             directory: environment.launch.exportDirectory) {
            showToast("Planner PDF saved: \(url.lastPathComponent)", undo: nil)
        }
    }

    func exportJSON() {
        guard let plan, let environment else { return }
        if let url = ExportService.exportJSON(plan: plan, directory: environment.launch.exportDirectory) {
            showToast("JSON saved: \(url.lastPathComponent)", undo: nil)
        }
    }

    func sharePDF() {
        guard let plan, let environment else { return }
        let data = PlannerPDF.render(plan: plan, theme: environment.themeStore.current, paper: paper)
        ExportService.share(data, fileName: PlannerPDF.fileName(plan, ext: "pdf"))
    }

    func shareJSON() {
        guard let plan, let data = try? ArchiveCodec.encode(ArchiveService.makeArchive(for: plan)) else { return }
        ExportService.share(data, fileName: PlannerPDF.fileName(plan, ext: "json"))
    }

    func importJSON() {
        guard let result = ExportService.chooseArchive() else { return }
        switch result {
        case .success(let archive):
            let issues = ArchiveCodec.validate(archive)
            if issues.contains(where: { $0.severity == .error }) {
                alertMessage = ArchiveError.invalid(issues.filter { $0.severity == .error }.map(\.message)).localizedDescription
            } else {
                importRequest = ImportRequest(archive: archive, issues: issues)
            }
        case .failure(let error):
            alertMessage = error.localizedDescription
        }
    }

    func completeImport(_ request: ImportRequest, mode: ArchiveService.ImportMode, allPlans: [YearPlan]) {
        guard let context else { return }
        let result = ArchiveService.importArchive(request.archive, mode: mode, target: plan, allPlans: allPlans, context: context)
        Prefs.store.set(result.id.uuidString, forKey: Prefs.selectedPlanID)
        importRequest = nil
        showToast(mode == .replace ? "Imported “\(result.title)”." : "Merged into “\(result.title)”.", undo: nil)
    }

    func printCurrentSection() {
        guard let plan, let environment else { return }
        PlannerPDF.print(plan: plan, theme: environment.themeStore.current, paper: paper,
                         sections: PlannerSection.forPrinting(selection.sectionID), headerSection: selection.title)
    }
}

struct WindowCoordinatorKey: FocusedValueKey {
    typealias Value = WindowCoordinator
}

extension FocusedValues {
    var windowCoordinator: WindowCoordinator? {
        get { self[WindowCoordinatorKey.self] }
        set { self[WindowCoordinatorKey.self] = newValue }
    }
}
