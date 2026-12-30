import SwiftData
import SwiftUI
import YearOSCore

/// The guided setup: the cover, twenty questions beside photographs, then
/// the ready screen. Every keystroke is saved, so quitting halfway loses
/// nothing: the flow resumes on the same question.
struct OnboardingFlowView: View {
    var draftPlan: YearPlan?
    var newYear: Int?
    var carryForward: OnboardingAnswers?
    var onFinish: (YearPlan) -> Void
    var onCancel: (() -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Prefs.neutralWording) private var neutralWording = false
    @AppStorage(Prefs.selectedPlanID) private var selectedPlanID = ""

    @State private var plan: YearPlan?
    @State private var step = 0
    @State private var year = PlanBuilder.suggestedYear()
    @State private var answers = OnboardingAnswers()
    @State private var loaded = false
    @State private var showsReview = false
    @State private var forward = true

    private var questions: [OnboardingQuestion] {
        OnboardingScript.questions(year: plan?.year ?? year, neutralWording: neutralWording)
    }

    var body: some View {
        ZStack {
            Group {
                if step == 0 {
                    OnboardingCover(year: $year, neutralWording: $neutralWording,
                                    onBegin: begin, onExplore: exploreDemo, onCancel: onCancel)
                } else if step <= questions.count {
                    QuestionScreen(question: questions[step - 1], answers: $answers,
                                   onSave: { save(questions[step - 1]) },
                                   onBack: back, onContinue: next,
                                   onDontKnow: { dontKnow(questions[step - 1]) }, onSkip: next)
                } else {
                    ReadyScreen(year: plan?.year ?? year, onEnter: enter, onReview: { showsReview = true })
                }
            }
            .id(step)
            .transition(pageTurn)
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: step)
        .onAppear(perform: load)
        .sheet(isPresented: $showsReview) {
            if let plan {
                OnboardingFinishView(plan: plan, answers: answers.migratedToTwentyQuestions(),
                                     onBack: { showsReview = false },
                                     onEnter: {
                                         showsReview = false
                                         onFinish(plan)
                                     })
                    .frame(minWidth: 900, minHeight: 640)
            }
        }
    }

    /// Questions turn like workbook pages: the next one slides in from the
    /// side it comes from, the last one fades. Reduce Motion keeps the fade only.
    private var pageTurn: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(insertion: .opacity.combined(with: .offset(x: forward ? 28 : -28)), removal: .opacity)
    }

    // MARK: Flow

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let draftPlan {
            plan = draftPlan
            year = draftPlan.year
            answers = draftPlan.answers.migratedToTwentyQuestions()
            step = OnboardingScript.resumeStep(fromStored: draftPlan.onboardingStep)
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
            answers = created.answers.migratedToTwentyQuestions()
            if newYear == nil { selectedPlanID = created.id.uuidString }
        }
        go(to: max(step, 1))
    }

    private func next() { go(to: min(step + 1, OnboardingScript.readyStep)) }
    private func back() { go(to: max(step - 1, 0)) }

    private func go(to newStep: Int) {
        forward = newStep >= step
        step = newStep
        if let plan {
            plan.onboardingStep = OnboardingScript.storedValue(forStep: newStep)
            PlanOps.save(context)
        }
    }

    /// Saves the question's answer (and, for question 2, each accomplishment).
    private func save(_ question: OnboardingQuestion) {
        guard let plan else { return }
        var keys = [question.key]
        if question.key == AnswerKey.fiveBiggest { keys = (1...5).map(AnswerKey.biggest) }
        if let amount = question.amountField { keys.append(amount.key) }
        for key in keys {
            let value = answers.value(forKey: key)
            if value.isEmpty, plan.answer(for: key) == nil { continue }
            PlanBuilder.setAnswer(value, key: key, plan: plan, context: context, neutralWording: neutralWording)
        }
        PlanOps.save(context)
    }

    private func dontKnow(_ question: OnboardingQuestion) {
        if !question.isMeaningful(answers.value(forKey: question.key)) {
            answers.setValue("", forKey: question.key)
            save(question)
        }
        next()
    }

    private func enter() {
        guard let plan else { return }
        let ready = answers.migratedToTwentyQuestions()
        PlanBuilder.store(ready, in: plan, context: context, neutralWording: neutralWording)
        let draft = PlanTemplateGenerator.generate(from: ready, year: plan.year, today: Date(), calendar: AppCalendar.current)
        PlanBuilder.finishOnboarding(plan: plan, draft: draft, context: context)
        onFinish(plan)
    }

    private func exploreDemo() {
        let demo = DemoData.createDemoPlan(year: year, context: context)
        selectedPlanID = demo.id.uuidString
        onFinish(demo)
    }
}
