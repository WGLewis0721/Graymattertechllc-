import SwiftUI
import YearOSCore

/// A request about to be sent to the user's AI provider.
struct AIRequest: Identifiable {
    let id = UUID()
    var title: String
    var system: String
    var user: String
}

/// Shows exactly what will leave the Mac before the first AI request.
struct AIDisclosureSheet: View {
    var request: AIRequest
    var onSend: () -> Void
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.theme) private var theme
    @State private var dontAskAgain = false

    var body: some View {
        VStack(alignment: .leading, spacing: theme.space(2)) {
            SectionHeading(eyebrow: "Before anything is sent", title: request.title,
                           subtitle: "This sends the text below from this Mac directly to \(environment.ai.provider.host) with your own API key. Nothing else leaves your Mac: no other plan data, no files, no analytics. Your key stays in the macOS Keychain. The reply comes back as a draft for you to edit; nothing is saved until you accept it.")
            ScrollView {
                Text(environment.ai.disclosure(system: request.system, user: request.user))
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(theme.space(1.5))
            }
            .frame(minHeight: 220, maxHeight: 340)
            .background(RoundedRectangle(cornerRadius: 8).fill(theme.surfaceSecondary))
            Toggle("Don't show this before every request (you can still view prompts in each preview)", isOn: $dontAskAgain)
                .toggleStyle(.checkbox)
            HStack {
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Send to \(environment.ai.provider.displayName)") {
                    if dontAskAgain { environment.ai.disclosureAccepted = true }
                    onSend()
                    dismiss()
                }
                .buttonStyle(AccentButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(theme.space(3))
        .frame(width: 620)
    }
}

/// The small "Draft with AI" control shown beside manual tools. Hidden
/// entirely when AI is turned off.
struct AIButton: View {
    var title: String
    var isWorking: Bool
    var action: () -> Void
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        if environment.ai.isAvailable {
            Button(action: action) {
                if isWorking {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Drafting…")
                    }
                } else {
                    Label(title, systemImage: "sparkles")
                }
            }
            .buttonStyle(QuietButtonStyle())
            .disabled(isWorking)
            .help(environment.ai.hasKey ? "Uses \(environment.ai.provider.displayName) with your key. You review everything before it's saved." : "Add an API key in Settings → AI")
        }
    }
}

/// Runs an AI request after the disclosure (when needed) and reports the result.
@MainActor
@Observable
final class AIRunner {
    var pending: AIRequest?
    var isWorking = false
    var error: String?

    func start(_ request: AIRequest, ai: AIService, onReply: @escaping (String) throws -> Void) {
        error = nil
        if ai.disclosureAccepted {
            send(request, ai: ai, onReply: onReply)
        } else {
            pending = request
            pendingHandler = onReply
        }
    }

    @ObservationIgnored private var pendingHandler: ((String) throws -> Void)?

    func confirm(_ request: AIRequest, ai: AIService) {
        guard let handler = pendingHandler else { return }
        pendingHandler = nil
        pending = nil
        send(request, ai: ai, onReply: handler)
    }

    private func send(_ request: AIRequest, ai: AIService, onReply: @escaping (String) throws -> Void) {
        isWorking = true
        Task { @MainActor in
            defer { isWorking = false }
            do {
                let reply = try await ai.complete(system: request.system, user: request.user)
                try onReply(reply)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

extension View {
    /// Presents the disclosure sheet for an `AIRunner` and shows its errors.
    func aiRunner(_ runner: AIRunner, ai: AIService) -> some View {
        modifier(AIRunnerModifier(runner: runner, ai: ai))
    }
}

private struct AIRunnerModifier: ViewModifier {
    @Bindable var runner: AIRunner
    var ai: AIService

    func body(content: Content) -> some View {
        content
            .sheet(item: $runner.pending) { request in
                AIDisclosureSheet(request: request) { runner.confirm(request, ai: ai) }
            }
            .alert("AI couldn't finish", isPresented: Binding(
                get: { runner.error != nil },
                set: { if !$0 { runner.error = nil } }
            )) {
                Button("OK", role: .cancel) { runner.error = nil }
            } message: {
                Text((runner.error ?? "") + "\n\nYou can always add these items by hand.")
            }
    }
}
