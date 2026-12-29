import Foundation
import Observation
import YearOSCore

enum AIProvider: String, CaseIterable, Identifiable {
    case anthropic, openai

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .anthropic: "Anthropic (Claude)"
        case .openai: "OpenAI"
        }
    }

    var defaultModel: String {
        switch self {
        case .anthropic: "claude-opus-5-6"
        case .openai: "gpt-5"
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .anthropic: "sk-ant-…"
        case .openai: "sk-…"
        }
    }

    var host: String {
        switch self {
        case .anthropic: "api.anthropic.com"
        case .openai: "api.openai.com"
        }
    }

    var keyHelpURL: URL {
        switch self {
        case .anthropic: URL(string: "https://platform.claude.com/settings/keys")!
        case .openai: URL(string: "https://platform.openai.com/api-keys")!
        }
    }
}

enum AIError: Error, LocalizedError, Equatable {
    case disabled
    case noKey
    case badKey
    case rateLimited
    case offline
    case refused
    case emptyReply
    case server(String)

    var errorDescription: String? {
        switch self {
        case .disabled: "AI features are turned off. Turn them on in Settings → AI."
        case .noKey: "Add an API key in Settings → AI first."
        case .badKey: "The provider didn't accept that API key. Check it in Settings → AI."
        case .rateLimited: "The provider is busy or your account hit its rate limit. Wait a minute and try again."
        case .offline: "You're offline. Everything else works without the internet; try AI again when you're connected."
        case .refused: "The model declined this request. Try rewording it, or add the items by hand."
        case .emptyReply: "The model sent an empty reply. Try again."
        case .server(let message): "The provider returned an error: \(message)"
        }
    }
}

/// Optional AI with the user's own key. Requests go straight from this Mac
/// to the chosen provider; there is no server in between. Off by default,
/// and every feature it drafts can be done by hand.
@MainActor
@Observable
final class AIService {
    var isEnabled: Bool {
        didSet { Prefs.store.set(isEnabled, forKey: Prefs.aiEnabled) }
    }
    var provider: AIProvider {
        didSet {
            Prefs.store.set(provider.rawValue, forKey: Prefs.aiProvider)
            hasKey = KeychainStore.read(account: provider.rawValue) != nil
        }
    }
    var model: String {
        didSet { Prefs.store.set(model, forKey: Prefs.aiModel) }
    }
    var disclosureAccepted: Bool {
        didSet { Prefs.store.set(disclosureAccepted, forKey: Prefs.aiDisclosureAccepted) }
    }
    private(set) var hasKey: Bool
    private(set) var isWorking = false

    init() {
        let defaults = Prefs.store
        isEnabled = defaults.bool(forKey: Prefs.aiEnabled)
        let provider = AIProvider(rawValue: defaults.string(forKey: Prefs.aiProvider) ?? "") ?? .anthropic
        self.provider = provider
        model = defaults.string(forKey: Prefs.aiModel) ?? provider.defaultModel
        disclosureAccepted = defaults.bool(forKey: Prefs.aiDisclosureAccepted)
        hasKey = KeychainStore.read(account: provider.rawValue) != nil
    }

    /// AI buttons are shown only when this is true; the kill switch hides them all.
    var isAvailable: Bool { isEnabled }

    var effectiveModel: String {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? provider.defaultModel : trimmed
    }

    func saveKey(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let ok = KeychainStore.save(trimmed, account: provider.rawValue)
        hasKey = KeychainStore.read(account: provider.rawValue) != nil
        return ok
    }

    func removeKey() {
        KeychainStore.delete(account: provider.rawValue)
        hasKey = false
    }

    /// The text that will leave the device, shown in the disclosure view.
    func disclosure(system: String, user: String) -> String {
        """
        Sent to \(provider.host) using model \(effectiveModel):

        SYSTEM
        \(system)

        USER
        \(user)
        """
    }

    func complete(system: String, user: String) async throws -> String {
        guard isEnabled else { throw AIError.disabled }
        guard let key = KeychainStore.read(account: provider.rawValue) else { throw AIError.noKey }
        isWorking = true
        defer { isWorking = false }
        let request = try makeRequest(system: system, user: user, key: key)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .timedOut,
                 .dataNotAllowed, .internationalRoamingOff:
                throw AIError.offline
            default:
                throw AIError.server(error.localizedDescription)
            }
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200..<300: break
        case 401, 403: throw AIError.badKey
        case 429, 503, 529: throw AIError.rateLimited
        default: throw AIError.server(Self.errorMessage(from: data) ?? "HTTP \(status)")
        }
        return try parseReply(data)
    }

    // MARK: Requests

    /// Families that accept `output_config.effort`.
    static func supportsEffort(_ model: String) -> Bool {
        ["claude-opus-5", "claude-sonnet-5", "claude-fable-5", "claude-mythos-5", "claude-haiku-5"].contains { model.hasPrefix($0) }
    }

    /// Families that accept server-side refusal fallbacks.
    static func supportsFallbacks(_ model: String) -> Bool {
        ["claude-opus-5", "claude-sonnet-5", "claude-fable-5", "claude-mythos-5"].contains { model.hasPrefix($0) }
    }

    private func makeRequest(system: String, user: String, key: String) throws -> URLRequest {
        let model = effectiveModel
        var request: URLRequest
        var body: [String: Any]
        switch provider {
        case .anthropic:
            request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
            request.setValue(key, forHTTPHeaderField: "x-api-key")
            request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
            body = [
                "model": model,
                "max_tokens": 16000,
                "system": system,
                "messages": [["role": "user", "content": user]]
            ]
            if Self.supportsEffort(model) {
                body["output_config"] = ["effort": "medium"]
            }
            if Self.supportsFallbacks(model) {
                request.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
                body["fallbacks"] = "default"
            }
        case .openai:
            request = URLRequest(url: URL(string: "https://api.openai.com/v1/chat/completions")!)
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            body = [
                "model": model,
                "messages": [["role": "system", "content": system], ["role": "user", "content": user]]
            ]
        }
        request.httpMethod = "POST"
        request.timeoutInterval = 300
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func parseReply(_ data: Data) throws -> String {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw AIError.emptyReply }
        let text: String
        switch provider {
        case .anthropic:
            if (json["stop_reason"] as? String) == "refusal" { throw AIError.refused }
            let blocks = json["content"] as? [[String: Any]] ?? []
            text = blocks.filter { ($0["type"] as? String) == "text" }.compactMap { $0["text"] as? String }.joined()
        case .openai:
            let choices = json["choices"] as? [[String: Any]] ?? []
            let message = choices.first?["message"] as? [String: Any]
            if (choices.first?["finish_reason"] as? String) == "content_filter" { throw AIError.refused }
            text = message?["content"] as? String ?? ""
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AIError.emptyReply }
        return trimmed
    }

    private static func errorMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let error = json["error"] as? [String: Any], let message = error["message"] as? String { return message }
        return json["message"] as? String
    }

    /// Sends a tiny request to confirm the key and model work.
    func testConnection() async -> String {
        do {
            let reply = try await complete(system: "Reply with the single word: ready", user: "Are you ready?")
            return "Connected. The model replied: “\(reply.prefix(40))”"
        } catch {
            return error.localizedDescription
        }
    }
}
