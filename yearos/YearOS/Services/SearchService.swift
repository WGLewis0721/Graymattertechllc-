import Foundation
import YearOSCore

/// Builds the search index from a plan.
@MainActor
enum SearchService {
    static func index(for plan: YearPlan) -> SearchIndex {
        var docs: [SearchDocument] = []
        for g in plan.goals ?? [] {
            docs.append(SearchDocument(id: g.id, kind: .goal, title: g.title, body: [g.detail, g.notes, g.targetMetric].joined(separator: " "),
                                       date: g.deadline, area: g.area))
        }
        for o in plan.objectives ?? [] {
            docs.append(SearchDocument(id: o.id, kind: .objective, title: o.title, body: o.detail,
                                       date: AppCalendar.current.monthStart(year: o.year, month: o.month), area: o.area))
        }
        for p in plan.priorities ?? [] {
            docs.append(SearchDocument(id: p.id, kind: .priority, title: p.title, body: p.detail, date: p.weekStartDate, area: p.area))
        }
        for a in plan.liveActions {
            docs.append(SearchDocument(id: a.id, kind: .action, title: a.title, body: a.detail, date: a.date, area: a.area))
        }
        for r in plan.reviews ?? [] {
            let notes = r.sortedNotes.map { "\($0.wins) \($0.lesson) \($0.tomorrowTopAction)" }.joined(separator: " ")
            docs.append(SearchDocument(id: r.id, kind: .review,
                                       title: "\(r.kind.displayName) review · \(Formatters.monthDay(r.periodStart))",
                                       body: [r.wins, r.lessons, r.adjustments, r.summary, r.identityReflection, notes].joined(separator: " "),
                                       date: r.periodStart))
        }
        for answer in plan.promptAnswers ?? [] where !answer.answerText.isEmpty {
            docs.append(SearchDocument(id: answer.id, kind: .answer, title: answer.answerText,
                                       body: answer.questionText, date: answer.answeredAt))
        }
        return SearchIndex(documents: docs)
    }
}
