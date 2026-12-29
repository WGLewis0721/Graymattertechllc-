import AppKit
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import YearOSCore

/// Who you're becoming: the identity statement, five biggest
/// accomplishments, the four inner goals, what you're leaving behind and
/// your current routine. Everything edits in place and autosaves.
struct DefineView: View {
    @Bindable var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @AppStorage(Prefs.neutralWording) private var neutralWording = false
    @SceneStorage("defineScroll") private var storedScroll = ""
    @State private var scrollID: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(4)) {
                hero.id("hero")
                accomplishments.id("five")
                innerGoals.id("inner")
                leavingBehind.id("leaving")
                routine.id("routine")
                EditedStamp(date: plan.updatedAt)
            }
            .scrollTargetLayout()
            .padding(theme.space(5))
            .frame(maxWidth: 1000, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition(id: $scrollID)
        .onAppear { if !storedScroll.isEmpty { scrollID = storedScroll } }
        .onChange(of: scrollID) { storedScroll = scrollID ?? "" }
    }

    // MARK: Bindings that keep answers and plan fields in step

    private func answer(_ key: String, _ keyPath: ReferenceWritableKeyPath<YearPlan, String>) -> Binding<String> {
        Binding(
            get: { plan[keyPath: keyPath] },
            set: { PlanBuilder.setAnswer($0, key: key, plan: plan, context: context, neutralWording: neutralWording) }
        )
    }

    // MARK: Sections

    private var hero: some View {
        HStack(alignment: .top, spacing: theme.space(4)) {
            VStack(alignment: .leading, spacing: theme.space(2)) {
                Text("Who I am becoming by December 31, \(String(plan.year))")
                    .font(theme.font(.label))
                    .textCase(theme.uppercaseLabels ? .uppercase : nil)
                    .tracking(1.2)
                    .foregroundStyle(theme.accent)
                TextField("Identity statement", text: answer(AnswerKey.identity, \.identityStatement),
                          prompt: Text("By December 31, I am…"), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(theme.font(plan.identityStatement.count > 140 ? .title : .display))
                    .lineLimit(2...)
                    .accessibilityIdentifier("define-identity")
                    .accessibilityLabel("Identity statement")
            }
            IdentityPhoto(plan: plan)
        }
        .card(padding: theme.space(4))
    }

    private var accomplishments: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Define", title: "Five biggest accomplishments",
                           subtitle: "Each one is a headline goal in Build, with live progress.")
            let goals = plan.headlineGoals
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: theme.space(2))], spacing: theme.space(2)) {
                ForEach(0..<5, id: \.self) { index in
                    AccomplishmentCard(index: index, goal: index < goals.count ? goals[index] : nil, plan: plan)
                }
            }
        }
    }

    private var innerGoals: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Inner goals", title: "Spiritual, mental, physical, emotional",
                           subtitle: "Mapped into Being, Brain and Body.")
            Grid(horizontalSpacing: theme.space(2), verticalSpacing: theme.space(2)) {
                GridRow {
                    innerField("Spiritual", AnswerKey.spiritual, \.spiritualGoal, area: .being)
                    innerField("Mental", AnswerKey.mental, \.mentalGoal, area: .brain)
                }
                GridRow {
                    innerField("Physical", AnswerKey.physical, \.physicalGoal, area: .body)
                    innerField("Emotional", AnswerKey.emotional, \.emotionalGoal, area: .being)
                }
            }
        }
    }

    private func innerField(_ label: String, _ key: String, _ path: ReferenceWritableKeyPath<YearPlan, String>, area: LifeArea) -> some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            HStack {
                GroupLabel(text: label)
                AreaBadge(area: area)
            }
            EditorialTextField(label: label, text: answer(key, path), placeholder: "Your \(label.lowercased()) goal", role: .headline, minLines: 2)
        }
        .card()
    }

    private var leavingBehind: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Release", title: "Leaving behind in \(String(plan.year - 1))",
                           subtitle: "One per line. You'll check these off in your annual review.")
            EditorialTextField(label: "Leaving behind", text: answer(AnswerKey.leavingBehind, \.leavingBehind),
                               placeholder: "Snoozing my alarm\nSaying yes when I mean no", role: .headline, minLines: 4)
                .card()
        }
    }

    private var routine: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Starting line", title: "Current routine",
                           subtitle: "Health, fitness, nutrition and sleep, as they really are today.")
            Grid(horizontalSpacing: theme.space(2), verticalSpacing: theme.space(2)) {
                GridRow {
                    routineField("Health", AnswerKey.health, \.routineHealth)
                    routineField("Fitness", AnswerKey.fitness, \.routineFitness)
                }
                GridRow {
                    routineField("Nutrition", AnswerKey.nutrition, \.routineNutrition)
                    routineField("Sleep", AnswerKey.sleep, \.routineSleep)
                }
            }
            VStack(alignment: .leading, spacing: theme.space(1)) {
                GroupLabel(text: "Business or career goals")
                EditorialTextField(label: "Business or career goals", text: answer(AnswerKey.career, \.careerGoals),
                                   placeholder: "Launch, clients, promotion, revenue", minLines: 3)
            }
            .card()
        }
    }

    private func routineField(_ label: String, _ key: String, _ path: ReferenceWritableKeyPath<YearPlan, String>) -> some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            GroupLabel(text: label)
            EditorialTextField(label: label, text: answer(key, path), placeholder: "What happens today", minLines: 2)
        }
        .card()
    }
}

/// One of the five biggest accomplishments, linked to its headline goal.
struct AccomplishmentCard: View {
    var index: Int
    var goal: Goal?
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(WindowCoordinator.self) private var coordinator
    @AppStorage(Prefs.neutralWording) private var neutralWording = false
    @State private var draftTitle = ""

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(index + 1)")
                    .font(theme.font(.numeral(44)))
                    .foregroundStyle(theme.accent)
                    .accessibilityHidden(true)
                Spacer()
                if let goal { AreaBadge(area: goal.area) }
            }
            if let goal {
                TextField("Accomplishment \(index + 1)", text: Binding(
                    get: { goal.title },
                    set: { PlanBuilder.setAnswer($0, key: AnswerKey.biggest(index + 1), plan: plan, context: context, neutralWording: neutralWording) }
                ), axis: .vertical)
                .textFieldStyle(.plain)
                .font(theme.font(.headline))
                .lineLimit(1...4)
                ProgressBar(progress: goal.progress, tint: theme.color(goal.area), label: "Progress on \(goal.title)")
                HStack {
                    Text(goal.hasMetric ? "\(Formatters.metric(goal.currentValue, unit: goal.unit)) of \(Formatters.metric(goal.targetValue ?? 0, unit: goal.unit))" : goal.status.displayName)
                    Spacer()
                    Button("Details") { coordinator.show(.build); coordinator.inspect(.goal(goal.id)) }
                        .buttonStyle(.link)
                }
                .font(theme.font(.caption))
                .foregroundStyle(theme.inkSecondary)
            } else {
                TextField("Accomplishment \(index + 1)", text: $draftTitle, prompt: Text("Add accomplishment \(index + 1)"))
                    .textFieldStyle(.plain)
                    .font(theme.font(.headline))
                    .onSubmit(create)
                Button("Add as a headline goal", action: create)
                    .buttonStyle(.link)
                    .font(theme.font(.caption))
                    .disabled(draftTitle.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Accomplishment \(index + 1)")
    }

    private func create() {
        let title = draftTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let area = AreaClassifier.infer(title) ?? .business
        let goal = PlanOps.addGoal(title, area: area, horizon: .annual, plan: plan, context: context)
        goal.isHeadline = true
        goal.sortOrder = index
        goal.sourceKey = AnswerKey.biggest(index + 1)
        if let target = TargetExtractor.extract(title, ignoringYear: plan.year) {
            goal.targetValue = target.value
            goal.unit = target.unit
            goal.targetMetric = title
        }
        PlanBuilder.setAnswer(title, key: AnswerKey.biggest(index + 1), plan: plan, context: context, neutralWording: neutralWording)
        PlanOps.save(context)
        draftTitle = ""
    }
}

/// An optional photo the user adds themselves. Stored in the app's container.
struct IdentityPhoto: View {
    var plan: YearPlan
    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @State private var isImporting = false

    var body: some View {
        VStack(spacing: theme.space(1)) {
            if let attachment = plan.identityPhoto,
               let image = NSImage(contentsOf: AttachmentStore.url(relativePath: attachment.relativePath)) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 180, height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous))
                    .accessibilityLabel("Your photo")
                Button("Remove photo", role: .destructive) {
                    AttachmentStore.delete(relativePath: attachment.relativePath)
                    context.delete(attachment)
                    PlanOps.save(context)
                }
                .buttonStyle(.link)
                .font(theme.font(.caption))
            } else {
                Button { isImporting = true } label: {
                    VStack(spacing: theme.space(1)) {
                        Image(systemName: "photo.badge.plus").font(.largeTitle).foregroundStyle(theme.accent)
                        Text("Add a photo").font(theme.font(.caption))
                    }
                    .frame(width: 180, height: 220)
                    .background(RoundedRectangle(cornerRadius: theme.cornerRadius, style: .continuous)
                        .strokeBorder(theme.hairline, style: StrokeStyle(lineWidth: 1, dash: [5])))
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
