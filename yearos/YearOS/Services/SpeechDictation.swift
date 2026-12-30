@preconcurrency import AVFoundation
import Foundation
import Observation
@preconcurrency import Speech
import YearOSCore

/// "Speak your answer": live transcription into an answer field with the
/// Speech framework. Recognition runs on this Mac only; if on-device
/// recognition isn't available for the language, voice input stays off
/// rather than sending audio anywhere.
@MainActor
@Observable
final class SpeechDictation {
    enum State: Equatable {
        case idle
        case starting
        case listening
        case unavailable(String)
    }

    private(set) var state: State = .idle
    var isListening: Bool { state == .listening || state == .starting }

    @ObservationIgnored private var engine: AVAudioEngine?
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?
    @ObservationIgnored private var onText: ((String) -> Void)?
    @ObservationIgnored private var prefix = ""

    /// Starts listening, or stops if already listening. Each partial result
    /// replaces what was dictated so far, after the text that was already there.
    func toggle(currentText: String, onText: @escaping (String) -> Void) {
        if isListening {
            stop()
        } else {
            self.onText = onText
            let trimmedEnd = currentText.last.map { $0 == " " || $0 == "\n" } ?? true
            prefix = trimmedEnd ? currentText : currentText + " "
            state = .starting
            Task { await begin() }
        }
    }

    func stop() {
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        engine = nil
        request = nil
        task = nil
        if isListening { state = .idle }
    }

    private func begin() async {
        guard await Self.speechAuthorized() else {
            state = .unavailable("Speech recognition is turned off for \(Brand.appName) in System Settings → Privacy & Security.")
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .audio) else {
            state = .unavailable("Microphone access is turned off for \(Brand.appName) in System Settings → Privacy & Security.")
            return
        }
        guard let recognizer = SFSpeechRecognizer(locale: Locale.current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.isAvailable else {
            state = .unavailable("Dictation isn't available right now.")
            return
        }
        guard recognizer.supportsOnDeviceRecognition else {
            state = .unavailable("On-device dictation isn't available for your language, so voice input stays off to keep your words on this Mac.")
            return
        }
        guard state == .starting else { return }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = true
        let engine = AVAudioEngine()
        let input = engine.inputNode
        input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0),
                         block: Self.tapBlock(appendingTo: request))
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            state = .unavailable("The microphone couldn't start: \(error.localizedDescription)")
            return
        }
        self.engine = engine
        self.request = request
        task = recognizer.recognitionTask(with: request, resultHandler: Self.resultHandler { [weak self] text, finished in
            Task { @MainActor in
                guard let self else { return }
                if let text, let onText = self.onText { onText(self.prefix + text) }
                if finished { self.stop() }
            }
        })
        state = .listening
    }

    // Built outside the main actor: the audio tap and the recognizer call
    // these on their own threads.

    nonisolated private static func tapBlock(appendingTo request: SFSpeechAudioBufferRecognitionRequest) -> AVAudioNodeTapBlock {
        { buffer, _ in request.append(buffer) }
    }

    nonisolated private static func resultHandler(
        _ update: @escaping @Sendable (String?, Bool) -> Void
    ) -> (SFSpeechRecognitionResult?, (any Error)?) -> Void {
        { result, error in
            update(result?.bestTranscription.formattedString, (result?.isFinal ?? false) || error != nil)
        }
    }

    nonisolated private static func speechAuthorized() async -> Bool {
        let status = SFSpeechRecognizer.authorizationStatus()
        if status == .authorized { return true }
        if status == .denied || status == .restricted { return false }
        return await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { granted in
                continuation.resume(returning: granted == .authorized)
            }
        }
    }
}
