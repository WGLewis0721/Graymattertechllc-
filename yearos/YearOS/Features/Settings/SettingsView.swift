import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import YearOSCore

/// Settings, shown both in the Settings window (⌘,) and as a planner page.
/// The window uses native tabs; the planner page uses a quiet editorial tab row.
struct SettingsView: View {
    var embedded = false
    @Environment(\.theme) private var theme
    @State private var pane: Pane = .plans

    enum Pane: String, CaseIterable, Identifiable {
        case plans, appearance, photographs, ai, reminders, data
        var id: String { rawValue }
        var title: String {
            switch self {
            case .plans: "Plans"
            case .appearance: "Appearance"
            case .photographs: "Photographs"
            case .ai: "AI"
            case .reminders: "Reminders"
            case .data: "Data"
            }
        }
    }

    var body: some View {
        if embedded {
            embeddedBody
        } else {
            TabView {
                ForEach(Pane.allCases) { pane in
                    paneView(pane).tabItem { Text(pane.title) }
                }
            }
            .padding(theme.space(1))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    private var embeddedBody: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            VStack(alignment: .leading, spacing: theme.space(1)) {
                QuietLabel(text: "Your copy of \(Brand.appName)")
                EditorialHeadline(text: "Settings, *kept simple*", role: .pageTitle)
            }
            HStack(spacing: theme.space(3)) {
                ForEach(Pane.allCases) { item in
                    Button {
                        pane = item
                    } label: {
                        Text(item.title)
                            .font(theme.font(.label))
                            .foregroundStyle(pane == item ? theme.ink : theme.inkSecondary)
                            .padding(.vertical, theme.space(0.75))
                            .overlay(alignment: .bottom) {
                                if pane == item { Rectangle().fill(theme.gold).frame(height: 2) }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(pane == item ? .isSelected : [])
                }
                Spacer()
            }
            .hairlineBelow()
            paneView(pane)
                .scrollContentBackground(.hidden)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, theme.space(7))
        .padding(.top, theme.space(5))
        .frame(maxWidth: 1040, maxHeight: .infinity, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func paneView(_ pane: Pane) -> some View {
        switch pane {
        case .plans: PlanSettingsPane()
        case .appearance: AppearanceSettingsPane()
        case .photographs: PhotosSettingsPane()
        case .ai: AISettingsPane()
        case .reminders: RemindersSettingsPane()
        case .data: DataSettingsPane()
        }
    }
}

// MARK: - Plans

struct PlanSettingsPane: View {
    @Query(sort: \YearPlan.year) private var plans: [YearPlan]
    @Environment(\.modelContext) private var context
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""
    @AppStorage(Prefs.neutralWording) private var neutralWording = false
    @AppStorage(Prefs.todayGrouping) private var grouping = TodayGrouping.area.rawValue
    @AppStorage(Prefs.endOfDayHour) private var endOfDayHour = 19
    @State private var planToDelete: YearPlan?

    var body: some View {
        Form {
            Section("Year plans") {
                ForEach(plans) { plan in
                    PlanSettingsRow(plan: plan, isSelected: plan.id.uuidString == selectedPlanID) {
                        selectedPlanID = plan.id.uuidString
                    } onDelete: {
                        planToDelete = plan
                    }
                }
                Text("To start a new year, use File → New Year Plan. Your identity statement and leaving-behind list carry forward as a starting point.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
            Section("Wording and Today") {
                Toggle("Word the first prompt as “the person you want to become”", isOn: $neutralWording)
                Picker("Group today's actions", selection: $grouping) {
                    ForEach(TodayGrouping.allCases) { Text($0.displayName).tag($0.rawValue) }
                }
                Picker("Show the end-of-day review after", selection: $endOfDayHour) {
                    ForEach(14...23, id: \.self) { hour in
                        Text(AppCalendar.current.date(year: 2027, month: 1, day: 1, hour: hour).formatted(date: .omitted, time: .shortened)).tag(hour)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Delete “\(planToDelete?.title ?? "")”?", isPresented: Binding(
            get: { planToDelete != nil }, set: { if !$0 { planToDelete = nil } }
        )) {
            Button("Delete Plan and Everything in It", role: .destructive) {
                if let plan = planToDelete {
                    if selectedPlanID == plan.id.uuidString { selectedPlanID = "" }
                    PlanOps.deletePlan(plan, context: context)
                }
                planToDelete = nil
            }
        } message: {
            Text("This permanently deletes the plan's goals, actions, budget and reviews. Export JSON first if you might want it back.")
        }
    }
}

private struct PlanSettingsRow: View {
    @Bindable var plan: YearPlan
    var isSelected: Bool
    var onOpen: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                TextField("Title", text: $plan.title).textFieldStyle(.plain).themeFont(.headline)
                HStack(spacing: 6) {
                    Text(String(plan.year))
                    if plan.isDemo { Text("Sample data").foregroundStyle(.secondary) }
                    if !plan.isOnboarded { Text("Setup not finished").foregroundStyle(.secondary) }
                }
                .themeFont(.helper)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Picker("Status", selection: $plan.status) {
                ForEach(PlanStatus.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }
            .labelsHidden()
            .frame(width: 110)
            Button(isSelected ? "Open" : (plan.isOnboarded ? "Switch to" : "Continue setup"), action: onOpen)
                .disabled(isSelected)
            Button(role: .destructive, action: onDelete) { Image(systemName: "trash") }
                .buttonStyle(.borderless)
                .accessibilityLabel("Delete \(plan.title)")
        }
    }
}

// MARK: - Appearance

struct AppearanceSettingsPane: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.openWindow) private var openWindow
    @AppStorage(Prefs.appearance) private var appearance = AppearanceChoice.system.rawValue
    @AppStorage(Prefs.menuBarExtra) private var menuBarExtra = false
    @AppStorage(Prefs.paperSize) private var paper = PaperSize.letter.rawValue
    @AppStorage(Prefs.voiceInput) private var voiceInput = true

    var body: some View {
        Form {
            Section("Look") {
                Picker("Appearance", selection: $appearance) {
                    ForEach(AppearanceChoice.allCases) { Text($0.displayName).tag($0.rawValue) }
                }
                LabeledContent("Theme", value: environment.themeStore.current.name)
                Button("Open Theme Studio…") { openWindow(id: "theme-studio") }
                Text("Theme Studio changes colors, fonts, corners, patterns, stickers and the check-off celebration. It can also write a prompt for any AI chat to design a theme for you.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
            Section("Voice") {
                Toggle("Speak your answers during setup", isOn: $voiceInput)
                Text("Dictation runs on this Mac only. If on-device dictation isn't available for your language, voice input stays off.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
            Section("Menu bar") {
                Toggle("Show today's actions in the menu bar", isOn: $menuBarExtra)
            }
            Section("PDF and printing") {
                Picker("Paper size", selection: $paper) {
                    ForEach(PaperSize.allCases) { Text($0.displayName).tag($0.rawValue) }
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Photographs

/// Replace any onboarding photograph with your own. Replacements stay on this Mac.
struct PhotosSettingsPane: View {
    @Environment(\.theme) private var theme
    @State private var importing: String?
    @State private var refresh = 0

    var body: some View {
        Form {
            Section {
                Text("Every photograph beside the questions, and behind the cover and the ready screen, can be your own: a vision-board picture, a place you love, a photo of you. The bundled photographs are from Pexels, used under the Pexels license.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
            Section("Photographs") {
                ForEach(OnboardingPhotos.slots, id: \.self) { name in
                    HStack(spacing: theme.space(1.5)) {
                        PhotoPanel(name: name)
                            .frame(width: 72, height: 48)
                            .id("\(name)-\(refresh)")
                        Text(label(name))
                        Spacer()
                        if OnboardingPhotos.hasOverride(name) {
                            Button("Restore original") {
                                OnboardingPhotos.restore(name)
                                refresh += 1
                            }
                        }
                        Button("Replace…") { importing = name }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .fileImporter(isPresented: Binding(get: { importing != nil }, set: { if !$0 { importing = nil } }),
                      allowedContentTypes: [.image]) { result in
            if case .success(let url) = result, let name = importing {
                OnboardingPhotos.replace(name, with: url)
                refresh += 1
            }
            importing = nil
        }
    }

    private func label(_ name: String) -> String {
        switch name {
        case "cover": return "Cover"
        case "ready": return "Ready screen and annual review"
        default:
            let number = name.dropFirst().prefix(2)
            let questions = OnboardingScript.questions(year: 2027, neutralWording: false)
            if let n = Int(number), let q = questions.first(where: { $0.number == n }) {
                return "Question \(n) · \(q.section)"
            }
            return name
        }
    }
}

// MARK: - AI

struct AISettingsPane: View {
    @Environment(AppEnvironment.self) private var environment
    @State private var key = ""
    @State private var status = ""
    @State private var isTesting = false

    var body: some View {
        @Bindable var ai = environment.ai
        Form {
            Section {
                Toggle("Turn on AI features", isOn: $ai.isEnabled)
                    .accessibilityIdentifier("ai-enabled")
                Text("Off by default. When off, every AI button is hidden and \(Brand.appName) works exactly the same: everything AI drafts can be done by hand.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
            Section("Provider") {
                Picker("Provider", selection: $ai.provider) {
                    ForEach(AIProvider.allCases) { Text($0.displayName).tag($0) }
                }
                TextField("Model", text: $ai.model, prompt: Text(ai.provider.defaultModel))
                Button("Use the default model (\(ai.provider.defaultModel))") { ai.model = ai.provider.defaultModel }
                    .buttonStyle(.link)
            }
            Section("Your API key") {
                if ai.hasKey {
                    LabeledContent("Key", value: "Saved in your Keychain")
                    Button("Remove key", role: .destructive) { ai.removeKey(); status = "Key removed." }
                } else {
                    SecureField("API key", text: $key, prompt: Text(ai.provider.keyPlaceholder))
                    HStack {
                        Button("Save to Keychain") {
                            status = ai.saveKey(key) ? "Key saved to your Keychain." : "The key couldn't be saved."
                            key = ""
                        }
                        .disabled(key.trimmingCharacters(in: .whitespaces).isEmpty)
                        Link("Get a key", destination: ai.provider.keyHelpURL)
                    }
                }
                HStack {
                    Button(isTesting ? "Testing…" : "Test connection") {
                        isTesting = true
                        Task { @MainActor in
                            status = await ai.testConnection()
                            isTesting = false
                        }
                    }
                    .disabled(!ai.hasKey || !ai.isEnabled || isTesting)
                    Text(status).themeFont(.helper).foregroundStyle(.secondary)
                }
            }
            Section("What leaves your Mac") {
                Text("Only when you press an AI button, \(Brand.appName) sends the prompt shown in the preview, directly from this Mac to \(ai.provider.host) using your own key. There is no \(Brand.appName) server. Your key is stored in the macOS Keychain, never in preferences, never logged and never included in exports. Replies come back as drafts you accept, edit or discard item by item.")
                    .themeFont(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                Toggle("Show the prompt before every request", isOn: Binding(
                    get: { !ai.disclosureAccepted }, set: { ai.disclosureAccepted = !$0 }
                ))
                if ai.provider == .anthropic {
                    Text("The default Claude model needs an Anthropic account with standard (30-day) data retention. Change the model above if your organization uses zero data retention.")
                        .themeFont(.helper).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Reminders and integrations

struct RemindersSettingsPane: View {
    @Environment(AppEnvironment.self) private var environment
    @Query private var plans: [YearPlan]
    @AppStorage(Prefs.morningReminder) private var morning = false
    @AppStorage(Prefs.morningMinutes) private var morningMinutes = 7 * 60 + 30
    @AppStorage(Prefs.eveningReminder) private var evening = false
    @AppStorage(Prefs.eveningMinutes) private var eveningMinutes = 20 * 60 + 30
    @AppStorage(Prefs.weeklyReminder) private var weekly = false
    @AppStorage(Prefs.weeklyWeekday) private var weeklyWeekday = 1
    @AppStorage(Prefs.weeklyMinutes) private var weeklyMinutes = 17 * 60
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""
    @State private var permissionNote = ""

    var body: some View {
        @Bindable var calendar = environment.calendar
        Form {
            Section("Reminders") {
                reminder("Morning planning", $morning, $morningMinutes)
                reminder("Evening review", $evening, $eveningMinutes)
                Toggle("Weekly review", isOn: $weekly)
                if weekly {
                    Picker("Day", selection: $weeklyWeekday) {
                        ForEach(1...7, id: \.self) { Text(PlanCalendar.calendarWeekdayNames[$0 - 1]).tag($0) }
                    }
                    timePicker($weeklyMinutes)
                }
                Text("The morning reminder can mark today's top action done right from the notification. Reminders are scheduled on this Mac only.")
                    .themeFont(.helper).foregroundStyle(.secondary)
                if !permissionNote.isEmpty { Text(permissionNote).themeFont(.helper).foregroundStyle(.secondary) }
            }
            Section("Calendar") {
                Toggle("Show calendar events beside actions", isOn: $calendar.isEnabled)
                Toggle("Let me add scheduled actions to my calendar", isOn: $calendar.createsEvents)
                    .disabled(!calendar.isEnabled)
                if calendar.isEnabled && !calendar.hasAccess {
                    HStack {
                        Text("\(Brand.appName) needs permission to read your calendars.").themeFont(.helper)
                        Button("Allow…") { Task { @MainActor in _ = await calendar.requestAccess() } }
                        Button("Open Privacy Settings") { calendar.openPrivacySettings() }.buttonStyle(.link)
                    }
                }
                Text("Off by default. Events are read on this Mac and never stored or sent anywhere.").themeFont(.helper).foregroundStyle(.secondary)
            }
            Section("Widgets") {
                Text("Add the Today and Weekly Priorities widgets from the desktop or Notification Center (right-click the desktop → Edit Widgets). Widgets need the app signed with your Apple Developer team; see the README.")
                    .themeFont(.helper).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onChange(of: morning) { reschedule(requesting: morning) }
        .onChange(of: evening) { reschedule(requesting: evening) }
        .onChange(of: weekly) { reschedule(requesting: weekly) }
        .onChange(of: morningMinutes) { reschedule(requesting: false) }
        .onChange(of: eveningMinutes) { reschedule(requesting: false) }
        .onChange(of: weeklyMinutes) { reschedule(requesting: false) }
        .onChange(of: weeklyWeekday) { reschedule(requesting: false) }
    }

    private func reminder(_ title: String, _ isOn: Binding<Bool>, _ minutes: Binding<Int>) -> some View {
        Group {
            Toggle(title, isOn: isOn)
            if isOn.wrappedValue { timePicker(minutes) }
        }
    }

    private func timePicker(_ minutes: Binding<Int>) -> some View {
        DatePicker("Time", selection: Binding(
            get: { AppCalendar.current.date(year: 2027, month: 1, day: 1, hour: minutes.wrappedValue / 60, minute: minutes.wrappedValue % 60) },
            set: { let hm = AppCalendar.current.hourMinute(of: $0); minutes.wrappedValue = hm.hour * 60 + hm.minute }
        ), displayedComponents: .hourAndMinute)
    }

    private func reschedule(requesting: Bool) {
        Task { @MainActor in
            if requesting {
                let granted = await environment.notifications.requestAuthorization()
                permissionNote = granted ? "" : "Notifications are turned off for \(Brand.appName) in System Settings → Notifications."
            }
            environment.notifications.reschedule(plan: plans.first { $0.id.uuidString == selectedPlanID } ?? plans.last)
        }
    }
}
