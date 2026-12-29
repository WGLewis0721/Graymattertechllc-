import SwiftData
import SwiftUI
import YearOSCore

/// The planner: a quiet top bar, the current page on paper, and the numbered
/// tab rail down the right edge. Replaces the sidebar.
struct PlannerWindow: View {
    @Bindable var plan: YearPlan
    var allPlans: [YearPlan]
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @SceneStorage("plannerPage") private var storedPage = PlannerPage.today.rawValue
    @SceneStorage("executeMode") private var storedExecuteMode = ExecuteMode.month.rawValue

    var body: some View {
        @Bindable var coordinator = coordinator
        HStack(spacing: 0) {
            planner
            // A plain side panel rather than the system inspector, which laid the
            // pages out at their ideal height and pushed the top bar off the window.
            if coordinator.isInspectorPresented {
                Rectangle().fill(theme.hairline).frame(width: 1)
                InspectorPanel(plan: plan)
                    .frame(width: 330)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(theme.surface)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(DecoratedBackground(section: coordinator.selection.sectionID))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: coordinator.isInspectorPresented)
        .sheet(isPresented: $coordinator.isQuickAddPresented) { QuickAddPalette(plan: plan) }
        .sheet(isPresented: $coordinator.isSearchPresented) { SearchPalette(plan: plan) }
        .sheet(isPresented: $coordinator.isEndOfDayPresented) { EndOfDayReviewSheet(plan: plan) }
        .sheet(item: $coordinator.actionEditor) { request in ActionEditorSheet(plan: plan, request: request) }
        .sheet(item: $coordinator.goalEditor) { request in GoalEditorSheet(plan: plan, request: request) }
        .sheet(item: $coordinator.importRequest) { request in ImportChoiceSheet(request: request, allPlans: allPlans) }
        .alert("Something went wrong", isPresented: Binding(
            get: { coordinator.alertMessage != nil },
            set: { if !$0 { coordinator.alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) { coordinator.alertMessage = nil }
        } message: {
            Text(coordinator.alertMessage ?? "")
        }
        .overlay(alignment: .bottom) { ToastOverlay() }
        .overlay { CelebrationBurst(trigger: coordinator.celebrationTrigger) }
        .onAppear {
            coordinator.attach(plan: plan, context: context, environment: environment)
            if let page = PlannerPage(rawValue: storedPage) { coordinator.selection = page }
            if let mode = ExecuteMode(rawValue: storedExecuteMode) { coordinator.executeMode = mode }
        }
        .onChange(of: coordinator.selection) { storedPage = coordinator.selection.rawValue }
        .onChange(of: coordinator.executeMode) { storedExecuteMode = coordinator.executeMode.rawValue }
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            coordinator.savePulse += 1
        }
    }

    /// The top bar, any notices, then the page beside the tab rail.
    private var planner: some View {
        @Bindable var coordinator = coordinator
        return VStack(spacing: 0) {
            PlannerTopBar(plan: plan, allPlans: allPlans)
            if let notice = environment.persistenceNotice {
                NoticeBanner(text: notice).padding(.horizontal, theme.space(4))
            }
            if plan.isDemo {
                NoticeBanner(text: "You're reading a sample plan for a fictional person. Nothing here is yours.",
                             actionTitle: "Start my own plan") { coordinator.startNewYearPlan() }
                    .padding(.horizontal, theme.space(4))
            }
            HStack(spacing: 0) {
                ZStack {
                    page
                        .id(coordinator.selection)
                        .transition(pageTransition)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipped()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: coordinator.selection)
                TabRail(selection: $coordinator.selection)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    /// Pages crossfade with a slight horizontal shift; Reduce Motion keeps the fade.
    private var pageTransition: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(insertion: .opacity.combined(with: .offset(x: 14)), removal: .opacity)
    }

    @ViewBuilder
    private var page: some View {
        switch coordinator.selection {
        case .today: TodayView(plan: plan)
        case .contents: ContentsPage(plan: plan)
        case .settings: SettingsView(embedded: true)
        case .section(let section):
            switch section {
            case .identity: IdentityPage(plan: plan)
            case .annualGoals: AnnualGoalsPage(plan: plan)
            case .ordinaryTuesday: OrdinaryTuesdayPage(plan: plan)
            case .body, .business, .brand, .brain, .bank, .being:
                PillarPage(plan: plan, area: section.pillar ?? .body)
            case .fourQuarters: QuartersPage(plan: plan)
            case .monthlyPages: MonthlyPagesPage(plan: plan)
            case .priceTag: PriceTagPage(plan: plan)
            case .monthlyBreakdown: BudgetView(plan: plan)
            case .fundingStrategy: FundingStrategyPage(plan: plan)
            case .weeklyMonthlyReviews: ReviewView(plan: plan, scope: .weeklyMonthly)
            case .quarterlyAnnualReviews: ReviewView(plan: plan, scope: .quarterlyAnnual)
            }
        }
    }
}

// MARK: - Top bar

/// Wordmark left; "All changes saved", Search, Contents, Today and a quiet menu right.
struct PlannerTopBar: View {
    var plan: YearPlan
    var allPlans: [YearPlan]
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""
    @State private var showsSaved = true
    @State private var fadeTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: theme.space(2.5)) {
                Wordmark(subtitle: plan.displayTitle)
                    .padding(.leading, 76)
                Spacer(minLength: theme.space(2))
                SavedIndicator(visible: showsSaved)
                link("Search") { coordinator.isSearchPresented = true }
                    .accessibilityIdentifier("toolbar-search")
                link("Contents", current: coordinator.selection == .contents) { coordinator.show(.contents) }
                    .accessibilityIdentifier("topbar-contents")
                link("Today", current: coordinator.selection == .today) { coordinator.show(.today) }
                    .accessibilityIdentifier("topbar-today")
                menu
            }
            .padding(.trailing, theme.space(3))
            .frame(height: 52)
            Hairline()
        }
        .background(theme.background)
        .onChange(of: coordinator.savePulse) { pulse() }
    }

    private func link(_ title: String, current: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(theme.font(.label))
                .foregroundStyle(current ? theme.ink : theme.inkSecondary)
                .underline(current, color: theme.gold)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(current ? .isSelected : [])
    }

    private var menu: some View {
        Menu {
            Section("Year plans") {
                ForEach(allPlans.filter(\.isOnboarded)) { other in
                    Button("\(String(other.year)) · \(other.displayTitle)\(other.id == plan.id ? "  ✓" : "")") {
                        selectedPlanID = other.id.uuidString
                    }
                }
                Button("New Year Plan…") { coordinator.startNewYearPlan() }
            }
            Divider()
            Button("Quick Add…") { coordinator.isQuickAddPresented = true }
            Button("Export Planner PDF…") { coordinator.exportPDF() }
            Button("Export JSON…") { coordinator.exportJSON() }
            Button("Export Budget CSV…") { _ = ExportService.exportCSV(plan: plan, scenario: .dream) }
            Button("Print This Page…") { coordinator.printCurrentSection() }
            Divider()
            Button("Theme Studio…") { openWindow(id: "theme-studio") }
            Button("Settings") { coordinator.show(.settings) }
        } label: {
            Text("More")
                .font(theme.font(.label))
                .foregroundStyle(theme.inkSecondary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityIdentifier("toolbar-export")
        .accessibilityLabel("More: plans, export, print, themes and settings")
    }

    private func pulse() {
        showsSaved = false
        fadeTask?.cancel()
        fadeTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            showsSaved = true
        }
    }
}

// MARK: - Tab rail

/// Numbered tabs 01 to 16 down the right edge. Colors alternate ink, accent,
/// tan and deep paper; the current tab is tan and a little wider.
struct TabRail: View {
    @Binding var selection: PlannerPage
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            let count = CGFloat(PlannerSection.allCases.count)
            let tabHeight = max(min(34, (geo.size.height - theme.space(4) - count) / count), 18)
            VStack(alignment: .trailing, spacing: 1) {
                ForEach(Array(PlannerSection.allCases.enumerated()), id: \.element) { index, section in
                    let isCurrent = selection == .section(section)
                    Button {
                        selection = .section(section)
                    } label: {
                        Text(section.numberLabel)
                            .font(theme.font(.printSans(10, isCurrent ? .bold : .medium)))
                            .monospacedDigit()
                            .foregroundStyle(isCurrent ? theme.onGold : theme.railText(index))
                            .frame(width: isCurrent ? 36 : 28, height: tabHeight)
                            .background(isCurrent ? theme.gold : theme.railColor(index))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("\(section.numberLabel) \(section.title)")
                    .accessibilityLabel(section.accessibilityName)
                    .accessibilityAddTraits(isCurrent ? .isSelected : [])
                    .accessibilityIdentifier("tab-\(section.numberLabel)")
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .padding(.top, theme.space(2))
        }
        .frame(width: 40)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Planner sections")
    }
}

// MARK: - Toasts and import

/// Undo notices for completing, moving and deleting: a sharp ink strip.
struct ToastOverlay: View {
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        if let toast = coordinator.toast {
            HStack(spacing: theme.space(2)) {
                Text(toast.message)
                    .font(theme.font(.callout))
                    .foregroundStyle(theme.onBand)
                    .lineLimit(2)
                    .accessibilityLabel(toast.message)
                    .accessibilityIdentifier("toast-message")
                if let undo = toast.undo {
                    Button("Undo") {
                        undo()
                        coordinator.toast = nil
                    }
                    .buttonStyle(.plain)
                    .font(theme.font(.button))
                    .foregroundStyle(theme.bandMuted)
                    .underline()
                    .accessibilityIdentifier("toast-undo")
                }
                Button {
                    coordinator.toast = nil
                } label: {
                    Image(systemName: "xmark").foregroundStyle(theme.onBand.opacity(0.7))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
            }
            .padding(.horizontal, theme.space(2.5))
            .padding(.vertical, theme.space(1.5))
            .background(Rectangle().fill(theme.band))
            .padding(.bottom, theme.space(3))
            .transition(.opacity)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.updatesFrequently)
        }
    }
}

/// Merge-or-replace choice after picking a JSON export.
struct ImportChoiceSheet: View {
    var request: ImportRequest
    var allPlans: [YearPlan]
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Import", title: "\(String(request.archive.plan.year)) · \(request.archive.plan.title)",
                           subtitle: "\(request.archive.goals.count) goals, \(request.archive.actions.count) actions, \(request.archive.budgetItems.count) budget items.")
            if !request.issues.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    QuietLabel(text: "Small problems that will be fixed on import")
                    ForEach(Array(request.issues.prefix(6).enumerated()), id: \.offset) { _, issue in
                        Text(issue.message).font(theme.font(.helper)).foregroundStyle(theme.inkSecondary)
                    }
                }
            }
            Text("Replace swaps in this file exactly as exported (any plan with the same id is replaced). Merge folds it into the plan you have open, keeping the most recently edited copy of each item.")
                .font(theme.font(.body))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: theme.space(2)) {
                Button("Cancel", role: .cancel) {
                    coordinator.importRequest = nil
                    dismiss()
                }
                .buttonStyle(QuietButtonStyle())
                Spacer()
                Button("Merge into open plan") {
                    coordinator.completeImport(request, mode: .merge, allPlans: allPlans)
                    dismiss()
                }
                .buttonStyle(OutlineButtonStyle())
                Button("Replace") {
                    coordinator.completeImport(request, mode: .replace, allPlans: allPlans)
                    dismiss()
                }
                .buttonStyle(AccentButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(theme.space(4))
        .frame(width: 540)
        .background(theme.background)
    }
}
