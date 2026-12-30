import Foundation
import SwiftData
import YearOSCore

/// Writes onboarding answers and generated drafts into a plan.
@MainActor
enum PlanBuilder {
    /// Creates a draft plan for onboarding. Carry-forward answers (identity
    /// and leaving-behind from last year) start as editable text.
    static func startDraftPlan(year: Int, carryForward: OnboardingAnswers?, context: ModelContext,
                               neutralWording: Bool) -> YearPlan {
        let plan = YearPlan(year: year)
        plan.currencyCode = Locale.current.currency?.identifier ?? "USD"
        context.insert(plan)
        if let carry = carryForward {
            setAnswer(carry.identity, key: AnswerKey.identity, plan: plan, context: context, neutralWording: neutralWording)
            setAnswer(carry.leavingBehind, key: AnswerKey.leavingBehind, plan: plan, context: context, neutralWording: neutralWording)
        }
        PlanOps.save(context)
        return plan
    }

    /// Stores one answer verbatim and mirrors it onto the plan's fields (and,
    /// for the five biggest accomplishments, onto the headline goal's title).
    static func setAnswer(_ text: String, key: String, plan: YearPlan, context: ModelContext, neutralWording: Bool) {
        if let existing = plan.answer(for: key) {
            if existing.answerText != text {
                existing.answerText = text
                existing.answeredAt = .nowMillis
            }
        } else {
            let question = OnboardingScript.questionText(forAnswerKey: key, year: plan.year, neutralWording: neutralWording)
            let answer = PromptAnswer(questionKey: key, questionText: question, answerText: text, plan: plan)
            context.insert(answer)
            answer.plan = plan
        }
        switch key {
        case AnswerKey.identity: plan.identityStatement = text
        case AnswerKey.spiritual: plan.spiritualGoal = text
        case AnswerKey.mental: plan.mentalGoal = text
        case AnswerKey.physical: plan.physicalGoal = text
        case AnswerKey.emotional: plan.emotionalGoal = text
        case AnswerKey.leavingBehind: plan.leavingBehind = text
        case AnswerKey.health: plan.routineHealth = text
        case AnswerKey.fitness: plan.routineFitness = text
        case AnswerKey.nutrition: plan.routineNutrition = text
        case AnswerKey.sleep: plan.routineSleep = text
        case AnswerKey.career: plan.careerGoals = text
        case AnswerKey.revenueTarget: plan.revenueTarget = OnboardingAnswers.parseAmount(text)
        default:
            if key.hasPrefix("fiveBiggest."), let goal = plan.goal(sourceKey: key) {
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { goal.title = trimmed }
                goal.touch()
            }
        }
        // Keep the linked area goal's title in step with the answer it came from.
        if [AnswerKey.spiritual, AnswerKey.mental, AnswerKey.physical, AnswerKey.emotional, AnswerKey.career].contains(key),
           let goal = plan.goal(sourceKey: key) {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { goal.title = String(trimmed.prefix(120)) }
            goal.touch()
        }
        plan.touch()
    }

    static func store(_ answers: OnboardingAnswers, in plan: YearPlan, context: ModelContext, neutralWording: Bool) {
        for key in AnswerKey.all {
            let value = answers.value(forKey: key)
            if value.isEmpty, plan.answer(for: key) == nil { continue }
            setAnswer(value, key: key, plan: plan, context: context, neutralWording: neutralWording)
        }
    }

    /// Writes every item of a draft into the plan, translating draft ids into
    /// real relationships. Links to items the user discarded are dropped.
    static func apply(_ draft: PlanDraft, to plan: YearPlan, context: ModelContext) {
        let cal = AppCalendar.current
        var goalsByDraft: [UUID: Goal] = [:]

        func makeGoal(_ d: GoalDraft) -> Goal {
            let goal = Goal(title: d.title, area: d.area, horizon: d.horizon, plan: plan)
            goal.detail = d.detail
            goal.quarter = d.quarter
            goal.month = d.month
            goal.targetMetric = d.targetMetric
            goal.targetValue = d.targetValue
            goal.unit = d.unit
            goal.isHeadline = d.isHeadline
            goal.sourceKey = d.sourceKey
            goal.sortOrder = d.sortOrder
            if d.horizon == .annual { goal.deadline = cal.date(year: plan.year, month: 12, day: 31) }
            context.insert(goal)
            goal.plan = plan
            goalsByDraft[d.id] = goal
            return goal
        }

        for d in draft.headlineGoals + draft.areaGoals { _ = makeGoal(d) }
        for d in draft.quarterlyGoals {
            let goal = makeGoal(d)
            if let parentID = d.parentID { goal.parentGoal = goalsByDraft[parentID] }
        }

        for d in draft.monthlyObjectives {
            let objective = Objective(title: d.title, month: d.month, plan: plan, area: d.area)
            objective.detail = d.detail
            objective.sortOrder = d.sortOrder
            context.insert(objective)
            objective.plan = plan
            objective.goal = d.goalID.flatMap { goalsByDraft[$0] }
        }

        var prioritiesByDraft: [UUID: WeeklyPriority] = [:]
        for d in draft.weeklyPriorities {
            let priority = WeeklyPriority(title: d.title, area: d.area, weekStart: d.weekStart, plan: plan, calendar: cal)
            priority.detail = d.detail
            priority.sortOrder = d.sortOrder
            context.insert(priority)
            priority.plan = plan
            priority.linkedGoal = d.goalID.flatMap { goalsByDraft[$0] }
            prioritiesByDraft[d.id] = priority
        }

        for d in draft.dailyActions {
            let action = DailyAction(title: d.title, date: d.date, area: d.area, plan: plan, calendar: cal)
            action.estimatedMinutes = d.estimatedMinutes
            action.sortOrder = d.sortOrder
            context.insert(action)
            action.plan = plan
            action.linkedPriority = d.priorityID.flatMap { prioritiesByDraft[$0] }
            action.linkedGoal = d.goalID.flatMap { goalsByDraft[$0] }
        }

        for d in draft.budgetItems {
            let item = BudgetItem(name: d.name, category: d.category, kind: d.kind, monthlyAmount: d.monthlyAmount,
                                  isDreamLife: d.isDreamLife, plan: plan)
            item.notes = d.notes
            item.sortOrder = d.sortOrder
            context.insert(item)
            item.plan = plan
        }

        for d in draft.fundingSources {
            let source = FundingSource(name: d.name, kind: d.kind, plan: plan)
            source.currentMonthly = d.currentMonthly
            source.targetMonthly = d.targetMonthly
            source.growthNotes = d.notes
            source.sortOrder = d.sortOrder
            context.insert(source)
            source.plan = plan
            source.linkedGoal = d.goalID.flatMap { goalsByDraft[$0] }
        }

        // Pillar pages, the ordinary Tuesday and what's standing live as plan text.
        for pillar in draft.pillars {
            setPageText(pillar.now, key: AnswerKey.pillarNow(pillar.area), plan: plan, context: context, onlyIfEmpty: true)
            setPageText(pillar.target, key: AnswerKey.pillarTarget(pillar.area), plan: plan, context: context, onlyIfEmpty: true)
            setPageText(pillar.standard, key: AnswerKey.pillarStandard(pillar.area), plan: plan, context: context, onlyIfEmpty: true)
        }
        if !draft.ordinaryDay.rows.isEmpty {
            setPageText(draft.ordinaryDay.storedText, key: AnswerKey.tuesdaySchedule, plan: plan, context: context, onlyIfEmpty: true)
        }
        if !draft.standing.isEmpty, (plan.answer(for: AnswerKey.standing)?.answerText ?? "").isEmpty {
            setPageText(draft.standing.joined(separator: "\n"), key: AnswerKey.standing, plan: plan, context: context, onlyIfEmpty: true)
        }
        plan.touch()
        PlanOps.save(context)
    }

    /// Text that belongs to a planner page rather than an onboarding question,
    /// such as a pillar's standard. Stored as an answer so exports keep it.
    static func setPageText(_ text: String, key: String, plan: YearPlan, context: ModelContext, onlyIfEmpty: Bool = false) {
        if let existing = plan.answer(for: key) {
            if onlyIfEmpty, !existing.answerText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return }
            if existing.answerText != text {
                existing.answerText = text
                existing.answeredAt = .nowMillis
                plan.touch()
            }
            return
        }
        if onlyIfEmpty, text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return }
        let answer = PromptAnswer(questionKey: key, questionText: pageTextLabel(key), answerText: text, plan: plan)
        context.insert(answer)
        answer.plan = plan
        plan.touch()
    }

    static func pageText(_ key: String, plan: YearPlan) -> String {
        plan.answer(for: key)?.answerText ?? ""
    }

    static func pageTextLabel(_ key: String) -> String {
        for area in LifeArea.allCases {
            if key == AnswerKey.pillarNow(area) { return "\(area.displayName): current reality" }
            if key == AnswerKey.pillarTarget(area) { return "\(area.displayName): December 31 target" }
            if key == AnswerKey.pillarStandard(area) { return "\(area.displayName): standard" }
        }
        if key == AnswerKey.tuesdaySchedule { return "An ordinary Tuesday, hour by hour" }
        for q in 1...4 where key == AnswerKey.quarterTheme(q) { return "Quarter \(q) theme" }
        return key
    }

    /// One-time upgrades for plans saved before the six pillars: business goals
    /// about audience, content or reputation move to Brand, and pillar pages
    /// that were never generated are filled from the plan's own answers.
    static func upgradeToSixPillars(_ plan: YearPlan, context: ModelContext) {
        guard plan.isOnboarded, plan.answer(for: AnswerKey.pillarStandard(.body)) == nil else { return }
        for goal in plan.goals ?? [] where goal.area == .business {
            if AreaClassifier.infer(goal.title) == .brand { goal.area = .brand; goal.touch() }
        }
        let answers = plan.answers.migratedToTwentyQuestions()
        let draft = PlanTemplateGenerator.generate(from: answers, year: plan.year, calendar: AppCalendar.current)
        for pillar in draft.pillars {
            let target = plan.annualGoals.first { $0.area == pillar.area }?.title ?? pillar.target
            setPageText(pillar.now, key: AnswerKey.pillarNow(pillar.area), plan: plan, context: context, onlyIfEmpty: true)
            setPageText(target, key: AnswerKey.pillarTarget(pillar.area), plan: plan, context: context, onlyIfEmpty: true)
            setPageText(pillar.standard, key: AnswerKey.pillarStandard(pillar.area), plan: plan, context: context, onlyIfEmpty: true)
        }
        setPageText(draft.ordinaryDay.storedText, key: AnswerKey.tuesdaySchedule, plan: plan, context: context, onlyIfEmpty: true)
        if let routine = answers.extra[AnswerKey.routine], plan.answer(for: AnswerKey.routine) == nil {
            setAnswer(routine, key: AnswerKey.routine, plan: plan, context: context, neutralWording: false)
        }
        PlanOps.save(context)
    }

    /// Finishes onboarding: answers are already stored; the accepted draft
    /// becomes the plan and the plan becomes active.
    static func finishOnboarding(plan: YearPlan, draft: PlanDraft, context: ModelContext) {
        apply(draft, to: plan, context: context)
        plan.status = .active
        plan.onboardingCompletedAt = .nowMillis
        plan.touch()
        PlanOps.save(context)
    }

    /// The default year for a new plan: next year from October on, otherwise this year.
    static func suggestedYear(today: Date = Date()) -> Int {
        let cal = AppCalendar.current
        let year = cal.year(of: today)
        return cal.month(of: today) >= 10 ? year + 1 : year
    }
}
