import AVFoundation
import Combine
import MediaPlayer
import UIKit

@MainActor
final class ReadAloudPlayer: NSObject, ObservableObject {
    enum State: String {
        case idle, preparing, playing, paused
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var request: ReadAloudRequest?
    @Published private(set) var chapterIndex: Int?
    @Published private(set) var passage: ReadAloudPassage?
    @Published private(set) var voice: ReadAloudVoice?
    @Published private(set) var rate: Float = 1
    @Published private(set) var errorMessage: String?

    private var chapters: [Chapter] = []
    private var title = ""
    private var language: String?
    private var selectionOnly = false
    private var needsPageRanges = false
    private var passages: [ReadAloudPassage] = []
    private var index = 0
    private var generation = UUID()
    private var preparation: Task<Void, Never>?
    private var synthesis: Task<Void, Never>?
    private var speaker: NeuTTSSpeaker?
    private var output: SpeechOutput?
    private var nextToQueue = 0
    private var lastScheduled = -1
    private var fallbackIndex: Int?
    private var systemUtterance: AVSpeechUtterance?
    private lazy var systemSpeaker: AVSpeechSynthesizer = {
        let speaker = AVSpeechSynthesizer()
        speaker.delegate = self
        return speaker
    }()
    private var remoteTargets: [(MPRemoteCommand, Any)] = []
    private var resumeAfterInterruption = false
    private static let sessionQueue = DispatchQueue(label: "top.islareader.lanread.speech-session", qos: .default)
    private var activationID: UUID?
    private var hasAudioSession = false
    private var sessionStartedAt = Date()

    var isActive: Bool { state != .idle }
    var passagePosition: String {
        passages.isEmpty ? "" : "\(index + 1) / \(passages.count)"
    }
    var canGoBack: Bool { index > 0 }
    var canGoForward: Bool {
        guard let chapterIndex, passage != nil else { return false }
        return index + 1 < passages.count || (!selectionOnly && chapterIndex + 1 < chapters.count)
    }

    var voices: [ReadAloudVoice] {
        guard let passage else { return [] }
        return ReadAloudVoice.all.filter { $0.language == passage.language }
    }

    func start(chapters: [Chapter], chapter: Int, title: String, language: String?, selection: NSRange? = nil) {
        stop()
        guard chapters.indices.contains(chapter) else { return }
        errorMessage = nil
        self.chapters = chapters
        self.title = title
        self.language = language
        selectionOnly = selection != nil
        let savedRate = UserDefaults.standard.float(forKey: "reader.readAloud.rate")
        rate = (0.75...2).contains(savedRate) ? savedRate : 1
        sessionStartedAt = Date()
        chapterIndex = chapter
        state = .preparing
        request = ReadAloudRequest(chapter: chapter, selection: selection, fromBeginning: false)
    }

    func receive(_ blocks: [ReadAloudBlock]?, for request: ReadAloudRequest) {
        guard self.request?.id == request.id else { return }
        self.request = nil
        guard let blocks else {
            if !needsPageRanges { fail("reader.speech.failed") }
            return
        }
        let token = generation
        let language = language
        let backgroundPassages = needsPageRanges ? passages : nil
        let split = Task.detached(priority: .userInitiated) {
            if let backgroundPassages {
                return ReadAloudText.restoringRanges(of: backgroundPassages, from: blocks)
            }
            return ReadAloudText.passages(from: blocks, bookLanguage: language)
        }
        preparation = Task { [weak self] in
            let items = await withTaskCancellationHandler {
                await split.value
            } onCancel: {
                split.cancel()
            }
            guard let self, token == self.generation, !Task.isCancelled else { return }
            self.preparation = nil
            if backgroundPassages != nil {
                self.needsPageRanges = false
                self.passages = items
                self.passage = items[self.index]
                return
            }
            guard !items.isEmpty else {
                if self.selectionOnly || !self.advanceChapter() {
                    self.fail("reader.speech.empty")
                }
                return
            }
            self.passages = items
            self.needsPageRanges = items.first?.range == nil
            self.beginPassage()
            if UIApplication.shared.applicationState == .active { self.restoreReadingPosition() }
        }
    }

    func restoreReadingPosition() {
        guard needsPageRanges, let chapterIndex, request == nil, preparation == nil else { return }
        request = ReadAloudRequest(chapter: chapterIndex, selection: nil, fromBeginning: true)
    }

    func stop() {
        guard isActive else { return }
        resetQueue()
        speaker = nil
        request = nil
        passage = nil
        chapterIndex = nil
        voice = nil
        index = 0
        chapters = []
        passages = []
        needsPageRanges = false
        state = .idle
        removeRemoteControls()
        NotificationCenter.default.removeObserver(self)
        if hasAudioSession || activationID != nil {
            activationID = nil
            hasAudioSession = false
            Self.sessionQueue.async {
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
        DebugLogger.info("ReadAloud: stopped")
    }

    func togglePlayback() {
        if state == .paused { resume() } else { pause() }
    }

    func previous() {
        guard canGoBack else { return }
        seek(to: index - 1)
    }

    func next() {
        if index + 1 < passages.count {
            seek(to: index + 1)
        } else if canGoForward {
            _ = advanceChapter()
        }
    }

    func changeVoice(_ preset: ReadAloudVoice) {
        guard preset.language == passage?.language, preset != voice else { return }
        UserDefaults.standard.set(preset.id, forKey: "reader.voice.\(preset.language)")
        seek(to: index)
    }

    func setRate(_ speed: Float) {
        guard (0.75...2).contains(speed), speed != rate else { return }
        rate = speed
        UserDefaults.standard.set(speed, forKey: "reader.readAloud.rate")
        output?.pitch.rate = speed
        if systemUtterance != nil {
            seek(to: index)
        }
        updateNowPlaying()
    }

    private func pause() {
        guard isActive, state != .paused else { return }
        state = .paused
        output?.pause()
        if systemUtterance != nil { systemSpeaker.pauseSpeaking(at: .immediate) }
        updateNowPlaying()
    }

    private func resume() {
        guard state == .paused else { return }
        state = .preparing
        activateSession()
    }

    private func playWhenReady() {
        guard state != .paused else { return }
        do {
            if systemUtterance != nil {
                state = .playing
                if !systemSpeaker.continueSpeaking() { seek(to: index) }
            } else if let output, lastScheduled >= index {
                try output.play()
                state = .playing
                fillQueue()
            } else {
                state = .preparing
                fillQueue()
            }
            updateNowPlaying()
        } catch {
            fail("reader.speech.failed")
        }
    }

    private func seek(to target: Int) {
        guard passages.indices.contains(target) else { return }
        resetQueue()
        index = target
        nextToQueue = target
        beginPassage()
    }

    private func resetQueue() {
        generation = UUID()
        preparation?.cancel()
        preparation = nil
        synthesis?.cancel()
        synthesis = nil
        stopOutput()
        if systemUtterance != nil {
            systemUtterance = nil
            systemSpeaker.stopSpeaking(at: .immediate)
        }
        resumeAfterInterruption = false
        lastScheduled = -1
        nextToQueue = 0
        fallbackIndex = nil
    }

    private func stopOutput() {
        guard let previous = output else { return }
        output = nil
        // The render thread may still be finishing a buffer. No main-thread
        // code touches this engine again after handing it to the session queue.
        previous.stop(on: Self.sessionQueue)
    }

    @discardableResult
    private func advanceChapter() -> Bool {
        guard !selectionOnly, let chapter = chapterIndex, chapters.indices.contains(chapter + 1) else {
            return false
        }
        resetQueue()
        index = 0
        passages = []
        needsPageRanges = false
        passage = nil
        voice = nil
        chapterIndex = chapter + 1
        if state != .paused { state = .preparing }
        let next = ReadAloudRequest(chapter: chapter + 1, selection: nil, fromBeginning: true)
        request = next
        // A suspended WebKit process cannot answer a page query while locked.
        if UIApplication.shared.applicationState != .active {
            receive([ReadAloudBlock(text: chapters[next.chapter].content, offset: nil)], for: next)
        }
        return true
    }

    private func beginPassage() {
        let item = passages[index]
        passage = item
        voice = fallbackIndex == index ? nil : ReadAloudVoice.preferred(for: item.language)
        if state != .paused {
            state = lastScheduled >= index ? .playing : .preparing
            fillQueue()
        }
        updateNowPlaying()
    }

    // At most the current sentence and its successor can be buffered. The
    // cursor follows the output device's playback callback, never inference.
    private func fillQueue() {
        guard isActive, state != .paused, synthesis == nil, systemUtterance == nil,
              nextToQueue <= index + 1, passages.indices.contains(nextToQueue) else { return }
        guard hasAudioSession, activationID == nil else {
            activateSession()
            return
        }
        let target = nextToQueue
        let item = passages[target]
        guard fallbackIndex != target, let preset = ReadAloudVoice.preferred(for: item.language) else {
            if target == index { speakWithSystem(item) }
            return
        }

        let engine = speaker ?? NeuTTSSpeaker()
        speaker = engine
        let token = generation
        synthesis = Task { [weak self] in
            do {
                var last: [Float]?
                for try await samples in engine.stream(item.text, voice: preset) {
                    guard let self, self.generation == token, !Task.isCancelled else { return }
                    if let last { try self.schedule(last, at: target, final: false) }
                    last = samples
                }
                guard let self, self.generation == token, !Task.isCancelled else { return }
                guard let last else { throw NeuTTSSpeaker.Failure.synthesis }
                try self.schedule(last, at: target, final: true)
                self.synthesis = nil
                self.nextToQueue = target + 1
                self.fillQueue()
            } catch {
                guard let self, self.generation == token, !Task.isCancelled else { return }
                self.synthesis = nil
                DebugLogger.warning("ReadAloud: unable to render passage \(target), \(error)")
                if error is NeuTTSSpeaker.Failure {
                    self.fallbackIndex = target
                    if target == self.index { self.speakWithSystem(item) }
                } else {
                    self.fail("reader.speech.failed")
                }
            }
        }
    }

    private func schedule(_ samples: [Float], at target: Int, final: Bool) throws {
        if output == nil {
            output = try SpeechOutput(rate: rate)
        }
        guard let output else { return }
        let token = generation
        let completion: AVAudioPlayerNodeCompletionHandler? = final ? { [weak self] _ in
            Task { @MainActor in
                guard let self, self.generation == token else { return }
                self.finished(target)
            }
        } : nil
        try output.enqueue(samples, completion: completion)
        lastScheduled = target
        guard state != .paused, activationID == nil else { return }
        if !output.player.isPlaying { try output.play() }
        if state == .preparing, index == target {
            state = .playing
            let elapsed = Int(Date().timeIntervalSince(sessionStartedAt) * 1000)
            DebugLogger.info("ReadAloud: NeuTTS playing, first buffer at \(elapsed) ms, frames=\(samples.count)")
            updateNowPlaying()
        }
    }

    private func speakWithSystem(_ item: ReadAloudPassage) {
        guard state != .paused, activationID == nil else { return }
        stopOutput()
        lastScheduled = -1
        voice = nil
        let tag = ["ja": "ja-JP", "hi": "hi-IN", "zh": "zh-CN"][item.language] ?? item.language
        guard let selected = AVSpeechSynthesisVoice(language: tag) else {
            fail("reader.speech.no_voice")
            return
        }
        let utterance = AVSpeechUtterance(string: item.text)
        utterance.voice = selected
        utterance.rate = min(AVSpeechUtteranceMaximumSpeechRate, AVSpeechUtteranceDefaultSpeechRate * rate)
        systemUtterance = utterance
        nextToQueue = index + 1
        systemSpeaker.speak(utterance)
        state = .playing
        updateNowPlaying()
    }

    private func finished(_ target: Int) {
        guard index == target, isActive else { return }
        if index + 1 < passages.count {
            index += 1
            beginPassage()
        } else if !advanceChapter() {
            stop()
        }
    }

    private func fail(_ key: String) {
        stop()
        errorMessage = NSLocalizedString(key, comment: "")
    }
}

// MARK: - Audio session and lock screen

extension ReadAloudPlayer {
    // Route negotiation can block. Serialize it with deactivation so a quick
    // stop followed by a new selection cannot deactivate the new session.
    private func activateSession() {
        guard activationID == nil else { return }
        let id = UUID()
        activationID = id
        Self.sessionQueue.async { [weak self] in
            let result = Result {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio)
                try session.setActive(true)
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.activationID == id else { return }
                self.activationID = nil
                if case .failure(let error) = result {
                    DebugLogger.warning("ReadAloud: audio session activation failed: \(error)")
                    self.fail("reader.speech.failed")
                    return
                }
                if !self.hasAudioSession {
                    self.hasAudioSession = true
                    self.installRemoteControls()
                    let center = NotificationCenter.default
                    let session = AVAudioSession.sharedInstance()
                    center.addObserver(self, selector: #selector(self.interrupted), name: AVAudioSession.interruptionNotification, object: session)
                    center.addObserver(self, selector: #selector(self.routeChanged), name: AVAudioSession.routeChangeNotification, object: session)
                }
                self.playWhenReady()
            }
        }
    }

    @objc nonisolated private func interrupted(_ note: Notification) {
        guard let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt else { return }
        let options = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
        Task { @MainActor [weak self] in
            guard let self, self.hasAudioSession else { return }
            if type == AVAudioSession.InterruptionType.began.rawValue {
                self.resumeAfterInterruption = self.state == .playing || self.state == .preparing
                self.pause()
            } else {
                if self.resumeAfterInterruption, AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume) {
                    self.resume()
                }
                self.resumeAfterInterruption = false
            }
        }
    }

    @objc nonisolated private func routeChanged(_ note: Notification) {
        guard let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue else { return }
        Task { @MainActor [weak self] in
            self?.resumeAfterInterruption = false
            self?.pause()
        }
    }

    private func installRemoteControls() {
        let center = MPRemoteCommandCenter.shared()
        func handle(_ command: MPRemoteCommand, _ action: @escaping @MainActor (ReadAloudPlayer) -> Void) {
            let target = command.addTarget { [weak self] _ in
                Task { @MainActor in
                    if let self { action(self) }
                }
                return .success
            }
            remoteTargets.append((command, target))
        }
        handle(center.playCommand) { $0.resume() }
        handle(center.pauseCommand) { $0.pause() }
        handle(center.togglePlayPauseCommand) { $0.togglePlayback() }
        handle(center.stopCommand) { $0.stop() }
        handle(center.previousTrackCommand) { $0.previous() }
        handle(center.nextTrackCommand) { $0.next() }
    }

    private func updateNowPlaying() {
        guard hasAudioSession, let chapterIndex else { return }
        let center = MPRemoteCommandCenter.shared()
        center.previousTrackCommand.isEnabled = canGoBack
        center.nextTrackCommand.isEnabled = canGoForward
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: chapters[chapterIndex].title,
            MPMediaItemPropertyAlbumTitle: title,
            MPNowPlayingInfoPropertyPlaybackRate: state == .playing ? rate : 0
        ]
    }

    private func removeRemoteControls() {
        guard !remoteTargets.isEmpty else { return }
        for (command, target) in remoteTargets {
            command.removeTarget(target)
            command.isEnabled = true
        }
        remoteTargets = []
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }
}

extension ReadAloudPlayer: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, let current = self.systemUtterance, ObjectIdentifier(current) == id else { return }
            self.systemUtterance = nil
            self.finished(self.index)
        }
    }
}

private final class SpeechOutput {
    let player = AVAudioPlayerNode()
    let pitch = AVAudioUnitTimePitch()
    private let engine = AVAudioEngine()
    private let format: AVAudioFormat

    init(rate: Float) throws {
        guard let pcm = AVAudioFormat(standardFormatWithSampleRate: 24_000, channels: 1) else {
            throw CocoaError(.coderInvalidValue)
        }
        format = pcm
        engine.attach(player)
        engine.attach(pitch)
        engine.connect(player, to: pitch, format: pcm)
        engine.connect(pitch, to: engine.mainMixerNode, format: pcm)
        pitch.rate = rate
    }

    func enqueue(_ samples: [Float], completion: AVAudioPlayerNodeCompletionHandler?) throws {
        let count = AVAudioFrameCount(samples.count)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let channel = buffer.floatChannelData?[0] else { throw CocoaError(.coderInvalidValue) }
        buffer.frameLength = count
        samples.withUnsafeBufferPointer { source in
            if let base = source.baseAddress { channel.update(from: base, count: samples.count) }
        }
        player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack, completionHandler: completion)
    }

    func play() throws {
        if !engine.isRunning { try engine.start() }
        player.play()
    }

    func pause() {
        player.pause()
        engine.pause()
    }

    func stop(on queue: DispatchQueue) {
        queue.async { [player, engine] in
            player.stop()
            engine.stop()
        }
    }
}
