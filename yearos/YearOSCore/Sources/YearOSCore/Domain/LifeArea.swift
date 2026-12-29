import Foundation

/// The five canonical life areas. Fixed in v1: names are not user-editable,
/// but a theme may change each area's color and symbol.
public enum LifeArea: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case body
    case business
    case brain
    case bank
    case being

    public var id: String { rawValue }

    /// Short label used everywhere in the UI.
    public var displayName: String {
        switch self {
        case .body: "Body"
        case .business: "Business"
        case .brain: "Brain"
        case .bank: "Bank"
        case .being: "Being"
        }
    }

    /// Longer label that reconciles the planner's two vocabularies
    /// (business/brand, bank/money).
    public var fullName: String {
        switch self {
        case .body: "Body"
        case .business: "Business & Brand"
        case .brain: "Brain"
        case .bank: "Bank & Money"
        case .being: "Being"
        }
    }

    public var summary: String {
        switch self {
        case .body: "Health, fitness, nutrition and sleep"
        case .business: "Career, brand, clients and revenue"
        case .brain: "Learning, skills and mindset"
        case .bank: "Money, savings, debt and investing"
        case .being: "Spirit, emotions, relationships and joy"
        }
    }

    /// Default SF Symbol. Themes can override it.
    public var defaultSymbol: String {
        switch self {
        case .body: "figure.run"
        case .business: "briefcase.fill"
        case .brain: "brain.head.profile"
        case .bank: "banknote.fill"
        case .being: "sparkles"
        }
    }

    /// Accepts the canonical names plus the planner's alternates and a few
    /// common words, so imported or AI-written data maps cleanly.
    public init?(loose value: String) {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch key {
        case "body", "health", "fitness", "physical", "nutrition", "sleep":
            self = .body
        case "business", "brand", "career", "work", "job":
            self = .business
        case "brain", "mind", "mental", "learning", "education":
            self = .brain
        case "bank", "money", "finance", "finances", "financial", "wealth":
            self = .bank
        case "being", "spirit", "spiritual", "emotional", "soul", "relationships", "joy":
            self = .being
        default:
            return nil
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let area = LifeArea(loose: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unknown life area \"\(raw)\". Use body, business, brain, bank or being."
            )
        }
        self = area
    }
}
