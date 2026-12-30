import AppKit
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import YearOSCore

// MARK: - 01 Who I'm Becoming

/// The identity statement, centered in italic serif, then three words, the
/// belief being practiced, the why, and two bands: what's left behind and the return.
struct IdentityPage: View {
    @Bindable var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @AppStorage(Prefs.neutralWording) private var neutralWording = false

    var body: some View {
        SectionPage(section: .identity, headline: "Who I'm *becoming*",
                    deck: "Read this every morning. Change a word whenever it stops being true, or starts being too small.") {
            VStack(spacing: theme.space(1.5)) {
                QuietLabel(text: "By December 31, \(String(plan.year))")
                TextField("Identity statement", text: PlanText.answer(AnswerKey.identity, plan: plan, context: context, neutral: neutralWording),
                          prompt: Text("I want to become,").foregroundStyle(theme.inkTertiary), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(theme.font(.statement))
                    .multilineTextAlignment(.center)
                    .lineLimit(2...)
                    .frame(maxWidth: 760)
                    .accessibilityIdentifier("define-identity")
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, theme.space(3))
            .overlay(alignment: .top) { Hairline() }
            .overlay(alignment: .bottom) { Hairline() }

            HStack(alignment: .top, spacing: theme.space(5)) {
                IdentityPhoto(plan: plan)
                VStack(alignment: .leading, spacing: theme.space(3)) {
                    EditorialTextField(label: "Three words", text: PlanText.answer(AnswerKey.identityWords, plan: plan, context: context, neutral: neutralWording),
                                       placeholder: "Disciplined. Radiant. Generous.", role: .answerSerif, showsLabel: true)
                    EditorialTextField(label: "What I'm learning to believe", text: PlanText.answer(AnswerKey.identityBelief, plan: plan, context: context, neutral: neutralWording),
                                       placeholder: "I am…", role: .answerSerif, minLines: 2, showsLabel: true)
                    EditorialTextField(label: "Why \(String(plan.year)) has to be different", text: PlanText.answer(AnswerKey.visionWhy, plan: plan, context: context, neutral: neutralWording),
                                       placeholder: "Because…", role: .answer, minLines: 2, showsLabel: true)
                }
            }

            VStack(alignment: .leading, spacing: theme.space(2)) {
                DarkBand(title: "The expiration list", kind: .black)
                EditorialTextField(label: "What I'm leaving behind in \(String(plan.year - 1))", text: PlanText.answer(AnswerKey.leavingBehind, plan: plan, context: context, neutral: neutralWording),
                                   placeholder: "One per line: you'll check them off in the annual review.", role: .answer, minLines: 3, showsLabel: true)
                DarkBand(title: "The return", kind: .accent)
                EditorialTextField(label: "When a week goes sideways", text: PlanText.answer(AnswerKey.comeback, plan: plan, context: context, neutral: neutralWording),
                                   placeholder: "When I fall off, I…", role: .answer, minLines: 2, showsLabel: true)
            }
            EditedStamp(date: plan.updatedAt)
        }
    }
}

/// An optional photo the person adds themselves, stored in the app's container. Sharp corners.
struct IdentityPhoto: View {
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var isImporting = false

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            if let attachment = plan.identityPhoto,
               let image = NSImage(contentsOf: AttachmentStore.url(relativePath: attachment.relativePath)) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 200, height: 250)
                    .clipped()
                    .accessibilityLabel("Your photo")
                Button("Remove photo", role: .destructive) {
                    AttachmentStore.delete(relativePath: attachment.relativePath)
                    context.delete(attachment)
                    PlanOps.save(context)
                }
                .buttonStyle(QuietButtonStyle())
            } else {
                Button { isImporting = true } label: {
                    VStack(spacing: theme.space(1)) {
                        Text("Add a photo of the woman you're becoming")
                            .font(theme.italic(.body))
                            .foregroundStyle(theme.inkSecondary)
                            .multilineTextAlignment(.center)
                            .padding(theme.space(2))
                    }
                    .frame(width: 200, height: 250)
                    .background(Rectangle().fill(theme.surface))
                    .overlay(Rectangle().strokeBorder(theme.hairline, lineWidth: theme.hairlineWidth))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add a photo to your identity page")
            }
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.image]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            guard let data = try? Data(contentsOf: url),
                  let relative = AttachmentStore.save(data, fileExtension: url.pathExtension) else { return }
            if let old = plan.identityPhoto {
                AttachmentStore.delete(relativePath: old.relativePath)
                context.delete(old)
            }
            let attachment = Attachment(kind: "identityPhoto", relativePath: relative, originalFilename: url.lastPathComponent, plan: plan)
            context.insert(attachment)
            attachment.plan = plan
            PlanOps.save(context)
        }
    }
}

// MARK: - 02 Annual Goals

/// Identity in italic at the top; annual goals on the left; the "Now, and
/// next December" table on the right; then What's standing on black and
/// Four quarters on the accent band.
struct AnnualGoalsPage: View {
    @Bindable var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(WindowCoordinator.self) private var coordinator
    @Environment(\.theme) private var theme

    var body: some View {
        SectionPage(section: .annualGoals, headline: "Annual *goals*",
                    deck: "Where each pillar stands today, and where it will stand on December 31.") {
            if !plan.identityStatement.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(TextShortener.short(plan.identityStatement, limit: 220))
                    .font(theme.font(.statement))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.ink)
                    .frame(maxWidth: 780)
                    .frame(maxWidth: .infinity)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, theme.space(1))
            }
            HStack(alignment: .top, spacing: theme.space(5)) {
                VStack(alignment: .leading, spacing: 0) {
                    GroupLabel(text: "Annual goals", trailing: "\(plan.annualGoals.filter { $0.status == .done }.count) of \(plan.annualGoals.count) done")
                    ForEach(plan.annualGoals) { goal in GoalLine(goal: goal) }
                    InlineAddField(placeholder: "Add an annual goal", identifier: "annual-add") { title in
                        let area = AreaClassifier.infer(title) ?? .business
                        _ = PlanOps.addGoal(title, area: area, horizon: .annual, plan: plan, context: context)
                    }
                    .padding(.top, theme.space(1))
                }
                .frame(maxWidth: .infinity, alignment: .topLeading)
                NowAndDecemberTable(plan: plan)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            VStack(alignment: .leading, spacing: theme.space(2)) {
                DarkBand(title: "What's standing", kind: .black)
                EditorialTextField(label: "What has been standing in the way", text: PlanText.answer(AnswerKey.standing, plan: plan, context: context, neutral: false),
                                   placeholder: "Time, money, fear, people, habits. One per line, so you can plan around each.",
                                   role: .answer, minLines: 3)
                Button { coordinator.show(.fourQuarters) } label: {
                    DarkBand(title: "Four quarters", kind: .accent) {
                        Text("Open →").font(theme.font(.label)).foregroundStyle(theme.bandMuted)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open section 10, Four Quarters")
                HStack(alignment: .top, spacing: theme.space(3)) {
                    ForEach(1...4, id: \.self) { q in
                        VStack(alignment: .leading, spacing: theme.space(1)) {
                            Text("Q\(q)")
                                .font(theme.font(.stat))
                                .foregroundStyle(theme.ink)
                            EditorialTextField(label: "Quarter \(q) theme", text: PlanText.page(AnswerKey.quarterTheme(q), plan: plan, context: context),
                                               placeholder: QuartersPage.defaultTheme(q), role: .body)
                            Text("\(plan.goals(horizon: .quarterly).filter { $0.quarter == q }.count) quarterly goals")
                                .font(theme.font(.micro))
                                .foregroundStyle(theme.inkSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }
}

/// Current reality against December 31, one row per pillar.
struct NowAndDecemberTable: View {
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Now, and next December")
                .font(theme.font(.sectionTitle))
                .padding(.bottom, theme.space(1))
            HStack(spacing: theme.space(2)) {
                Text("Pillar").frame(width: 104, alignment: .leading)
                Text("Current reality").frame(maxWidth: .infinity, alignment: .leading)
                Text("December 31, \(String(plan.year))").frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(theme.font(.label))
            .foregroundStyle(theme.inkSecondary)
            .padding(.vertical, theme.space(0.75))
            .hairlineBelow()
            ForEach(LifeArea.allCases) { area in
                HStack(alignment: .firstTextBaseline, spacing: theme.space(2)) {
                    HStack(spacing: 6) {
                        Text(area.numberLabel)
                            .font(theme.font(.numeral(14)))
                            .foregroundStyle(theme.goldDeep)
                        Text(area.displayName).font(theme.font(.body))
                    }
                    .frame(width: 104, alignment: .leading)
                    cell(AnswerKey.pillarNow(area), placeholder: "Today")
                    cell(AnswerKey.pillarTarget(area), placeholder: "By December 31")
                }
                .padding(.vertical, theme.space(1))
                .hairlineBelow()
                .accessibilityElement(children: .contain)
                .accessibilityLabel("\(area.displayName): now and next December")
            }
        }
    }

    private func cell(_ key: String, placeholder: String) -> some View {
        TextField(placeholder, text: PlanText.page(key, plan: plan, context: context),
                  prompt: Text(placeholder).foregroundStyle(theme.inkTertiary), axis: .vertical)
            .textFieldStyle(.plain)
            .font(theme.font(.callout))
            .lineLimit(1...4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 03 An Ordinary Tuesday

/// The ideal ordinary day, hour by hour: serif times, hairline rows, editable.
struct OrdinaryTuesdayPage: View {
    @Bindable var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var newTime = Date()
    @State private var newActivity = ""

    private var day: OrdinaryDay { OrdinaryDay.parse(PlanBuilder.pageText(AnswerKey.tuesdaySchedule, plan: plan)) }

    var body: some View {
        SectionPage(section: .ordinaryTuesday, headline: "An ordinary *Tuesday*",
                    deck: "Not the best day of the year: the one that repeats. Build this one well and the year takes care of itself.") {
            VStack(alignment: .leading, spacing: 0) {
                GroupLabel(text: "December \(String(plan.year)), hour by hour", trailing: "\(day.rows.count) moments")
                // Rows are identified by position: parsing gives fresh ids, and
                // editing an activity never changes its place in the day.
                ForEach(Array(day.rows.enumerated()), id: \.offset) { index, row in
                    TuesdayRowView(row: row) { updated in
                        var rows = day.rows
                        guard rows.indices.contains(index) else { return }
                        rows[index] = updated
                        save(rows)
                    } onDelete: {
                        var rows = day.rows
                        guard rows.indices.contains(index) else { return }
                        rows.remove(at: index)
                        save(rows)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: theme.space(2)) {
                    DatePicker("Time", selection: $newTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .datePickerStyle(.field)
                        .frame(width: 110)
                    TextField("Add a moment", text: $newActivity, prompt: Text("Add a moment, then press Return").foregroundStyle(theme.inkTertiary))
                        .textFieldStyle(.plain)
                        .font(theme.font(.body))
                        .onSubmit(add)
                        .accessibilityIdentifier("tuesday-add")
                }
                .padding(.vertical, theme.space(1.25))
                .hairlineBelow()
            }
            HStack(spacing: theme.space(2)) {
                Button("Start again from my answer") {
                    let parsed = OrdinaryDay.parse(plan.answers.text(AnswerKey.tuesday))
                    let fresh = parsed.rows.count >= 3 ? parsed : OrdinaryDay.starting(from: plan.answers)
                    save(fresh.rows)
                }
                .buttonStyle(QuietButtonStyle())
                Spacer()
                EditedStamp(date: plan.updatedAt)
            }
        }
    }

    private func add() {
        let text = newActivity.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let cal = Calendar.current
        let minutes = cal.component(.hour, from: newTime) * 60 + cal.component(.minute, from: newTime)
        save(day.rows + [OrdinaryDay.Row(minutes: minutes, activity: text)])
        newActivity = ""
    }

    private func save(_ rows: [OrdinaryDay.Row]) {
        PlanBuilder.setPageText(OrdinaryDay(rows: rows).storedText, key: AnswerKey.tuesdaySchedule, plan: plan, context: context)
        PlanOps.save(context)
    }
}

private struct TuesdayRowView: View {
    var row: OrdinaryDay.Row
    var onChange: (OrdinaryDay.Row) -> Void
    var onDelete: () -> Void
    @Environment(\.theme) private var theme
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: theme.space(2)) {
            Text(row.timeLabel)
                .font(theme.font(.numeral(20)))
                .monospacedDigit()
                .foregroundStyle(theme.ink)
                .frame(width: 110, alignment: .leading)
            TextField("Activity", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(theme.font(.body))
                .focused($focused)
                .onSubmit { commit() }
                .onChange(of: focused) { if !focused { commit() } }
            Button("Remove", action: onDelete)
                .buttonStyle(QuietButtonStyle())
                .font(theme.font(.micro))
                .accessibilityLabel("Remove \(row.timeLabel)")
        }
        .padding(.vertical, theme.space(1.25))
        .hairlineBelow()
        .onAppear { text = row.activity }
        .onChange(of: row.activity) { if !focused { text = row.activity } }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(row.timeLabel)
    }

    private func commit() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != row.activity else { return }
        var updated = row
        updated.activity = trimmed
        onChange(updated)
    }
}
