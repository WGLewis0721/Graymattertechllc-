import SwiftData
import SwiftUI
import YearOSCore

/// Export, import, iCloud, the sample plan and the trash.
struct DataSettingsPane: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.modelContext) private var context
    @Query(sort: \YearPlan.year) private var plans: [YearPlan]
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""
    @AppStorage(Prefs.iCloudSync) private var iCloudSync = false
    @State private var message = ""

    private var current: YearPlan? {
        plans.first { $0.id.uuidString == selectedPlanID } ?? plans.last(where: \.isOnboarded)
    }

    var body: some View {
        Form {
            Section("Export and import") {
                HStack {
                    Button("Export Planner PDF…") {
                        guard let current else { return }
                        let paper = PaperSize(rawValue: Prefs.store.string(forKey: Prefs.paperSize) ?? "") ?? .letter
                        if let url = ExportService.exportPDF(plan: current, theme: environment.themeStore.current, paper: paper, directory: nil) {
                            message = "Saved \(url.lastPathComponent)."
                        }
                    }
                    Button("Export JSON…") {
                        guard let current else { return }
                        if let url = ExportService.exportJSON(plan: current, directory: nil) { message = "Saved \(url.lastPathComponent)." }
                    }
                }
                .disabled(current == nil)
                Text("JSON exports contain the whole plan (including your photo) in a documented format. Import them from File → Import JSON, choosing to merge or replace.")
                    .themeFont(.helper).foregroundStyle(.secondary)
                if !message.isEmpty { Text(message).themeFont(.helper) }
            }
            Section("iCloud") {
                Toggle("Sync with iCloud (takes effect after restarting)", isOn: $iCloudSync)
                Text("When on, your plans sync through your own private iCloud database to your other Macs signed into the same Apple Account. Apple stores the data; \(Brand.appName) has no server. Your API key and theme files don't sync. iCloud needs the app signed with an Apple Developer team that has the iCloud capability; if it isn't, the app keeps working locally and tells you why.")
                    .themeFont(.helper).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                LabeledContent("Status", value: environment.isSyncing ? "Syncing with iCloud" : "Stored on this Mac only")
            }
            Section("Sample plan") {
                let demos = plans.filter(\.isDemo)
                if demos.isEmpty {
                    Button("Add a sample plan to explore") {
                        let demo = DemoData.createDemoPlan(year: PlanBuilder.suggestedYear(), context: context)
                        selectedPlanID = demo.id.uuidString
                    }
                } else {
                    Button("Delete the sample plan", role: .destructive) {
                        for demo in demos {
                            if selectedPlanID == demo.id.uuidString { selectedPlanID = "" }
                            PlanOps.deletePlan(demo, context: context)
                        }
                        message = "Sample plan deleted."
                    }
                }
                Text("The sample belongs to a fictional person and is kept as a separate plan, never mixed with yours.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
            if let current {
                TrashSection(plan: current)
            }
            #if DEBUG
            Section("Developer") {
                Button("Add 5,000 test actions to the open plan") {
                    if let current { DemoData.addStressTestActions(count: 5000, to: current, context: context) }
                }
            }
            #endif
            Section("Where your data lives") {
                Text(Persistence.storeURL.deletingLastPathComponent().path)
                    .themeFont(.helper).monospaced()
                    .textSelection(.enabled)
                Button("Show in Finder") { ExportService.revealInFinder(Persistence.storeURL) }
            }
        }
        .formStyle(.grouped)
    }
}

private struct TrashSection: View {
    var plan: YearPlan
    @Environment(\.modelContext) private var context

    var body: some View {
        Section("Recently deleted actions") {
            let trashed = plan.trashedActions
            if trashed.isEmpty {
                Text("Nothing in the trash. Deleted actions stay here for 30 days.").themeFont(.helper).foregroundStyle(.secondary)
            }
            ForEach(trashed.prefix(50)) { action in
                HStack {
                    VStack(alignment: .leading) {
                        Text(action.title)
                        Text("\(Formatters.shortDay(action.date)) · deleted \(Formatters.monthDay(action.deletedAt ?? Date()))")
                            .themeFont(.helper).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Restore") { PlanOps.restore(action, context: context) }
                    Button("Delete Now", role: .destructive) { PlanOps.purge(action, context: context) }
                }
            }
            if trashed.count > 1 {
                Button("Empty Trash", role: .destructive) {
                    trashed.forEach { context.delete($0) }
                    PlanOps.save(context)
                }
            }
        }
    }
}
