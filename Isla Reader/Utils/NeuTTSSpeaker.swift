import Foundation
import NeuTTS

struct ReadAloudVoice: Identifiable, Equatable, Sendable {
    let id: String
    let language: String
    let transcript: String

    static let assets = Bundle.main.resourceURL?.appendingPathComponent("ReadAloudAssets", isDirectory: true)
    static let all: [ReadAloudVoice] = {
        struct Preset: Decodable {
            let language: String
            let transcript: String
        }
        guard let url = assets?.appendingPathComponent("voices.json"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([String: Preset].self, from: data) else {
            DebugLogger.error("ReadAloud: missing voice presets")
            return []
        }
        return entries.compactMap { name, preset -> ReadAloudVoice? in
            let file = url.deletingLastPathComponent().appendingPathComponent("\(name).mtv")
            guard FileManager.default.fileExists(atPath: file.path) else { return nil }
            return ReadAloudVoice(id: name, language: preset.language, transcript: preset.transcript)
        }.sorted { $0.id < $1.id }
    }()

    static func preferred(for language: String) -> ReadAloudVoice? {
        let preferred = UserDefaults.standard.string(forKey: "reader.voice.\(language)")
        let voices = all.filter { $0.language == language }
        let defaultName = ["zh": "lin", "en": "nora", "ko": "minji"][language]
        return voices.first { $0.id == preferred } ?? voices.first { $0.id == defaultName } ?? voices.first
    }
}

/// The C runtime permits one call at a time on a model. All pointers stay on
/// this actor, and only owned PCM samples leave it for the audio player.
actor NeuTTSSpeaker {
    enum Failure: Error {
        case missingResources, openModel, openVoice, synthesis, truncated
    }

    private var model: OpaquePointer?
    private var voice: OpaquePointer?
    private var voiceID: String?

    deinit {
        if let voice { neutts_voice_close(voice) }
        if let model { neutts_model_close(model) }
    }

    private func openModel() throws -> OpaquePointer {
        if let model { return model }
        guard let assets = ReadAloudVoice.assets,
              let data = Bundle(identifier: "com.neuphonic.NeuTTS")?.path(forResource: "neutts-data", ofType: nil)
        else { throw Failure.missingResources }

        let backbone = assets.appendingPathComponent("neutts-backbone-q8_0.gguf")
        let decoder = assets.appendingPathComponent("neutts-decoder-q8_0.gguf")
        var options = neutts_options_default()
        options.telemetry = 0
        options.neural_engine = Int32(NEUTTS_NEURAL_ENGINE_OFF.rawValue)
        let status = data.withCString { directory in
            options.data_dir = directory
            return neutts_model_open(backbone.path, decoder.path, &options, &model)
        }
        guard status == NEUTTS_OK, let model else { throw Failure.openModel }
        return model
    }

    private func openVoice(_ preset: ReadAloudVoice, model: OpaquePointer) throws -> OpaquePointer {
        if voiceID == preset.id, let voice { return voice }
        if let voice { neutts_voice_close(voice) }
        voice = nil
        voiceID = nil
        guard let url = ReadAloudVoice.assets?.appendingPathComponent("\(preset.id).mtv") else {
            throw Failure.missingResources
        }
        let status = neutts_voice_open(model, url.path, preset.transcript, preset.language, &voice)
        guard status == NEUTTS_OK, let voice else { throw Failure.openVoice }
        voiceID = preset.id
        return voice
    }

    typealias Samples = AsyncThrowingStream<[Float], Error>

    nonisolated func stream(_ text: String, voice: ReadAloudVoice) -> Samples {
        Samples { continuation in
            let task = Task {
                do {
                    try await self.synthesize(text, preset: voice, continuation: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func synthesize(_ text: String, preset: ReadAloudVoice, continuation: Samples.Continuation) throws {
        try Task.checkCancellation()
        let model = try openModel()
        let voice = try openVoice(preset, model: model)
        try Task.checkCancellation()
        let input = preset.language == "zh"
            ? text.applyingTransform(StringTransform("Traditional-Simplified"), reverse: false) ?? text
            : text
        var audio: OpaquePointer?
        defer { if let audio { neutts_audio_free(audio) } }

        // The callback is synchronous. The C buffer expires on return, and
        // returning zero cancels the rest of the inference after a stop/seek.
        var output = continuation
        let status = withUnsafeMutablePointer(to: &output) { context in
            neutts_synthesize_stream(model, voice, input, preset.language, 0, { samples, count, raw in
                guard !Task.isCancelled, let raw else { return 0 }
                guard let samples, count > 0 else { return 1 }
                let sink = raw.assumingMemoryBound(to: Samples.Continuation.self).pointee
                let frames = Array(UnsafeBufferPointer(start: samples, count: count))
                if case .terminated = sink.yield(frames) { return 0 }
                return 1
            }, context, &audio)
        }
        try Task.checkCancellation()
        guard status == NEUTTS_OK else { throw Failure.synthesis }
        if let audio, neutts_audio_cut_short(audio) != 0 { throw Failure.truncated }
    }
}
