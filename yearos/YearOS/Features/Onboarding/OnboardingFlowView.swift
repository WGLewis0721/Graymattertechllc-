import SwiftData
import SwiftUI
import YearOSCore

/// The guided setup: a welcome, the six prompts one per screen, then the
/// generated plan to review. Every keystroke is saved, so quitting halfway
/// loses nothing: the flow resumes on the same question.
struct OnboardingFlowView: View {
    var draftPlan: YearPlan?
    var newYear: Int?
    var carryForward: OnboardingAnswers?
    var onFinish: (YearPlan) -> Void
    var onCancel: (() -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Prefs.neutralWording) private var neutralWording = false
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""

    @State private var plan: YearPlan?
    @State private var step = 0
    @State private var year = PlanBuilder.suggestedYear()
    @State private var answers = OnboardingAnswers()
    @State private var loaded = false

    private var questions: [OnboardingQuestion] {
        OnboardingScript.questions(year: plan?.year ?? year, neutralWording: neutralWording)
    }

    /// 0 = welcome, 1...6 = questions, 7 = review the generated plan.
    private var finishStep: Int { questions.count + 1 }

    var body: some View {
        ZStack {
            DecoratedBackground(section: .define)
            Group {
                if step == 0 {
                    welcome
                } else if step <= questions.count {
                    OnboardingQuestionView(question: questions[step - 1], answers: $answers, step: step, total: questions.count,
                                           onBack: back, onContinue: next)
                } else if let plan {
                    OnboardingFinishView(plan: plan, answers: answers, onBack: back) {
                        onFinish(plan)
                    }
                }
            }
            .transition(reduceMotion ? .opacity : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                               removal: .opacity))
            .id(step)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: step)
        .onAppear(perform: load)
        .onChange(of: answers) { persistAnswers() }
    }

    // MARK: Welcome

    private var welcome: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.space(3)) {
                Text(Brand.appName.uppercased())
                    .font(theme.font(.label))
                    .tracking(3)
                    .foregroundStyle(theme.accent)
                Text("Not a vision board.\nAn operating system for your year.")
                    .font(theme.font(.hero))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Answer six questions about who you're becoming. \(Brand.appName) turns them into annual goals across body, business, brain, bank and being, then quarters, months, weeks and today's actions, plus a budget that prices the life you want.")
                    .font(theme.font(.body))
                    .foregroundStyle(theme.inkSecondary)
                    .frame(maxWidth: 620, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: theme.space(2)) {
                    Text("Which year are we building?").font(theme.font(.headline))
                    Stepper(value: $year, in: 2000...2200) {
                        Text(String(year))
                            .font(theme.font(.numeral(28)))
                            .foregroundStyle(theme.accent)
                            .monospacedDigit()
                    }
                    .accessibilityLabel("Plan year")
                    .accessibilityValue(String(year))
                    .disabled(plan != nil)
                }
                if carryForward != nil {
                    NoticeBanner(symbol: "arrow.uturn.forward",
                                 text: "Your identity statement and leaving-behind list from last year are filled in as a starting point. Edit them freely.")
                        .frame(maxWidth: 620)
                }
                Toggle("Word the first prompt as “the person you want to become”", isOn: $neutralWording)
                    .toggleStyle(.checkbox)

                HStack(spacing: theme.space(2)) {
                    Button {
                        begin()
                    } label: {
                        Text(plan == nil ? "Build my \(String(year))" : "Continue setting up \(String(plan?.year ?? year))")
                    }
                    .buttonStyle(AccentButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("onboarding-begin")
                    if plan == nil && newYear == nil {
                        Button("Explore a sample plan first") { exploreDemo() }
                            .buttonStyle(QuietButtonStyle())
                            .accessibilityIdentifier("onboarding-demo")
                    }
                    if let onCancel {
                        Button("Cancel", action: onCancel).buttonStyle(QuietButtonStyle())
                    }
                }
                Text("Takes about ten minutes. Everything stays on this Mac. No account, no AI required.")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
            }
            .padding(theme.space(8))
            .frame(maxWidth: 900, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Flow

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let draftPlan {
            plan = draftPlan
            year = draftPlan.year
            answers = draftPlan.answers
            step = min(max(draftPlan.onboardingStep, 0), finishStep)
        } else if let newYear {
            year = newYear
            if let carryForward { answers = carryForward }
        }
    }

    private func begin() {
        if plan == nil {
            let created = PlanBuilder.startDraftPlan(year: year, carryForward: carryForward, context: context,
                                                     neutralWording: neutralWording)
            plan = created
            answers = created.answers
            if newYear == nil { selectedPlanID = created.id.uuidString }
        }
        go(to: max(step, 1))
    }

    private func next() { go(to: min(step + 1, finishStep)) }
    private func back() { go(to: max(step - 1, 0)) }

    private func go(to newStep: Int) {
        step = newStep
        if let plan {
            plan.onboardingStep = newStep
            PlanOps.save(context)
        }
    }

    private func persistAnswers() {
        guard let plan else { return }
        PlanBuilder.store(answers, in: plan, context: context, neutralWording: neutralWording)
        PlanOps.save(context)
    }

    private func exploreDemo() {
        let demo = DemoData.createDemoPlan(year: year, context: context)
        selectedPlanID = demo.id.uuidString
        onFinish(demo)
    }
}

/// One prompt per screen, in large editorial type.
struct OnboardingQuestionView: View {
    var question: OnboardingQuestion
    @Binding var answers: OnboardingAnswers
    var step: Int
    var total: Int
    var onBack: () -> Void
    var onContinue: () -> Void

    @Environment(\.theme) private var theme
    @FocusState private var focusedKey: String?
    @State private var revenueText = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: theme.space(3)) {
                    progress
                    Text(question.prompt)
                        .font(theme.font(.hero))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("onboarding-prompt")
                    Text(question.helper)
                        .font(theme.font(.body))
                        .foregroundStyle(theme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    fields
                }
                .padding(theme.space(8))
                .frame(maxWidth: 900, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            Divider()
            HStack {
                Button("Back", action: onBack)
                    .buttonStyle(QuietButtonStyle())
                Spacer()
                Text("Saved automatically")
                    .font(theme.font(.caption))
                    .foregroundStyle(theme.inkSecondary)
                Spacer()
                Button(step == total ? "Build my plan" : "Continue", action: onContinue)
                    .buttonStyle(AccentButtonStyle())
                    .keyboardShortcut(.return, modifiers: [.command])
                    .accessibilityIdentifier("onboarding-continue")
            }
            .padding(theme.space(2))
            .background(theme.surface.opacity(0.9))
        }
        .onAppear {
            focusedKey = question.fields.first?.key
            revenueText = answers.value(forKey: AnswerKey.revenueTarget)
        }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: theme.space(1)) {
            Text("Question \(step) of \(total)")
                .font(theme.font(.label))
                .textCase(theme.uppercaseLabels ? .uppercase : nil)
                .tracking(1.2)
                .foregroundStyle(theme.accent)
            ProgressBar(progress: Double(step) / Double(total), height: 4, label: "Onboarding progress")
                .frame(maxWidth: 320)
        }
    }

    @ViewBuilder
    private var fields: some View {
        switch question.layout {
        case .longText:
            field(question.fields[0], minLines: 6)
        case .numbered:
            VStack(alignment: .leading, spacing: theme.space(1.5)) {
                ForEach(Array(question.fields.enumerated()), id: \.element.id) { index, field in
                    HStack(alignment: .firstTextBaseline, spacing: theme.space(2)) {
                        Text("\(index + 1)")
                            .font(theme.font(.numeral(34)))
                            .foregroundStyle(theme.accent)
                            .frame(width: 36, alignment: .trailing)
                            .accessibilityHidden(true)
                        self.field(field, minLines: 1)
                    }
                }
            }
        case .labeled:
            VStack(alignment: .leading, spacing: theme.space(2)) {
                ForEach(question.fields) { field in
                    VStack(alignment: .leading, spacing: theme.space(0.5)) {
                        GroupLabel(text: field.label)
                        self.field(field, minLines: 2)
                    }
                }
            }
        case .longTextWithAmount:
            VStack(alignment: .leading, spacing: theme.space(2)) {
                field(question.fields[0], minLines: 5)
                if let amount = question.amountField {
                    VStack(alignment: .leading, spacing: theme.space(0.5)) {
                        GroupLabel(text: amount.label)
                        TextField(amount.label, text: $revenueText, prompt: Text(amount.placeholder))
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 240)
                            .accessibilityIdentifier("answer-\(amount.key)")
                            .onChange(of: revenueText) { answers.setValue(revenueText, forKey: amount.key) }
                    }
                }
            }
        }
    }

    private func field(_ field: OnboardingField, minLines: Int) -> some View {
        TextField(field.label, text: binding(field.key), prompt: Text(field.placeholder).foregroundStyle(theme.inkSecondary.opacity(0.6)),
                  axis: .vertical)
            .textFieldStyle(.plain)
            .font(theme.font(minLines > 2 ? .title : .headline))
            .lineLimit(minLines...)
            .padding(theme.space(1.5))
            .background(RoundedRectangle(cornerRadius: min(theme.cornerRadius, 12), style: .continuous).fill(theme.surface))
            .overlay(
                RoundedRectangle(cornerRadius: min(theme.cornerRadius, 12), style: .continuous)
                    .strokeBorder(focusedKey == field.key ? theme.accent : theme.hairline, lineWidth: 1)
            )
            .focused($focusedKey, equals: field.key)
            .accessibilityLabel(field.label)
            .accessibilityIdentifier("answer-\(field.key)")
    }

    private func binding(_ key: String) -> Binding<String> {
        Binding(
            get: { answers.value(forKey: key) },
            set: { answers.setValue($0, forKey: key) }
        )
    }
}
