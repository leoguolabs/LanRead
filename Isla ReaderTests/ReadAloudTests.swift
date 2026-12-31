import Foundation
import Testing
@testable import LanRead

struct ReadAloudTests {
    @Test
    func preservesUTF16OffsetsWhenSkippingSpacesAndNormalizingSpeech() throws {
        let source = "  📖 閱讀   LanRead。  This is the next sentence in English. "
        let block = ReadAloudBlock(text: source, offset: 47)
        let passages = ReadAloudText.passages(from: [block], bookLanguage: "zh-Hant")
        #expect(passages.map(\.language) == ["zh", "en"])
        #expect(passages.first?.text == "📖 閱讀 LanRead。")
        let original = source as NSString
        for passage in passages {
            let position = try #require(passage.range)
            let range = NSRange(location: position.location - 47, length: position.length)
            let text = original.substring(with: range)
            #expect(text.replacingOccurrences(of: "   ", with: " ") == passage.text)
        }
    }

    @Test
    func speaksTheListNumberWithItsTitle() {
        let heading = ReadAloudBlock(text: "1. 欢迎来到 LanRead", offset: 23)
        let sentences = ReadAloudText.passages(from: [heading], bookLanguage: "zh")
        #expect(sentences.map(\.text) == [heading.text])
        #expect(sentences.first?.range == NSRange(location: 23, length: heading.text.utf16.count))
    }

    @Test
    func splitsUnpunctuatedTextWithoutLosingCharactersOrSelectionBounds() throws {
        let text = String(repeating: "小島上有一座燈塔", count: 55)
        let blocks = [ReadAloudBlock(text: "… ", offset: 0), ReadAloudBlock(text: text, offset: 60)]
        let passages = ReadAloudText.passages(from: blocks, bookLanguage: "en")
        #expect(passages.count > 1)
        #expect(passages.allSatisfy { $0.language == "zh" && $0.text.count <= 60 })
        #expect(passages.map(\.text).joined() == text)
        #expect(passages.first?.range?.location == 60)
        let last = try #require(passages.last?.range)
        #expect(NSMaxRange(last) == 60 + text.utf16.count)
    }

    @Test
    func restoresRepeatedSentencesAfterBackgroundChapterChange() {
        let text = "📖 睡前故事。晚安。晚安。"
        let spoken = ReadAloudText.passages(from: [.init(text: text, offset: nil)], bookLanguage: "zh")
        let blocks = [
            ReadAloudBlock(text: "📖睡前 故事。", offset: 20),
            ReadAloudBlock(text: "晚安。", offset: 60),
            ReadAloudBlock(text: "晚安。", offset: 84)
        ]
        let mapped = ReadAloudText.restoringRanges(of: spoken, from: blocks)
        #expect(mapped.compactMap { $0.range?.location } == [20, 60, 84])
        #expect(mapped.first?.range?.length == 8)
        #expect(mapped.map(\.text) == spoken.map(\.text))
    }

    @Test
    func usesNativeOrSystemVoicesByScript() {
        let blocks = ["今日も晴れです。", "안녕하세요.", "नमस्ते।", "   "].map { ReadAloudBlock(text: $0, offset: nil) }
        let passages = ReadAloudText.passages(from: blocks, bookLanguage: "en")
        #expect(passages.map(\.language) == ["ja", "ko", "hi"])
        #expect(passages.allSatisfy { $0.range == nil })
        #expect(ReadAloudVoice.preferred(for: "ja") == nil)
        #expect(ReadAloudVoice.preferred(for: "hi") == nil)
        #expect(ReadAloudVoice.preferred(for: "ko") != nil)
    }

    @Test
    func bundledEngineStreamsNonSilentAudioForEveryVoice() async throws {
        let speaker = NeuTTSSpeaker()
        let examples = [
            "zh": "窗外的雨剛停，書店門口的小貓伸了個懶腰。",
            "en": "The rain had stopped. A cat stretched in the doorway of the bookshop.",
            "ko": "책을 읽는 시간입니다.", "fr": "La lecture commence.",
            "de": "Wir lesen ein Buch.", "es": "Vamos a leer un libro.",
            "pt": "Vamos ler um livro.", "it": "Leggiamo un libro."
        ]
        #expect(ReadAloudVoice.all.count == 18)
        #expect(Set(ReadAloudVoice.all.map(\.language)) == Set(examples.keys))
        for preset in ReadAloudVoice.all {
            let text = try #require(examples[preset.language])
            var count = 0
            var peak: Float = 0
            var audio = Data()
            for try await samples in speaker.stream(text, voice: preset) {
                let allFinite = samples.allSatisfy(\.isFinite)
                #expect(allFinite)
                count += samples.count
                samples.withUnsafeBytes { audio.append(contentsOf: $0) }
                for sample in samples { peak = max(peak, abs(sample)) }
            }
            #expect(count > 4_800, "Too few samples from \(preset.id)")
            #expect(peak > 0.005, "Silent output from \(preset.id)")
            #if compiler(>=6.2)
            // Keep only the fixed test sentences for listening checks in the test result bundle.
            Attachment.record(audio, named: "\(preset.id)-24000-mono-f32le.pcm")
            #endif
        }
    }
}
