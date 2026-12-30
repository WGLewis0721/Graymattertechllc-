import Foundation

public enum BudgetCategory: String, CaseIterable, Codable, Sendable, Identifiable {
    case housing, transport, food, health, business, education, travel, giving, savings, debt, lifestyle, other

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .housing: "Housing"
        case .transport: "Transport"
        case .food: "Food"
        case .health: "Health & wellness"
        case .business: "Business"
        case .education: "Education"
        case .travel: "Travel"
        case .giving: "Giving"
        case .savings: "Savings & investing"
        case .debt: "Debt payoff"
        case .lifestyle: "Lifestyle"
        case .other: "Other"
        }
    }

    public var symbol: String {
        switch self {
        case .housing: "house.fill"
        case .transport: "car.fill"
        case .food: "fork.knife"
        case .health: "heart.fill"
        case .business: "briefcase.fill"
        case .education: "book.fill"
        case .travel: "airplane"
        case .giving: "gift.fill"
        case .savings: "chart.line.uptrend.xyaxis"
        case .debt: "creditcard.fill"
        case .lifestyle: "bag.fill"
        case .other: "square.grid.2x2.fill"
        }
    }

    public init(loose value: String) {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let exact = BudgetCategory(rawValue: key) {
            self = exact
            return
        }
        switch key {
        case "home", "rent", "mortgage": self = .housing
        case "car", "transportation", "auto": self = .transport
        case "groceries", "dining", "restaurants": self = .food
        case "wellness", "fitness", "beauty", "self-care", "selfcare": self = .health
        case "work", "brand": self = .business
        case "learning", "courses", "coaching": self = .education
        case "trips", "vacation": self = .travel
        case "charity", "tithe", "donations": self = .giving
        case "investing", "investments", "saving", "emergency fund": self = .savings
        case "loans", "credit", "credit card": self = .debt
        case "fun", "shopping", "wardrobe", "entertainment": self = .lifestyle
        default: self = .other
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = BudgetCategory(loose: try container.decode(String.self))
    }
}

public enum BudgetKind: String, CaseIterable, Codable, Sendable {
    case income, expense, savingsGoal, debtPayoff

    public var displayName: String {
        switch self {
        case .income: "Income"
        case .expense: "Expense"
        case .savingsGoal: "Savings goal"
        case .debtPayoff: "Debt payoff"
        }
    }

    /// Money leaving the household: everything but income.
    public var isOutflow: Bool { self != .income }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw.lowercased().replacingOccurrences(of: " ", with: "") {
        case "income": self = .income
        case "savings", "savingsgoal", "saving": self = .savingsGoal
        case "debt", "debtpayoff": self = .debtPayoff
        default: self = .expense
        }
    }
}

public enum FundingKind: String, CaseIterable, Codable, Sendable {
    case salary, businessRevenue, freelance, product, investment, other

    public var displayName: String {
        switch self {
        case .salary: "Salary"
        case .businessRevenue: "Business revenue"
        case .freelance: "Freelance"
        case .product: "Product sales"
        case .investment: "Investments"
        case .other: "Other"
        }
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        self = FundingKind(rawValue: raw) ?? {
            switch raw.lowercased() {
            case "job", "wages", "paycheck": return .salary
            case "business", "revenue", "businessrevenue": return .businessRevenue
            case "contract", "consulting", "side hustle": return .freelance
            case "products", "sales", "digital products": return .product
            case "dividends", "investing", "investments": return .investment
            default: return .other
            }
        }()
    }
}
