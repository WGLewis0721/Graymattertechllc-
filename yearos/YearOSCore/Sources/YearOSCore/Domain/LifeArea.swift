import Foundation

/// The six pillars. Each one is a planning section (04 to 09) with its own
/// target and standard. Fixed in v1: names are not user-editable.
///
/// Stored as the raw value, so plans saved with the earlier five areas open
/// unchanged: `business` stays Business, `bank` stays Bank, and Brand is new.
public enum LifeArea: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case body
    case business
    case brand
    case brain
    case bank
    case being

    public var id: String { rawValue }

    /// Short label used everywhere in the UI.
    public var displayName: String {
        switch self {
        case .body: "Body"
        case .business: "Business"
        case .brand: "Brand"
        case .brain: "Brain"
        case .bank: "Bank"
        case .being: "Being"
        }
    }

    /// Kept for older call sites; the pillars no longer share names.
    public var fullName: String { displayName }

    /// The pillar's number in the planner's contents: 04 Body through 09 Being.
    public var sectionNumber: Int { 4 + (LifeArea.allCases.firstIndex(of: self) ?? 0) }

    /// "04", "05", …
    public var numberLabel: String { String(format: "%02d", sectionNumber) }

    public var summary: String {
        switch self {
        case .body: "Health, movement, nutrition and sleep"
        case .business: "Work, clients, revenue and career"
        case .brand: "Reputation, audience and the work you're known for"
        case .brain: "Learning, reading, skills and mindset"
        case .bank: "Income, savings, debt and investing"
        case .being: "Faith, emotions, relationships and rest"
        }
    }

    /// A starting standard, shown until the person writes her own.
    public var defaultStandard: String {
        switch self {
        case .body: "I move my body before I open my laptop."
        case .business: "I do the work that pays before the work that impresses."
        case .brand: "I show up publicly, on schedule, whether or not I feel ready."
        case .brain: "I read something that makes me better every day."
        case .bank: "I know my numbers every Sunday."
        case .being: "I meet God and myself before I meet anyone else."
        }
    }

    /// Default SF Symbol. Themes can override it; the default interface is typographic.
    public var defaultSymbol: String {
        switch self {
        case .body: "figure.walk"
        case .business: "briefcase"
        case .brand: "camera"
        case .brain: "book.closed"
        case .bank: "building.columns"
        case .being: "leaf"
        }
    }

    /// Accepts the canonical names plus the planner's alternates and a few
    /// common words, so imported or AI-written data maps cleanly.
    public init?(loose value: String) {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch key {
        case "body", "health", "fitness", "physical", "nutrition", "sleep":
            self = .body
        case "business", "career", "work", "job":
            self = .business
        case "brand", "personal brand", "audience", "content", "reputation", "visibility":
            self = .brand
        case "brain", "mind", "mental", "learning", "education":
            self = .brain
        case "bank", "money", "finance", "finances", "financial", "wealth":
            self = .bank
        case "being", "spirit", "spiritual", "faith", "emotional", "soul", "relationships", "joy":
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
                debugDescription: "Unknown pillar \"\(raw)\". Use body, business, brand, brain, bank or being."
            )
        }
        self = area
    }
}
