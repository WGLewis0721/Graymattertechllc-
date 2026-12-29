import Foundation
import SwiftData
import YearOSCore

/// Converts between the SwiftData graph and the portable `PlanArchive`.
@MainActor
enum ArchiveService {
    enum ImportMode { case replace, merge }

    static func n(_ date: Date) -> Date { ISO8601Millis.normalized(date) }
    static func n(_ date: Date?) -> Date? { date.map(ISO8601Millis.normalized) }

    static func makeArchive(for plan: YearPlan, includeAttachmentData: Bool = true) -> PlanArchive {
        let record = PlanRecord(
            id: plan.id, year: plan.year, title: plan.title, status: plan.status,
            identityStatement: plan.identityStatement, leavingBehind: plan.leavingBehind,
            spiritualGoal: plan.spiritualGoal, mentalGoal: plan.mentalGoal, physicalGoal: plan.physicalGoal,
            emotionalGoal: plan.emotionalGoal, careerGoals: plan.careerGoals,
            revenueTarget: plan.revenueTarget.map(Money.init), routineHealth: plan.routineHealth,
            routineFitness: plan.routineFitness, routineNutrition: plan.routineNutrition, routineSleep: plan.routineSleep,
            onboardingCompletedAt: n(plan.onboardingCompletedAt), onboardingStep: plan.onboardingStep,
            themeAccent: plan.themeAccent, isDemo: plan.isDemo, monthlyGrowthPercent: Money(plan.monthlyGrowthPercent),
            currencyCode: plan.currencyCode, createdAt: n(plan.createdAt), updatedAt: n(plan.updatedAt)
        )
        let goals = (plan.goals ?? []).map { g in
            GoalRecord(id: g.id, title: g.title, detail: g.detail, area: g.area, horizon: g.horizon, year: g.year,
                       quarter: g.quarter, month: g.month, parentID: g.parentGoal?.id, targetMetric: g.targetMetric,
                       targetValue: g.targetValue, currentValue: g.currentValue, unit: g.unit, deadline: n(g.deadline),
                       status: g.status, isHeadline: g.isHeadline, sortOrder: g.sortOrder, notes: g.notes,
                       sourceKey: g.sourceKey, createdAt: n(g.createdAt), updatedAt: n(g.updatedAt))
        }
        let progress = (plan.goals ?? []).flatMap { g in
            (g.progressEntries ?? []).map {
                GoalProgressRecord(id: $0.id, goalID: g.id, value: $0.value, note: $0.note, recordedAt: n($0.recordedAt))
            }
        }
        let objectives = (plan.objectives ?? []).map { o in
            ObjectiveRecord(id: o.id, title: o.title, detail: o.detail, month: o.month, year: o.year, status: o.status,
                            area: o.area, goalID: o.goal?.id, sortOrder: o.sortOrder,
                            createdAt: n(o.createdAt), updatedAt: n(o.updatedAt))
        }
        let priorities = (plan.priorities ?? []).map { p in
            PriorityRecord(id: p.id, title: p.title, detail: p.detail, isoYear: p.isoYear, weekNumber: p.weekNumber,
                           weekStartDate: n(p.weekStartDate), area: p.area, status: p.status, goalID: p.linkedGoal?.id,
                           sortOrder: p.sortOrder, createdAt: n(p.createdAt), updatedAt: n(p.updatedAt))
        }
        let actions = (plan.actions ?? []).map { a in
            ActionRecord(id: a.id, title: a.title, detail: a.detail, date: n(a.date), area: a.area,
                         priorityID: a.linkedPriority?.id, goalID: a.linkedGoal?.id, estimatedMinutes: a.estimatedMinutes,
                         scheduledTime: n(a.scheduledTime), status: a.status, completedAt: n(a.completedAt),
                         sortOrder: a.sortOrder, recurrence: a.recurrenceRuleRaw, seriesID: a.seriesID,
                         deletedAt: n(a.deletedAt), calendarEventID: a.calendarEventID,
                         createdAt: n(a.createdAt), updatedAt: n(a.updatedAt))
        }
        let budget = (plan.budgetItems ?? []).map { b in
            BudgetItemRecord(id: b.id, name: b.name, category: b.category, kind: b.kind, monthlyAmount: Money(b.monthlyAmount),
                             startMonth: b.startMonth, endMonth: b.endMonth, notes: b.notes, isDreamLife: b.isDreamLife,
                             sortOrder: b.sortOrder, createdAt: n(b.createdAt), updatedAt: n(b.updatedAt))
        }
        let funding = (plan.fundingSources ?? []).map { f in
            FundingSourceRecord(id: f.id, name: f.name, kind: f.kind, currentMonthly: Money(f.currentMonthly),
                                targetMonthly: Money(f.targetMonthly), growthNotes: f.growthNotes, goalID: f.linkedGoal?.id,
                                sortOrder: f.sortOrder, createdAt: n(f.createdAt), updatedAt: n(f.updatedAt))
        }
        let reviews = (plan.reviews ?? []).map { r in
            ReviewRecord(id: r.id, kind: r.kind, periodStart: n(r.periodStart), periodEnd: n(r.periodEnd), wins: r.wins,
                         lessons: r.lessons, adjustments: r.adjustments, energyScore: r.energyScore, summary: r.summary,
                         identityReflection: r.identityReflection, leavingBehindChecked: r.leavingBehindChecked,
                         headlineScores: r.headlineScores, createdAt: n(r.createdAt), updatedAt: n(r.updatedAt))
        }
        let notes = (plan.dailyNotes ?? []).map { d in
            DailyNoteRecord(id: d.id, date: n(d.date), wins: d.wins, lesson: d.lesson, tomorrowTopAction: d.tomorrowTopAction,
                            reviewID: d.review?.id, createdAt: n(d.createdAt), updatedAt: n(d.updatedAt))
        }
        let answers = (plan.promptAnswers ?? []).map { a in
            PromptAnswerRecord(id: a.id, questionKey: a.questionKey, questionText: a.questionText,
                               answerText: a.answerText, answeredAt: n(a.answeredAt))
        }
        let attachments = (plan.attachments ?? []).map { a in
            AttachmentRecord(id: a.id, kind: a.kind, relativePath: a.relativePath, originalFilename: a.originalFilename,
                             createdAt: n(a.createdAt),
                             dataBase64: includeAttachmentData ? AttachmentStore.data(relativePath: a.relativePath)?.base64EncodedString() : nil)
        }
        return PlanArchive(plan: record, goals: goals, goalProgress: progress, objectives: objectives, priorities: priorities,
                           actions: actions, budgetItems: budget, fundingSources: funding, reviews: reviews, dailyNotes: notes,
                           promptAnswers: answers, attachments: attachments).canonicalized()
    }

    /// Inserts an archive as a plan. Call only after removing any plan with the same id.
    @discardableResult
    static func insert(_ archive: PlanArchive, context: ModelContext) -> YearPlan {
        let r = archive.plan
        let plan = YearPlan(year: r.year, title: r.title, id: r.id)
        plan.status = r.status
        plan.identityStatement = r.identityStatement
        plan.leavingBehind = r.leavingBehind
        plan.spiritualGoal = r.spiritualGoal
        plan.mentalGoal = r.mentalGoal
        plan.physicalGoal = r.physicalGoal
        plan.emotionalGoal = r.emotionalGoal
        plan.careerGoals = r.careerGoals
        plan.revenueTarget = r.revenueTarget?.value
        plan.routineHealth = r.routineHealth
        plan.routineFitness = r.routineFitness
        plan.routineNutrition = r.routineNutrition
        plan.routineSleep = r.routineSleep
        plan.onboardingCompletedAt = r.onboardingCompletedAt
        plan.onboardingStep = r.onboardingStep
        plan.themeAccent = r.themeAccent
        plan.isDemo = r.isDemo
        plan.monthlyGrowthPercent = r.monthlyGrowthPercent.value
        plan.currencyCode = r.currencyCode
        plan.createdAt = r.createdAt
        context.insert(plan)

        var goals: [UUID: Goal] = [:]
        for g in archive.goals {
            let goal = Goal(title: g.title, area: g.area, horizon: g.horizon, plan: plan, id: g.id)
            goal.detail = g.detail
            goal.year = g.year
            goal.quarter = g.quarter
            goal.month = g.month
            goal.targetMetric = g.targetMetric
            goal.targetValue = g.targetValue
            goal.currentValue = g.currentValue
            goal.unit = g.unit
            goal.deadline = g.deadline
            goal.status = g.status
            goal.isHeadline = g.isHeadline
            goal.sortOrder = g.sortOrder
            goal.notes = g.notes
            goal.sourceKey = g.sourceKey
            goal.createdAt = g.createdAt
            goal.updatedAt = g.updatedAt
            context.insert(goal)
            goal.plan = plan
            goals[g.id] = goal
        }
        for g in archive.goals {
            if let parent = g.parentID { goals[g.id]?.parentGoal = goals[parent] }
        }
        for p in archive.goalProgress {
            guard let goal = goals[p.goalID] else { continue }
            let entry = GoalProgressEntry(value: p.value, note: p.note, recordedAt: p.recordedAt, id: p.id)
            context.insert(entry)
            entry.goal = goal
        }
        for o in archive.objectives {
            let objective = Objective(title: o.title, month: o.month, plan: plan, area: o.area, id: o.id)
            objective.detail = o.detail
            objective.year = o.year
            objective.status = o.status
            objective.sortOrder = o.sortOrder
            objective.createdAt = o.createdAt
            objective.updatedAt = o.updatedAt
            context.insert(objective)
            objective.plan = plan
            objective.goal = o.goalID.flatMap { goals[$0] }
        }
        var priorities: [UUID: WeeklyPriority] = [:]
        for p in archive.priorities {
            let priority = WeeklyPriority(title: p.title, area: p.area, weekStart: p.weekStartDate, plan: plan,
                                          calendar: AppCalendar.current, id: p.id)
            priority.weekStartDate = p.weekStartDate
            priority.isoYear = p.isoYear
            priority.weekNumber = p.weekNumber
            priority.detail = p.detail
            priority.status = p.status
            priority.sortOrder = p.sortOrder
            priority.createdAt = p.createdAt
            priority.updatedAt = p.updatedAt
            context.insert(priority)
            priority.plan = plan
            priority.linkedGoal = p.goalID.flatMap { goals[$0] }
            priorities[p.id] = priority
        }
        for a in archive.actions {
            let action = DailyAction(title: a.title, date: a.date, area: a.area, plan: plan, calendar: AppCalendar.current, id: a.id)
            action.date = a.date
            action.detail = a.detail
            action.estimatedMinutes = a.estimatedMinutes
            action.scheduledTime = a.scheduledTime
            action.status = a.status
            action.completedAt = a.completedAt
            action.sortOrder = a.sortOrder
            action.recurrenceRuleRaw = a.recurrence
            action.seriesID = a.seriesID
            action.deletedAt = a.deletedAt
            action.calendarEventID = a.calendarEventID
            action.createdAt = a.createdAt
            action.updatedAt = a.updatedAt
            context.insert(action)
            action.plan = plan
            action.linkedPriority = a.priorityID.flatMap { priorities[$0] }
            action.linkedGoal = a.goalID.flatMap { goals[$0] }
        }
        for b in archive.budgetItems {
            let item = BudgetItem(name: b.name, category: b.category, kind: b.kind, monthlyAmount: b.monthlyAmount.value,
                                  isDreamLife: b.isDreamLife, plan: plan, id: b.id)
            item.startMonth = b.startMonth
            item.endMonth = b.endMonth
            item.notes = b.notes
            item.sortOrder = b.sortOrder
            item.createdAt = b.createdAt
            item.updatedAt = b.updatedAt
            context.insert(item)
            item.plan = plan
        }
        for f in archive.fundingSources {
            let source = FundingSource(name: f.name, kind: f.kind, plan: plan, id: f.id)
            source.currentMonthly = f.currentMonthly.value
            source.targetMonthly = f.targetMonthly.value
            source.growthNotes = f.growthNotes
            source.sortOrder = f.sortOrder
            source.createdAt = f.createdAt
            source.updatedAt = f.updatedAt
            context.insert(source)
            source.plan = plan
            source.linkedGoal = f.goalID.flatMap { goals[$0] }
        }
        var reviews: [UUID: Review] = [:]
        for r in archive.reviews {
            let review = Review(kind: r.kind, periodStart: r.periodStart, periodEnd: r.periodEnd, plan: plan, id: r.id)
            review.wins = r.wins
            review.lessons = r.lessons
            review.adjustments = r.adjustments
            review.energyScore = r.energyScore
            review.summary = r.summary
            review.identityReflection = r.identityReflection
            review.leavingBehindChecked = r.leavingBehindChecked
            review.headlineScores = r.headlineScores
            review.createdAt = r.createdAt
            review.updatedAt = r.updatedAt
            context.insert(review)
            review.plan = plan
            reviews[r.id] = review
        }
        for d in archive.dailyNotes {
            let note = DailyNote(date: d.date, plan: plan, id: d.id)
            note.wins = d.wins
            note.lesson = d.lesson
            note.tomorrowTopAction = d.tomorrowTopAction
            note.createdAt = d.createdAt
            note.updatedAt = d.updatedAt
            context.insert(note)
            note.plan = plan
            note.review = d.reviewID.flatMap { reviews[$0] }
        }
        for a in archive.promptAnswers {
            let answer = PromptAnswer(questionKey: a.questionKey, questionText: a.questionText, answerText: a.answerText,
                                      plan: plan, id: a.id)
            answer.answeredAt = a.answeredAt
            context.insert(answer)
            answer.plan = plan
        }
        for a in archive.attachments {
            if let base64 = a.dataBase64, let data = Data(base64Encoded: base64) {
                AttachmentStore.write(data, relativePath: a.relativePath)
            }
            let attachment = Attachment(kind: a.kind, relativePath: a.relativePath, originalFilename: a.originalFilename,
                                        plan: plan, id: a.id)
            attachment.createdAt = a.createdAt
            context.insert(attachment)
            attachment.plan = plan
        }
        // Set last, because inserting children touches nothing on the plan but keep it exact anyway.
        plan.updatedAt = r.updatedAt
        PlanOps.save(context)
        return plan
    }

    /// Imports an archive. Replace swaps out the plan with the same id (or
    /// adds it). Merge folds it into `target`, keeping the newer copy of
    /// each record. Returns the resulting plan.
    @discardableResult
    static func importArchive(_ archive: PlanArchive, mode: ImportMode, target: YearPlan?, allPlans: [YearPlan],
                              context: ModelContext) -> YearPlan {
        let clean = ArchiveCodec.repaired(archive)
        switch mode {
        case .replace:
            if let existing = allPlans.first(where: { $0.id == clean.plan.id }) {
                context.delete(existing)
                PlanOps.save(context)
            }
            return insert(clean, context: context)
        case .merge:
            guard let target else { return insert(clean, context: context) }
            let merged = ArchiveMerger.merge(existing: makeArchive(for: target), incoming: clean)
            context.delete(target)
            PlanOps.save(context)
            return insert(merged, context: context)
        }
    }
}
