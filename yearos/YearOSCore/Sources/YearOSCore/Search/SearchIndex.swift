import Foundation

public enum SearchKind: String, CaseIterable, Codable, Sendable, Identifiable {
    case goal, objective, priority, action, review, answer

    public var id: String { rawValue }

    public var groupTitle: String {
        switch self {
        case .goal: "Goals"
        case .objective: "Monthly objectives"
        case .priority: "Weekly priorities"
        case .action: "Daily actions"
        case .review: "Reviews"
        case .answer: "Define answers"
        }
    }

    public var symbol: String {
        switch self {
        case .goal: "target"
        case .objective: "calendar"
        case .priority: "flag.fill"
        case .action: "checkmark.circle"
        case .review: "text.book.closed"
        case .answer: "quote.opening"
        }
    }
}

public struct SearchDocument: Sendable, Hashable, Identifiable {
    public var id: UUID
    public var kind: SearchKind
    public var title: String
    public var body: String
    public var date: Date?
    public var area: LifeArea?

    public init(id: UUID, kind: SearchKind, title: String, body: String = "", date: Date? = nil, area: LifeArea? = nil) {
        self.id = id
        self.kind = kind
        self.title = title
        self.body = body
        self.date = date
        self.area = area
    }
}

public struct SearchHit: Sendable, Hashable, Identifiable {
    public var document: SearchDocument
    public var score: Int
    public var id: UUID { document.id }
}

public struct SearchResultGroup: Sendable, Hashable, Identifiable {
    public var kind: SearchKind
    public var hits: [SearchHit]
    public var id: String { kind.rawValue }
}

/// An in-memory index over everything the user wrote. Built once when the
/// search palette opens; each query is a linear scan over pre-tokenized
/// entries, which stays well under 100 ms for tens of thousands of items.
public struct SearchIndex: Sendable {
    struct Entry: Sendable {
        var document: SearchDocument
        var titleTokens: [String]
        var bodyTokens: [String]
        var titleNorm: String
    }

    let entries: [Entry]

    public init(documents: [SearchDocument]) {
        entries = documents.map { doc in
            let titleNorm = SearchIndex.normalize(doc.title)
            return Entry(
                document: doc,
                titleTokens: SearchIndex.tokenize(titleNorm, normalized: true),
                bodyTokens: SearchIndex.tokenize(doc.body),
                titleNorm: titleNorm
            )
        }
    }

    public var count: Int { entries.count }

    public static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil).lowercased()
    }

    public static func tokenize(_ text: String, normalized: Bool = false) -> [String] {
        let source = normalized ? text : normalize(text)
        var tokens: [String] = []
        var current = ""
        for ch in source {
            if ch.isLetter || ch.isNumber {
                current.append(ch)
            } else if !current.isEmpty {
                tokens.append(current)
                current = ""
            }
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }

    public func search(_ query: String, limit: Int = 80) -> [SearchHit] {
        let normQuery = SearchIndex.normalize(query).trimmingCharacters(in: .whitespacesAndNewlines)
        let terms = SearchIndex.tokenize(normQuery, normalized: true)
        guard !terms.isEmpty else { return [] }

        var hits: [SearchHit] = []
        for entry in entries {
            var total = 0
            var matchedAll = true
            for term in terms {
                let score = SearchIndex.score(term: term, entry: entry)
                if score == 0 {
                    matchedAll = false
                    break
                }
                total += score
            }
            guard matchedAll else { continue }
            if entry.titleNorm.hasPrefix(normQuery) { total += 5 }
            hits.append(SearchHit(document: entry.document, score: total))
        }
        hits.sort {
            if $0.score != $1.score { return $0.score > $1.score }
            let d0 = $0.document.date ?? .distantPast
            let d1 = $1.document.date ?? .distantPast
            if d0 != d1 { return d0 > d1 }
            return $0.document.title < $1.document.title
        }
        return Array(hits.prefix(limit))
    }

    public func groupedSearch(_ query: String, limitPerKind: Int = 12) -> [SearchResultGroup] {
        let hits = search(query, limit: 1000)
        return SearchKind.allCases.compactMap { kind in
            let group = hits.filter { $0.document.kind == kind }
            return group.isEmpty ? nil : SearchResultGroup(kind: kind, hits: Array(group.prefix(limitPerKind)))
        }
    }

    static func score(term: String, entry: Entry) -> Int {
        var best = 0
        for token in entry.titleTokens {
            if token == term { return 6 }
            if token.hasPrefix(term) { best = max(best, 4) }
        }
        if best > 0 { return best }
        for token in entry.bodyTokens {
            if token == term { return 2 }
            if token.hasPrefix(term) { best = 1 }
        }
        if best > 0 { return best }
        if term.count >= 3, entry.titleNorm.contains(term) { return 1 }
        return 0
    }
}
