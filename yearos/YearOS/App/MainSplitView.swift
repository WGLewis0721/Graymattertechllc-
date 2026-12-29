import SwiftData
import SwiftUI
import YearOSCore

/// Sidebar, section content and the inspector, plus the window's sheets.
struct MainSplitView: View {
    @Bindable var plan: YearPlan
    var allPlans: [YearPlan]
    @Environment(AppEnvironment.self) private var environment
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.openWindow) private var openWindow
    @SceneStorage("sidebarSelection") private var storedSelection = SidebarItem.today.rawValue
    @SceneStorage("executeMode") private var storedExecuteMode = ExecuteMode.month.rawValue
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""

    var body: some View {
        @Bindable var coordinator = coordinator
        NavigationSplitView {
            SidebarView(plan: plan, selection: $coordinator.selection)
                .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 300)
        } detail: {
            detail
                .inspector(isPresented: $coordinator.isInspectorPresented) {
                    InspectorPanel(plan: plan)
                        .inspectorColumnWidth(min: 280, ideal: 320, max: 420)
                }
                .toolbar { toolbar }
        }
        .navigationTitle(coordinator.selection.title)
        .navigationSubtitle(plan.displayTitle)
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
            if let item = SidebarItem(rawValue: storedSelection) { coordinator.selection = item }
            if let mode = ExecuteMode(rawValue: storedExecuteMode) { coordinator.executeMode = mode }
        }
        .onChange(of: coordinator.selection) { storedSelection = coordinator.selection.rawValue }
        .onChange(of: coordinator.executeMode) { storedExecuteMode = coordinator.executeMode.rawValue }
    }

    @ViewBuilder
    private var detail: some View {
        VStack(spacing: 0) {
            if let notice = environment.persistenceNotice {
                NoticeBanner(symbol: "exclamationmark.triangle", text: notice)
                    .padding([.horizontal, .top], theme.space(2))
            }
            if plan.isDemo {
                NoticeBanner(symbol: "sparkles", text: "You're exploring a sample plan for a fictional person. Nothing here is yours.",
                             actionTitle: "Start my own plan") { coordinator.startNewYearPlan() }
                    .padding([.horizontal, .top], theme.space(2))
            }
            section
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipped()
        }
        .background(DecoratedBackground(section: coordinator.selection.sectionID))
    }

    @ViewBuilder
    private var section: some View {
        switch coordinator.selection {
        case .today: TodayView(plan: plan)
        case .define: DefineView(plan: plan)
        case .build: BuildView(plan: plan)
        case .execute: ExecuteView(plan: plan)
        case .budget: BudgetView(plan: plan)
        case .review: ReviewView(plan: plan)
        case .settings: SettingsView(embedded: true)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Menu {
                ForEach(allPlans.filter(\.isOnboarded)) { other in
                    Button {
                        selectedPlanID = other.id.uuidString
                    } label: {
                        if other.id == plan.id {
                            Label("\(String(other.year)) · \(other.displayTitle)", systemImage: "checkmark")
                        } else {
                            Text("\(String(other.year)) · \(other.displayTitle)")
                        }
                    }
                }
                Divider()
                Button("New Year Plan…") { coordinator.startNewYearPlan() }
            } label: {
                Label(String(plan.year), systemImage: "calendar.badge.clock")
            }
            .help("Switch year plan")
            .accessibilityLabel("Year plan \(plan.year). Switch plans")
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                coordinator.isQuickAddPresented = true
            } label: {
                Label("Quick Add", systemImage: "plus")
            }
            .help("Quick add (⌘K)")
            Button {
                coordinator.isSearchPresented = true
            } label: {
                Label("Search", systemImage: "magnifyingglass")
            }
            .help("Search everything (⌘F)")
            .accessibilityIdentifier("toolbar-search")
            Menu {
                Button("Planner PDF…") { coordinator.exportPDF() }
                Button("JSON Export…") { coordinator.exportJSON() }
                Button("Budget CSV…") { _ = ExportService.exportCSV(plan: plan, scenario: .dream) }
                Divider()
                Button("Share Planner PDF…") { coordinator.sharePDF() }
                Button("Share JSON Export…") { coordinator.shareJSON() }
                Divider()
                Button("Print This Section…") { coordinator.printCurrentSection() }
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            .help("Export, share or print (⌘E)")
            .accessibilityIdentifier("toolbar-export")
            Button {
                openWindow(id: "theme-studio")
            } label: {
                Label("Customize", systemImage: "paintpalette")
            }
            .help("Theme Studio: make it yours")
        }
    }
}

struct SidebarView: View {
    var plan: YearPlan
    @Binding var selection: SidebarItem
    @Environment(\.theme) private var theme
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        List(selection: Binding(get: { Optional(selection) }, set: { if let s = $0 { selection = s } })) {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(plan.year))
                        .font(theme.font(.numeral(30)))
                        .foregroundStyle(theme.accent)
                    Text(plan.title)
                        .font(theme.font(.headline))
                        .fixedSize(horizontal: false, vertical: true)
                    if !theme.spec.copy.tagline.isEmpty {
                        Text(theme.spec.copy.tagline)
                            .font(theme.font(.caption))
                            .foregroundStyle(theme.inkSecondary)
                    }
                }
                .padding(.vertical, 6)
                .accessibilityElement(children: .combine)
                .selectionDisabled()
            }
            Section("Operating system") {
                ForEach(SidebarItem.allCases.filter { $0 != .settings }) { item in
                    sidebarRow(item)
                }
            }
            Section {
                sidebarRow(.settings)
                Button {
                    openWindow(id: "theme-studio")
                } label: {
                    Label("Theme Studio", systemImage: "paintpalette")
                }
                .buttonStyle(.plain)
                .selectionDisabled()
            }
        }
        .listStyle(.sidebar)
    }

    private func sidebarRow(_ item: SidebarItem) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                Text(item.caption).font(.caption2).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: selection == item ? item.selectedSymbol : item.symbol)
                .symbolRenderingMode(.hierarchical)
        }
        .tag(item)
        .accessibilityIdentifier("sidebar-\(item.rawValue)")
        .accessibilityLabel(item.title)
        .accessibilityHint(item.caption)
    }
}

/// Undo toasts for completing, moving and deleting.
struct ToastOverlay: View {
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        if let toast = coordinator.toast {
            HStack(spacing: theme.space(1.5)) {
                Text(toast.message)
                    .font(theme.font(.callout))
                    .foregroundStyle(theme.onAccent)
                    .lineLimit(2)
                    .accessibilityLabel(toast.message)
                    .accessibilityIdentifier("toast-message")
                if let undo = toast.undo {
                    Button("Undo") {
                        undo()
                        coordinator.toast = nil
                    }
                    .buttonStyle(.plain)
                    .font(theme.font(.headline))
                    .foregroundStyle(theme.onAccent)
                    .underline()
                    .accessibilityIdentifier("toast-undo")
                }
                Button {
                    coordinator.toast = nil
                } label: {
                    Image(systemName: "xmark").foregroundStyle(theme.onAccent.opacity(0.8))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
            }
            .padding(.horizontal, theme.space(2))
            .padding(.vertical, theme.space(1.25))
            .background(Capsule().fill(theme.accent))
            .padding(.bottom, theme.space(3))
            .transition(.move(edge: .bottom).combined(with: .opacity))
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
                    Text("Small problems that will be fixed on import:").font(theme.font(.headline))
                    ForEach(Array(request.issues.prefix(6).enumerated()), id: \.offset) { _, issue in
                        Text("• \(issue.message)").font(theme.font(.callout)).foregroundStyle(theme.inkSecondary)
                    }
                }
            }
            Text("Replace swaps in this file exactly as exported (any plan with the same id is replaced). Merge folds it into the plan you have open, keeping the most recently edited copy of each item.")
                .font(theme.font(.callout))
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Cancel", role: .cancel) {
                    coordinator.importRequest = nil
                    dismiss()
                }
                Spacer()
                Button("Merge into Open Plan") {
                    coordinator.completeImport(request, mode: .merge, allPlans: allPlans)
                    dismiss()
                }
                Button("Replace") {
                    coordinator.completeImport(request, mode: .replace, allPlans: allPlans)
                    dismiss()
                }
                .buttonStyle(AccentButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(theme.space(3))
        .frame(width: 520)
    }
}
