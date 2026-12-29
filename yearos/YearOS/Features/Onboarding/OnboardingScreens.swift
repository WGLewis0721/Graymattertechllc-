import AppKit
import SwiftUI
import YearOSCore

// MARK: - Photographs

/// A photograph cropped to fill its frame around the slot's focus point.
struct PhotoPanel: View {
    var name: String
    var drifts = false
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var zoomed = false

    var body: some View {
        GeometryReader { geo in
            if let image = OnboardingPhotos.image(name) {
                let aspect = image.size.height > 0 ? image.size.width / image.size.height : 1
                let filledWidth = max(geo.size.width, geo.size.height * aspect)
                let dx = (filledWidth - geo.size.width) * (0.5 - OnboardingPhotos.focusX(name))
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .offset(x: dx)
                    .scaleEffect(zoomed ? 1.06 : 1.0)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
            } else {
                Rectangle().fill(theme.surfaceSecondary)
            }
        }
        .accessibilityHidden(true)
        .onAppear {
            // An extremely slow drift on the cover and ready photographs; still with Reduce Motion.
            guard drifts, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 40).repeatForever(autoreverses: true)) { zoomed = true }
        }
    }
}

// MARK: - Cover

/// Cream on the left fading into a stage photograph on the right, the stacked
/// serif headline, the deck, the black button and the statistics row.
struct OnboardingCover: View {
    @Binding var year: Int
    @Binding var neutralWording: Bool
    var onBegin: () -> Void
    var onExplore: () -> Void
    var onCancel: (() -> Void)?
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                theme.background
                PhotoPanel(name: "cover", drifts: true)
                    .frame(width: geo.size.width * 0.62)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .overlay(alignment: .leading) {
                        LinearGradient(colors: [theme.background, theme.background.opacity(0)],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: geo.size.width * 0.26)
                            .offset(x: geo.size.width * 0.38)
                    }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Wordmark(subtitle: "The operating system for your year")
                        .padding(.top, theme.space(4))
                    Spacer(minLength: theme.space(3))
                    VStack(alignment: .leading, spacing: theme.space(3)) {
                        EditorialHeadline(text: "\(String(year)) IS\nTHE YEAR OF\n*EXECUTION.*", role: .cover)
                            .foregroundStyle(theme.ink)
                            .lineSpacing(-6)
                            .minimumScaleFactor(0.6)
                            .accessibilityLabel("\(String(year)) is the year of execution.")
                        Text("You already know what you want. This is the system that turns knowing into doing, one ordinary day at a time.")
                            .font(theme.font(.answer))
                            .foregroundStyle(theme.inkSecondary)
                            .frame(maxWidth: 440, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Build my \(String(year)) operating system", action: onBegin)
                            .buttonStyle(EditorialButtonStyle(kind: .ink))
                            .keyboardShortcut(.defaultAction)
                            .accessibilityIdentifier("onboarding-begin")
                        StatisticsRow(items: [("20", "personalized questions"), ("16", "planning sections"), ("365", "days of direction")])
                            .padding(.top, theme.space(2))
                    }
                    Spacer(minLength: theme.space(3))
                    footer
                        .padding(.bottom, theme.space(3))
                }
                .padding(.leading, theme.space(9))
                .frame(width: geo.size.width * 0.5, alignment: .leading)
            }
        }
        .ignoresSafeArea()
    }

    private var footer: some View {
        HStack(alignment: .center, spacing: theme.space(2)) {
            Text("Everything stays on this Mac. No account, no AI required.")
                .font(theme.font(.micro))
                .foregroundStyle(theme.inkTertiary)
            Stepper(value: $year, in: 2000...2200) {
                Text("Planning \(String(year))")
                    .font(theme.font(.micro))
                    .foregroundStyle(theme.inkSecondary)
            }
            .accessibilityLabel("Year to plan: \(String(year))")
            Toggle("Neutral wording", isOn: $neutralWording)
                .toggleStyle(.checkbox)
                .font(theme.font(.micro))
                .help("Word the first question as “the person you want to become”")
            Button("Read a sample plan", action: onExplore)
                .buttonStyle(QuietButtonStyle())
                .accessibilityIdentifier("onboarding-demo")
            if let onCancel {
                Button("Cancel", action: onCancel).buttonStyle(QuietButtonStyle())
            }
        }
    }
}

// MARK: - A question

/// Photograph left (38 percent, full bleed), cream form right. Narrow
/// windows put the photograph in a band across the top.
struct QuestionScreen: View {
    var question: OnboardingQuestion
    @Binding var answers: OnboardingAnswers
    var onSave: () -> Void
    var onBack: () -> Void
    var onContinue: () -> Void
    var onDontKnow: () -> Void
    var onSkip: () -> Void

    @Environment(\.theme) private var theme
    @AppStorage(Prefs.voiceInput) private var voiceInput = true
    @State private var text = ""
    @State private var amount = ""
    @State private var dictation = SpeechDictation()
    @State private var savedVisible = false
    @State private var saveTask: Task<Void, Never>?
    @FocusState private var focused: Bool

    var body: some View {
        GeometryReader { geo in
            if geo.size.width >= 900 {
                HStack(spacing: 0) {
                    PhotoPanel(name: question.photo)
                        .frame(width: geo.size.width * 0.38)
                    form.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                VStack(spacing: 0) {
                    PhotoPanel(name: question.photo)
                        .frame(height: geo.size.height * 0.3)
                    form.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(theme.background)
        .ignoresSafeArea()
        .onAppear {
            let existing = question.key == AnswerKey.routine ? answers.routineText : answers.value(forKey: question.key)
            text = question.isMeaningful(existing) ? existing : (existing.isEmpty ? question.initialText : existing)
            if let field = question.amountField { amount = answers.value(forKey: field.key) }
            focused = true
        }
        .onDisappear { dictation.stop() }
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    QuietLabel(text: question.section, color: theme.accent)
                    Spacer()
                    Text("Question \(question.number) of \(OnboardingScript.questionCount)")
                        .font(theme.font(.micro))
                        .foregroundStyle(theme.inkSecondary)
                        .accessibilityIdentifier("question-counter")
                }
                ProgressBar(progress: Double(question.number) / Double(OnboardingScript.questionCount),
                            label: "Question \(question.number) of \(OnboardingScript.questionCount)")
                    .padding(.top, theme.space(1.5))

                EditorialHeadline(text: accented(question.prompt), role: .question)
                    .foregroundStyle(theme.ink)
                    .padding(.top, theme.space(6))
                Text(question.helper)
                    .font(theme.font(.helper))
                    .foregroundStyle(theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, theme.space(1.5))

                answerField
                    .padding(.top, theme.space(4))
                if let field = question.amountField {
                    HStack(spacing: theme.space(1)) {
                        QuietLabel(text: field.label)
                        TextField(field.label, text: $amount, prompt: Text(field.placeholder).foregroundStyle(theme.inkTertiary))
                            .textFieldStyle(.plain)
                            .font(theme.font(.body))
                            .frame(width: 140)
                            .paperUnderline(focused: false)
                            .accessibilityIdentifier("answer-\(field.key)")
                            .onChange(of: amount) {
                                answers.setValue(amount, forKey: field.key)
                                autosave()
                            }
                    }
                    .padding(.top, theme.space(2))
                }

                voiceRow.padding(.top, theme.space(2))
                buttons.padding(.top, theme.space(5))
                Text("Your answers save as you write, so you can leave and come back.")
                    .font(theme.font(.micro))
                    .foregroundStyle(theme.inkTertiary)
                    .padding(.top, theme.space(3))
            }
            .padding(.horizontal, theme.space(8))
            .padding(.vertical, theme.space(6))
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var answerField: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(question.placeholder)
                    .font(theme.font(question.answerFace == .serif ? .answerSerif : .answer))
                    .foregroundStyle(theme.inkTertiary)
                    .padding(.top, 1)
                    .padding(.leading, 5)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            TextEditor(text: $text)
                .font(theme.font(question.answerFace == .serif ? .answerSerif : .answer))
                .foregroundStyle(theme.ink)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.never)
                .focused($focused)
                .frame(minHeight: 120)
                .accessibilityLabel(question.prompt)
                .accessibilityIdentifier("answer-\(question.key)")
        }
        .paperUnderline(focused: focused)
        .onChange(of: text) {
            let value = question.isMeaningful(text) ? text : ""
            if answers.value(forKey: question.key) != value {
                answers.setValue(value, forKey: question.key)
                autosave()
            }
        }
    }

    private var voiceRow: some View {
        HStack(spacing: theme.space(2)) {
            if voiceInput {
                Button {
                    dictation.toggle(currentText: question.isMeaningful(text) ? text : question.initialText) { spoken in
                        text = spoken
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: dictation.isListening ? "stop.fill" : "mic")
                            .accessibilityHidden(true)
                        Text(dictation.isListening ? "Stop listening" : "Speak your answer")
                    }
                    .font(theme.font(.label))
                    .foregroundStyle(dictation.isListening ? theme.accent : theme.inkSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("voice-toggle")
                if case .unavailable(let reason) = dictation.state {
                    Text(reason)
                        .font(theme.font(.micro))
                        .foregroundStyle(theme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            SavedIndicator(text: "Saved", visible: savedVisible)
        }
    }

    private var buttons: some View {
        HStack(spacing: theme.space(3)) {
            Button("Continue", action: commitAndContinue)
                .buttonStyle(EditorialButtonStyle(kind: .accent))
                .keyboardShortcut(.return, modifiers: [.command])
                .accessibilityIdentifier("onboarding-continue")
            Button("Back") {
                dictation.stop()
                onSave()
                onBack()
            }
            .buttonStyle(QuietButtonStyle())
            .keyboardShortcut("[", modifiers: [.command])
            .accessibilityIdentifier("onboarding-back")
            Button("I don't know yet") {
                dictation.stop()
                onDontKnow()
            }
            .buttonStyle(QuietButtonStyle())
            Button("Skip") {
                dictation.stop()
                onSave()
                onSkip()
            }
            .buttonStyle(QuietButtonStyle())
            .accessibilityIdentifier("onboarding-skip")
        }
    }

    private func commitAndContinue() {
        dictation.stop()
        saveTask?.cancel()
        onSave()
        onContinue()
    }

    /// Saves a moment after typing pauses, then shows "Saved".
    private func autosave() {
        saveTask?.cancel()
        savedVisible = false
        saveTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            onSave()
            savedVisible = true
        }
    }

    /// Sets the date or year in the question in italic: "by *December 31, 2027*."
    private func accented(_ prompt: String) -> String {
        for phrase in ["December 31, \(yearIn(prompt))", "December \(yearIn(prompt))", "in \(yearIn(prompt))", "\(yearIn(prompt))"]
        where !yearIn(prompt).isEmpty {
            if let range = prompt.range(of: phrase) {
                return prompt.replacingCharacters(in: range, with: "*\(phrase)*")
            }
        }
        return prompt
    }

    private func yearIn(_ prompt: String) -> String {
        prompt.split(whereSeparator: { !$0.isNumber }).first { $0.count == 4 }.map(String.init) ?? ""
    }
}

// MARK: - Ready

/// A full-bleed dark stage photograph under a heavy scrim, cream stacked serif, a tan button.
struct ReadyScreen: View {
    var year: Int
    var onEnter: () -> Void
    var onReview: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack(alignment: .leading) {
            PhotoPanel(name: "ready", drifts: true)
            theme.photoOverlay
            LinearGradient(colors: [Color.clear, theme.photoOverlay], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: theme.space(3)) {
                Wordmark(subtitle: nil, onPhoto: true)
                Spacer()
                Text("YOUR \(String(year))\nOPERATING\nSYSTEM IS READY.")
                    .font(theme.font(.cover))
                    .foregroundStyle(theme.photoInk)
                    .lineSpacing(-6)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("onboarding-ready")
                Text("The vision is written down. Now it has a plan to live in.")
                    .font(theme.font(.answer))
                    .foregroundStyle(theme.photoInk.opacity(0.88))
                HStack(spacing: theme.space(3)) {
                    Button("Open my \(String(year))", action: onEnter)
                        .buttonStyle(EditorialButtonStyle(kind: .tan))
                        .keyboardShortcut(.defaultAction)
                        .accessibilityIdentifier("onboarding-enter")
                    Button("Review what was built first", action: onReview)
                        .buttonStyle(.plain)
                        .font(theme.font(.label))
                        .foregroundStyle(theme.photoInk.opacity(0.85))
                        .underline()
                        .accessibilityIdentifier("onboarding-review")
                }
                Spacer().frame(height: theme.space(6))
            }
            .padding(.horizontal, theme.space(9))
            .padding(.top, theme.space(4))
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }
}
