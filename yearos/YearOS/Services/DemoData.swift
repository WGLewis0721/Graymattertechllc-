import Foundation
import SwiftData
import YearOSCore

/// A complete sample plan for a fictional person, for previews, first-run
/// exploring and tests. It is a separate plan flagged `isDemo`, never mixed
/// with real data, and can be deleted in one click from Settings → Data.
@MainActor
enum DemoData {
    static let personName = "Jordan Avery"

    static func sampleAnswers() -> OnboardingAnswers {
        var a = OnboardingAnswers()
        a.identity = "By December 31, I am a designer who runs her own studio from a sunny corner of her apartment. I wake at 6:30, move my body before I open my laptop, keep my promises to clients and to myself, and have six months of savings in the bank. I rest without guilt."
        a.fiveBiggest = [
            "Launch my design studio and sign 10 clients",
            "Save $12,000 for a six-month emergency fund",
            "Run a half marathon",
            "Read 24 books",
            "Take a solo trip to Lisbon"
        ]
        a.spiritual = "Ten minutes of quiet every morning"
        a.mental = "Finish a UX research certification"
        a.physical = "Strength train three times a week"
        a.emotional = "Therapy twice a month and one phone-free evening a week"
        a.leavingBehind = "Snoozing my alarm\nSaying yes when I mean no\nPricing my work by guesswork\nDoom-scrolling in bed"
        a.health = "Annual checkup, no routine beyond that"
        a.fitness = "Walks on weekends, nothing structured"
        a.nutrition = "Coffee for breakfast, takeout three nights a week"
        a.sleep = "About six hours, phone in bed"
        a.careerGoals = "Leave my agency job by June, grow the studio to $10k months, publish two case studies"
        a.revenueTarget = 96_000
        a.setValue("2027 has to be different because I'm done building other people's dreams on my best hours.", forKey: AnswerKey.visionWhy)
        a.setValue("Time after work\nFear of charging what I'm worth\nNo savings cushion", forKey: AnswerKey.standing)
        a.setValue("Disciplined. Radiant. Unhurried.", forKey: AnswerKey.identityWords)
        a.setValue("I am someone people trust with their best ideas.", forKey: AnswerKey.identityBelief)
        a.setValue("I never miss two workouts in a row\nI check my accounts every Sunday\nI pray before I touch my phone", forKey: AnswerKey.standards)
        a.setValue("Senior product designer at an agency: eight years of brand and app work, research, and leading small teams.", forKey: AnswerKey.currentWork)
        a.setValue("I want to be known for warm, rigorous design that makes small businesses look established.", forKey: AnswerKey.brand)
        a.setValue("5:30 Wake, pray and journal before the phone\n6:15 Pilates or a run\n7:30 Breakfast and the identity statement\n8:30 Deep work on client projects\n12:30 Lunch outside, short walk\n13:30 Client calls and reviews\n16:00 Post one case study note, reply to two leads\n18:30 Dinner with people I love\n20:00 Read twenty pages, plan tomorrow\n21:45 Phone away, lights out by ten", forKey: AnswerKey.tuesday)
        a.setValue("When I fall off, I start again with the smallest version: one workout, one page, one honest number.", forKey: AnswerKey.comeback)
        return a
    }

    @discardableResult
    static func createDemoPlan(year: Int, context: ModelContext, today: Date = Date()) -> YearPlan {
        let cal = AppCalendar.current
        let plan = YearPlan(year: year, title: "Sample: \(personName)'s \(year)")
        plan.isDemo = true
        plan.currencyCode = "USD"
        plan.monthlyGrowthPercent = 4
        context.insert(plan)

        let answers = sampleAnswers()
        PlanBuilder.store(answers, in: plan, context: context, neutralWording: false)
        let draft = PlanTemplateGenerator.generate(from: answers, year: year, today: today, calendar: cal)
        PlanBuilder.finishOnboarding(plan: plan, draft: draft, context: context)

        // Price the dream life.
        let amounts: [BudgetCategory: Decimal] = [
            .housing: 2400, .transport: 350, .food: 650, .health: 280, .business: 220, .education: 120,
            .travel: 300, .giving: 150, .savings: 1000, .debt: 250, .lifestyle: 300
        ]
        for item in plan.budgetItems ?? [] {
            item.monthlyAmount = amounts[item.category] ?? 0
        }
        let currentLife: [(String, BudgetCategory, BudgetKind, Decimal)] = [
            ("Rent today", .housing, .expense, 1850),
            ("Groceries and takeout", .food, .expense, 780),
            ("Phone and internet", .other, .expense, 140),
            ("Student loan", .debt, .debtPayoff, 250),
            ("Savings transfer", .savings, .savingsGoal, 200)
        ]
        for row in currentLife {
            PlanOps.addBudgetItem(row.0, category: row.1, plan: plan, context: context, kind: row.2, amount: row.3, isDreamLife: false)
        }
        let trip = PlanOps.addBudgetItem("Lisbon trip", category: .travel, plan: plan, context: context, amount: 1200)
        trip.startMonth = 9
        trip.endMonth = 9
        let sources = plan.sortedFundingSources
        if let job = sources.first {
            job.name = "Agency salary"
            job.currentMonthly = 4600
            job.targetMonthly = 0
            job.growthNotes = "Leaving by June."
        }
        if sources.count > 1 {
            sources[1].currentMonthly = 1800
        }
        let freelance = PlanOps.addFundingSource("Freelance retainers", kind: .freelance, plan: plan, context: context)
        freelance.currentMonthly = 900
        freelance.targetMonthly = 2500

        // Progress on a few goals.
        for goal in plan.headlineGoals {
            switch goal.sourceKey {
            case AnswerKey.biggest(2): PlanOps.logProgress(goal, value: 3100, note: "Opened a high-yield account", context: context)
            case AnswerKey.biggest(4): PlanOps.logProgress(goal, value: 5, note: "Five down", context: context)
            case AnswerKey.biggest(1): goal.status = .inProgress
            default: break
            }
        }

        // Two weeks of history, today, and the week ahead.
        let titles: [(String, LifeArea, Int)] = [
            ("Morning strength session", .body, 45), ("Send two client pitches", .business, 30),
            ("Read 20 pages", .brain, 25), ("Move $50 to savings", .bank, 5), ("Ten minutes of quiet", .being, 10),
            ("Edit portfolio case study", .business, 60), ("Long run", .body, 70)
        ]
        let start = cal.addingDays(-14, to: cal.startOfDay(today))
        for offset in 0..<22 {
            let day = cal.addingDays(offset, to: start)
            let isPast = day < cal.startOfDay(today)
            for (i, item) in titles.enumerated() where (offset + i) % 3 != 0 {
                let action = PlanOps.addAction(item.0, area: item.1, on: day, plan: plan, context: context, minutes: item.2)
                if isPast {
                    action.status = (offset * 7 + i) % 5 == 0 ? .skipped : .done
                    action.completedAt = action.status == .done ? day.addingTimeInterval(9 * 3600) : nil
                }
            }
        }
        let habit = PlanOps.addAction("Drink water before coffee", area: .body, on: start, plan: plan, context: context,
                                      minutes: 1, recurrence: .daily)
        habit.status = .done

        // A review with a daily note.
        let lastWeek = cal.addingDays(-7, to: cal.startOfDay(today))
        let review = PlanOps.openReview(.weekly, containing: lastWeek, plan: plan, context: context)
        review.wins = "Sent eight pitches and landed a discovery call."
        review.lessons = "Mornings work; evenings don't."
        review.adjustments = "Pitch before lunch. Lights out by 10:30."
        review.energyScore = 7
        PlanOps.saveDailyNote(day: cal.addingDays(-1, to: cal.startOfDay(today)), wins: "Finished the case study draft",
                              lesson: "Ask for the deposit up front", tomorrowTop: "", plan: plan, context: context)
        PlanOps.save(context)
        return plan
    }

    /// Adds thousands of actions for performance checks (Settings → Data, debug builds).
    static func addStressTestActions(count: Int, to plan: YearPlan, context: ModelContext) {
        let cal = AppCalendar.current
        let start = cal.date(year: plan.year, month: 1, day: 1)
        let areas = LifeArea.allCases
        for i in 0..<count {
            let day = cal.addingDays(i % 365, to: start)
            let action = DailyAction(title: "Stress test action \(i + 1)", date: day, area: areas[i % areas.count], plan: plan, calendar: cal)
            action.sortOrder = 1000 + i
            if i % 3 == 0 { action.status = .done }
            context.insert(action)
            action.plan = plan
        }
        PlanOps.save(context)
    }
}
