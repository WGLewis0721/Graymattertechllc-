import Foundation

/// Guesses which life area a free-text goal belongs to.
public enum AreaClassifier {
    static let keywords: [LifeArea: [String]] = [
        .body: ["gym", "run", "running", "marathon", "5k", "10k", "weight", "lbs", "pounds", "kg", "fitness",
                "workout", "workouts", "exercise", "health", "healthy", "sleep", "eat", "eating", "nutrition",
                "yoga", "pilates", "strong", "strength", "walk", "steps", "body", "skin", "water", "lift", "physical"],
        .business: ["business", "launch", "client", "clients", "revenue", "company", "career", "job",
                    "promotion", "promoted", "product", "sell", "customers", "sales", "studio", "agency",
                    "startup", "hire", "raise", "salary", "work", "boss", "ceo", "shop", "store", "contract",
                    "contracts", "offer", "board", "firm", "practice", "office"],
        .brand: ["brand", "followers", "content", "podcast", "instagram", "youtube", "tiktok", "audience",
                 "newsletter", "subscribers", "speaking", "speaker", "stage", "keynote", "press", "known",
                 "visibility", "post", "posting", "publish", "website", "portfolio", "photoshoot",
                 "linkedin", "community", "interview", "interviews", "feature", "featured"],
        .brain: ["read", "reading", "books", "book", "learn", "learning", "course", "study", "degree",
                 "certification", "certified", "language", "spanish", "french", "skill", "skills", "school",
                 "class", "mental", "mindset", "write", "writing", "masters", "mba", "exam"],
        .bank: ["save", "saving", "savings", "debt", "invest", "investing", "investment", "money", "income",
                "budget", "house", "home", "mortgage", "emergency", "fund", "net", "worth", "credit", "pay",
                "payoff", "loan", "loans", "retirement", "401k", "ira", "stocks", "wealth", "financial", "$"],
        .being: ["faith", "pray", "prayer", "god", "spiritual", "meditate", "meditation", "journal", "peace",
                 "therapy", "family", "love", "relationship", "relationships", "friends", "friendship",
                 "travel", "trip", "joy", "gratitude", "church", "self-care", "selfcare", "boundaries",
                 "emotional", "heal", "healing", "marriage", "kids", "dating", "rest", "solo"]
    ]

    public static func infer(_ text: String) -> LifeArea? {
        let normalized = text.lowercased()
        let tokens = Set(SearchIndex.tokenize(normalized, normalized: true))
        var scores: [LifeArea: Int] = [:]
        for (area, words) in keywords {
            for word in words {
                if word == "$" {
                    if normalized.contains("$") { scores[area, default: 0] += 2 }
                } else if tokens.contains(word) {
                    scores[area, default: 0] += 1
                }
            }
        }
        let best = scores.max { a, b in
            if a.value != b.value { return a.value < b.value }
            return LifeArea.allCases.firstIndex(of: a.key)! > LifeArea.allCases.firstIndex(of: b.key)!
        }
        guard let best, best.value > 0 else { return nil }
        return best.key
    }
}

/// Pulls a numeric target out of a goal like "Save $10,000" or "Read 24 books".
public enum TargetExtractor {
    public struct Target: Sendable, Equatable {
        public var value: Double
        public var unit: String
    }

    static let stopWords: Set<String> = ["a", "an", "the", "in", "by", "for", "per", "of", "to", "and", "or", "my", "this", "each", "every"]

    public static func extract(_ text: String, ignoringYear year: Int? = nil) -> Target? {
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            guard chars[i].isNumber else {
                i += 1
                continue
            }
            // Look back for a currency sign, skipping spaces.
            var j = i - 1
            while j >= 0, chars[j] == " " { j -= 1 }
            let hasDollar = j >= 0 && chars[j] == "$"

            var digits = ""
            var k = i
            while k < chars.count, chars[k].isNumber || chars[k] == "," || (chars[k] == "." && k + 1 < chars.count && chars[k + 1].isNumber) {
                if chars[k] != "," { digits.append(chars[k]) }
                k += 1
            }
            var multiplier = 1.0
            if k < chars.count, chars[k] == "k" || chars[k] == "K" {
                let nextIsLetter = k + 1 < chars.count && chars[k + 1].isLetter
                if !nextIsLetter {
                    multiplier = 1000
                    k += 1
                }
            }
            guard let raw = Double(digits) else {
                i = k
                continue
            }
            let value = raw * multiplier
            let isYear = !hasDollar && multiplier == 1 && digits.count == 4 && (1900...2100).contains(Int(raw))
            if isYear || (year != nil && Int(raw) == year && !hasDollar) {
                i = k
                continue
            }
            if hasDollar { return Target(value: value, unit: "$") }
            if k < chars.count, chars[k] == "%" { return Target(value: value, unit: "%") }
            // Next word as the unit.
            var m = k
            while m < chars.count, chars[m] == " " { m += 1 }
            var word = ""
            while m < chars.count, chars[m].isLetter {
                word.append(chars[m])
                m += 1
            }
            let unit = stopWords.contains(word.lowercased()) ? "" : word.lowercased()
            return Target(value: value, unit: unit)
        }
        return nil
    }
}

public enum TextShortener {
    /// The first line of `text`, trimmed to about `limit` characters at a word boundary.
    public static func short(_ text: String, limit: Int = 60) -> String {
        let firstLine = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? text
        let trimmed = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > limit else { return trimmed }
        let cut = trimmed.prefix(limit)
        if let space = cut.lastIndex(of: " ") {
            return String(cut[..<space]) + "…"
        }
        return String(cut) + "…"
    }
}
