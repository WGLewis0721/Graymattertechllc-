import Foundation

/// The planner's sixteen sections, in reading order. Their numbers are the
/// tabs on the right-hand rail and the entries on the Contents page.
public enum PlannerSection: Int, CaseIterable, Identifiable, Sendable, Codable {
    case identity = 1
    case annualGoals
    case ordinaryTuesday
    case body
    case business
    case brand
    case brain
    case bank
    case being
    case fourQuarters
    case monthlyPages
    case priceTag
    case monthlyBreakdown
    case fundingStrategy
    case weeklyMonthlyReviews
    case quarterlyAnnualReviews

    public var id: Int { rawValue }
    public var number: Int { rawValue }
    /// "01" … "16".
    public var numberLabel: String { String(format: "%02d", rawValue) }

    public var title: String {
        switch self {
        case .identity: "Who I'm Becoming"
        case .annualGoals: "Annual Goals"
        case .ordinaryTuesday: "An Ordinary Tuesday"
        case .body, .business, .brand, .brain, .bank, .being: pillar?.displayName ?? ""
        case .fourQuarters: "Four Quarters"
        case .monthlyPages: "Monthly Pages"
        case .priceTag: "The Price Tag"
        case .monthlyBreakdown: "Monthly Breakdown"
        case .fundingStrategy: "Funding Strategy"
        case .weeklyMonthlyReviews: "Weekly & Monthly Reviews"
        case .quarterlyAnnualReviews: "Quarterly & Annual Reviews"
        }
    }

    public var subtitle: String {
        switch self {
        case .identity: "The identity statement"
        case .annualGoals: "Now, and next December"
        case .ordinaryTuesday: "The ideal day, hour by hour"
        case .body, .business, .brand, .brain, .bank, .being: "A target and a standard"
        case .fourQuarters: "Ninety days at a time"
        case .monthlyPages: "Objectives, weeks and days"
        case .priceTag: "What the life costs"
        case .monthlyBreakdown: "Line by line"
        case .fundingStrategy: "Where the money comes from"
        case .weeklyMonthlyReviews: "Look back, adjust"
        case .quarterlyAnnualReviews: "Keep what worked"
        }
    }

    /// The pillar a section belongs to, for sections 04 to 09.
    public var pillar: LifeArea? {
        switch self {
        case .body: .body
        case .business: .business
        case .brand: .brand
        case .brain: .brain
        case .bank: .bank
        case .being: .being
        default: nil
        }
    }

    public init(pillar: LifeArea) {
        self = PlannerSection(rawValue: pillar.sectionNumber) ?? .body
    }

    public var previous: PlannerSection? { PlannerSection(rawValue: rawValue - 1) }
    public var next: PlannerSection? { PlannerSection(rawValue: rawValue + 1) }

    /// What VoiceOver reads for the section's tab: "Section 04, Body".
    public var accessibilityName: String { "Section \(numberLabel), \(title)" }

    /// Part headings on the Contents page.
    public var part: String {
        switch self {
        case .identity, .annualGoals, .ordinaryTuesday: "The Vision"
        case .body, .business, .brand, .brain, .bank, .being: "Six Pillars"
        case .fourQuarters, .monthlyPages: "The Calendar"
        case .priceTag, .monthlyBreakdown, .fundingStrategy: "The Money"
        case .weeklyMonthlyReviews, .quarterlyAnnualReviews: "The Reviews"
        }
    }
}
