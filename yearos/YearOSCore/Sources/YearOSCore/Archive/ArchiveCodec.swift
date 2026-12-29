import Foundation

public struct ArchiveIssue: Sendable, Hashable, CustomStringConvertible {
    public enum Severity: String, Sendable { case error, warning }
    public var severity: Severity
    public var message: String
    public var description: String { "\(severity.rawValue): \(message)" }
}

public enum ArchiveError: Error, LocalizedError, Equatable {
    case notAnArchive
    case unsupportedVersion(Int)
    case invalid([String])
    case unreadable(String)

    public var errorDescription: String? {
        switch self {
        case .notAnArchive:
            "This file isn't a \(Brand.appName) plan export."
        case .unsupportedVersion(let v):
            "This file uses schema version \(v), which is newer than this version of \(Brand.appName) understands. Update the app and try again."
        case .invalid(let messages):
            "This file has problems that would lose data: " + messages.joined(separator: "; ")
        case .unreadable(let detail):
            "This file couldn't be read: \(detail)"
        }
    }
}

public enum ArchiveCodec {
    public static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(ISO8601Millis.string(from: date))
        }
        return encoder
    }

    public static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = ISO8601Millis.date(from: text) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "\"\(text)\" is not an ISO 8601 date")
            }
            return date
        }
        return decoder
    }

    public static func encode(_ archive: PlanArchive) throws -> Data {
        try makeEncoder().encode(archive.canonicalized())
    }

    private struct Probe: Decodable {
        var format: String?
        var schemaVersion: Int?
    }

    public static func decode(_ data: Data) throws -> PlanArchive {
        let probe: Probe
        do {
            probe = try JSONDecoder().decode(Probe.self, from: data)
        } catch {
            throw ArchiveError.notAnArchive
        }
        guard probe.format == PlanArchive.format, let version = probe.schemaVersion else {
            throw ArchiveError.notAnArchive
        }
        guard version <= PlanArchive.currentSchemaVersion else {
            throw ArchiveError.unsupportedVersion(version)
        }
        do {
            return try makeDecoder().decode(PlanArchive.self, from: data)
        } catch let error as DecodingError {
            throw ArchiveError.unreadable(describe(error))
        }
    }

    /// Checks ids, references and ranges. Errors block an import; warnings
    /// describe what `repaired(_:)` will fix.
    public static func validate(_ archive: PlanArchive) -> [ArchiveIssue] {
        var issues: [ArchiveIssue] = []
        func duplicates<T: Identifiable>(_ items: [T], _ name: String) where T.ID == UUID {
            var seen = Set<UUID>()
            for item in items where !seen.insert(item.id).inserted {
                issues.append(ArchiveIssue(severity: .error, message: "Two \(name) share the id \(item.id)"))
            }
        }
        duplicates(archive.goals, "goals")
        duplicates(archive.goalProgress, "progress entries")
        duplicates(archive.objectives, "objectives")
        duplicates(archive.priorities, "priorities")
        duplicates(archive.actions, "actions")
        duplicates(archive.budgetItems, "budget items")
        duplicates(archive.fundingSources, "funding sources")
        duplicates(archive.reviews, "reviews")
        duplicates(archive.dailyNotes, "daily notes")
        duplicates(archive.promptAnswers, "answers")
        duplicates(archive.attachments, "attachments")

        if !(1900...2200).contains(archive.plan.year) {
            issues.append(ArchiveIssue(severity: .error, message: "Plan year \(archive.plan.year) is out of range"))
        }

        let goalIDs = Set(archive.goals.map(\.id))
        let priorityIDs = Set(archive.priorities.map(\.id))
        let reviewIDs = Set(archive.reviews.map(\.id))
        let actionIDs = Set(archive.actions.map(\.id))

        for goal in archive.goals {
            if let parent = goal.parentID, !goalIDs.contains(parent) {
                issues.append(ArchiveIssue(severity: .warning, message: "Goal “\(goal.title)” points to a missing parent goal"))
            }
            if goal.parentID == goal.id {
                issues.append(ArchiveIssue(severity: .warning, message: "Goal “\(goal.title)” is its own parent"))
            }
            if let q = goal.quarter, !(1...4).contains(q) {
                issues.append(ArchiveIssue(severity: .warning, message: "Goal “\(goal.title)” has quarter \(q)"))
            }
            if let m = goal.month, !(1...12).contains(m) {
                issues.append(ArchiveIssue(severity: .warning, message: "Goal “\(goal.title)” has month \(m)"))
            }
        }
        for entry in archive.goalProgress where !goalIDs.contains(entry.goalID) {
            issues.append(ArchiveIssue(severity: .warning, message: "A progress entry points to a missing goal and will be dropped"))
        }
        for objective in archive.objectives {
            if !(1...12).contains(objective.month) {
                issues.append(ArchiveIssue(severity: .warning, message: "Objective “\(objective.title)” has month \(objective.month)"))
            }
            if let g = objective.goalID, !goalIDs.contains(g) {
                issues.append(ArchiveIssue(severity: .warning, message: "Objective “\(objective.title)” points to a missing goal"))
            }
        }
        for priority in archive.priorities {
            if let g = priority.goalID, !goalIDs.contains(g) {
                issues.append(ArchiveIssue(severity: .warning, message: "Priority “\(priority.title)” points to a missing goal"))
            }
        }
        for action in archive.actions {
            if let p = action.priorityID, !priorityIDs.contains(p) {
                issues.append(ArchiveIssue(severity: .warning, message: "Action “\(action.title)” points to a missing priority"))
            }
            if let g = action.goalID, !goalIDs.contains(g) {
                issues.append(ArchiveIssue(severity: .warning, message: "Action “\(action.title)” points to a missing goal"))
            }
            if let s = action.seriesID, !actionIDs.contains(s) {
                issues.append(ArchiveIssue(severity: .warning, message: "Action “\(action.title)” points to a missing repeat series"))
            }
            if let r = action.recurrence, RecurrenceRule(storageString: r) == nil {
                issues.append(ArchiveIssue(severity: .warning, message: "Action “\(action.title)” has an unreadable repeat rule"))
            }
        }
        for item in archive.budgetItems where !(1...12).contains(item.startMonth) || !(1...12).contains(item.endMonth) {
            issues.append(ArchiveIssue(severity: .warning, message: "Budget item “\(item.name)” has months outside 1–12"))
        }
        for source in archive.fundingSources {
            if let g = source.goalID, !goalIDs.contains(g) {
                issues.append(ArchiveIssue(severity: .warning, message: "Funding source “\(source.name)” points to a missing goal"))
            }
        }
        for note in archive.dailyNotes {
            if let r = note.reviewID, !reviewIDs.contains(r) {
                issues.append(ArchiveIssue(severity: .warning, message: "A daily note points to a missing review"))
            }
        }
        for review in archive.reviews {
            if let e = review.energyScore, !(1...10).contains(e) {
                issues.append(ArchiveIssue(severity: .warning, message: "A review has energy score \(e)"))
            }
        }
        return issues
    }

    /// A copy with every dangling reference cleared and every out-of-range
    /// value clamped, so the result imports without losing any record.
    public static func repaired(_ archive: PlanArchive) -> PlanArchive {
        var a = archive
        let goalIDs = Set(a.goals.map(\.id))
        let priorityIDs = Set(a.priorities.map(\.id))
        let reviewIDs = Set(a.reviews.map(\.id))
        let actionIDs = Set(a.actions.map(\.id))
        for i in a.goals.indices {
            if let p = a.goals[i].parentID, !goalIDs.contains(p) || p == a.goals[i].id { a.goals[i].parentID = nil }
            if let q = a.goals[i].quarter { a.goals[i].quarter = min(max(q, 1), 4) }
            if let m = a.goals[i].month { a.goals[i].month = min(max(m, 1), 12) }
        }
        a.goalProgress.removeAll { !goalIDs.contains($0.goalID) }
        for i in a.objectives.indices {
            a.objectives[i].month = min(max(a.objectives[i].month, 1), 12)
            if let g = a.objectives[i].goalID, !goalIDs.contains(g) { a.objectives[i].goalID = nil }
        }
        for i in a.priorities.indices {
            if let g = a.priorities[i].goalID, !goalIDs.contains(g) { a.priorities[i].goalID = nil }
        }
        for i in a.actions.indices {
            if let p = a.actions[i].priorityID, !priorityIDs.contains(p) { a.actions[i].priorityID = nil }
            if let g = a.actions[i].goalID, !goalIDs.contains(g) { a.actions[i].goalID = nil }
            if let s = a.actions[i].seriesID, !actionIDs.contains(s) { a.actions[i].seriesID = nil }
            if let r = a.actions[i].recurrence, RecurrenceRule(storageString: r) == nil { a.actions[i].recurrence = nil }
        }
        for i in a.budgetItems.indices {
            a.budgetItems[i].startMonth = min(max(a.budgetItems[i].startMonth, 1), 12)
            a.budgetItems[i].endMonth = min(max(a.budgetItems[i].endMonth, a.budgetItems[i].startMonth), 12)
        }
        for i in a.fundingSources.indices {
            if let g = a.fundingSources[i].goalID, !goalIDs.contains(g) { a.fundingSources[i].goalID = nil }
        }
        for i in a.dailyNotes.indices {
            if let r = a.dailyNotes[i].reviewID, !reviewIDs.contains(r) { a.dailyNotes[i].reviewID = nil }
        }
        for i in a.reviews.indices {
            if let e = a.reviews[i].energyScore { a.reviews[i].energyScore = min(max(e, 1), 10) }
        }
        return a
    }

    static func describe(_ error: DecodingError) -> String {
        func path(_ context: DecodingError.Context) -> String {
            let p = context.codingPath.map { $0.intValue.map { "[\($0)]" } ?? $0.stringValue }.joined(separator: ".")
            return p.isEmpty ? "the top level" : p
        }
        switch error {
        case .keyNotFound(let key, let context):
            return "missing “\(key.stringValue)” at \(path(context))"
        case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context):
            return "\(context.debugDescription) at \(path(context))"
        @unknown default:
            return "unknown decoding error"
        }
    }
}
