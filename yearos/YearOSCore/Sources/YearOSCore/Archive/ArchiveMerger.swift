import Foundation

/// Merges an imported archive into an existing one, record by record.
///
/// Records are matched by id. When both sides have a record, the one with
/// the later `updatedAt` wins (the incoming one on a tie). Records on only
/// one side are kept. Everything lands in the existing plan: plan-level
/// fields take the incoming values only when the incoming archive is the
/// same plan and was edited more recently.
public enum ArchiveMerger {
    public static func merge(existing: PlanArchive, incoming: PlanArchive) -> PlanArchive {
        var result = existing
        if incoming.plan.id == existing.plan.id, incoming.plan.updatedAt >= existing.plan.updatedAt {
            result.plan = incoming.plan
        }
        result.goals = union(existing.goals, incoming.goals, stamp: \.updatedAt)
        result.goalProgress = union(existing.goalProgress, incoming.goalProgress, stamp: \.recordedAt)
        result.objectives = union(existing.objectives, incoming.objectives, stamp: \.updatedAt)
        result.priorities = union(existing.priorities, incoming.priorities, stamp: \.updatedAt)
        result.actions = union(existing.actions, incoming.actions, stamp: \.updatedAt)
        result.budgetItems = union(existing.budgetItems, incoming.budgetItems, stamp: \.updatedAt)
        result.fundingSources = union(existing.fundingSources, incoming.fundingSources, stamp: \.updatedAt)
        result.reviews = union(existing.reviews, incoming.reviews, stamp: \.updatedAt)
        result.dailyNotes = union(existing.dailyNotes, incoming.dailyNotes, stamp: \.updatedAt)
        result.promptAnswers = mergeAnswers(existing.promptAnswers, incoming.promptAnswers)
        result.attachments = union(existing.attachments, incoming.attachments, stamp: \.createdAt)
        result.exportedAt = max(existing.exportedAt, incoming.exportedAt)
        return ArchiveCodec.repaired(result).canonicalized()
    }

    static func union<T: Identifiable>(_ a: [T], _ b: [T], stamp: KeyPath<T, Date>) -> [T] where T.ID == UUID {
        var map: [UUID: T] = [:]
        for item in a { map[item.id] = item }
        for item in b {
            if let current = map[item.id], current[keyPath: stamp] > item[keyPath: stamp] {
                continue
            }
            map[item.id] = item
        }
        return Array(map.values)
    }

    /// Answers are unique per question key: the most recent answer wins.
    static func mergeAnswers(_ a: [PromptAnswerRecord], _ b: [PromptAnswerRecord]) -> [PromptAnswerRecord] {
        var byKey: [String: PromptAnswerRecord] = [:]
        for answer in a + b {
            if let current = byKey[answer.questionKey], current.answeredAt > answer.answeredAt { continue }
            byKey[answer.questionKey] = answer
        }
        return Array(byKey.values)
    }
}
