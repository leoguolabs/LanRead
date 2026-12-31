import Foundation
import NaturalLanguage

/// WebKit and NSRange both count UTF-16 code units. Keep these positions separate
/// from the normalized spelling passed to the speech engine.
struct ReadAloudBlock: Sendable {
    let text: String
    let offset: Int?
}

struct ReadAloudPassage: Equatable, Sendable {
    let text: String
    let range: NSRange?
    let language: String
}

struct ReadAloudRequest: Equatable {
    let id = UUID()
    let chapter: Int
    let selection: NSRange?
    let fromBeginning: Bool
}

enum ReadAloudText {
    /// A chapter opened while WebKit is suspended uses the EPUB's plain text.
    /// Reattach its sentences to the live page without restarting the audio.
    static func restoringRanges(of passages: [ReadAloudPassage], from blocks: [ReadAloudBlock]) -> [ReadAloudPassage] {
        var units: [UInt16] = []
        var offsets: [Int] = []
        for block in blocks {
            guard let base = block.offset else { continue }
            for (index, unit) in block.text.utf16.enumerated() {
                if let scalar = Unicode.Scalar(unit), scalar.properties.isWhitespace { continue }
                units.append(unit)
                offsets.append(base + index)
            }
        }
        let page = String(decoding: units, as: UTF16.self) as NSString
        var cursor = 0
        return passages.map { item in
            guard !Task.isCancelled, cursor < page.length else { return item }
            let text = item.text.filter { !$0.isWhitespace }
            let remaining = NSRange(location: cursor, length: page.length - cursor)
            let match = page.range(of: text, options: .literal, range: remaining)
            guard match.location != NSNotFound, match.length > 0 else { return item }
            cursor = NSMaxRange(match)
            let start = offsets[match.location]
            let range = NSRange(location: start, length: offsets[cursor - 1] + 1 - start)
            return ReadAloudPassage(text: item.text, range: range, language: item.language)
        }
    }

    static func passages(from blocks: [ReadAloudBlock], bookLanguage: String?) -> [ReadAloudPassage] {
        let tokenizer = NLTokenizer(unit: .sentence)
        let sample = blocks.lazy.map { String($0.text.prefix(400)) }.prefix(6).joined(separator: "\n")
        let fallback = languageCode(bookLanguage) ?? languageCode(Locale.preferredLanguages.first) ?? "en"
        let primary = language(in: sample, fallback: fallback)
        var result: [ReadAloudPassage] = []

        for block in blocks {
            if Task.isCancelled { return [] }
            let text = block.text
            let blockLanguage = language(in: String(text.prefix(400)), fallback: primary)
            tokenizer.string = text
            var numberStart: String.Index?
            tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { sentence, _ in
                // NLTokenizer separates the number in headings such as "1. Introduction".
                if numberStart == nil, sentence.upperBound < text.endIndex,
                   text[sentence].first?.isNumber == true {
                    let label = text[sentence].trimmingCharacters(in: .whitespacesAndNewlines)
                    if label.last == ".", label.dropLast().allSatisfy({ $0.isNumber }),
                       text[sentence.upperBound...].contains(where: { !$0.isWhitespace }) {
                        numberStart = sentence.lowerBound
                        return true
                    }
                }
                var start = numberStart ?? sentence.lowerBound
                numberStart = nil
                let end = sentence.upperBound
                while start < end {
                    let boundary = splitBoundary(in: text, start: start, end: end)
                    let part = text[start..<boundary]
                    start = boundary
                    guard let first = part.firstIndex(where: { !$0.isWhitespace }),
                          let last = part.lastIndex(where: { !$0.isWhitespace }) else { continue }
                    let original = first..<text.index(after: last)
                    let spoken = String(text[original]).replacingOccurrences(
                        of: #"\s+"#, with: " ", options: .regularExpression
                    )
                    guard spoken.rangeOfCharacter(from: .alphanumerics) != nil else { continue }
                    let range = block.offset.map { offset -> NSRange in
                        let local = NSRange(original, in: text)
                        return NSRange(location: offset + local.location, length: local.length)
                    }
                    let language = language(in: spoken, fallback: blockLanguage)
                    result.append(ReadAloudPassage(text: spoken, range: range, language: language))
                }
                return !Task.isCancelled
            }
        }
        return result
    }

    // Keep each inference well below NeuTTS's 30-second limit, including
    // paragraphs without punctuation and unusually long page-spanning words.
    private static func splitBoundary(in text: String, start: String.Index, end: String.Index) -> String.Index {
        var units = 0
        var cursor = start
        var wordBreak: String.Index?
        var clauseBreak: String.Index?
        while cursor < end {
            let character = text[cursor]
            let next = text.index(after: cursor)
            if character.isNumber {
                units += 6
            } else if character.isASCII {
                units += 1
            } else {
                units += 3
            }
            if character.isWhitespace { wordBreak = next }
            if ",;:，；：、—".contains(character) { clauseBreak = next }
            if units >= 180, next < end {
                let midpoint = text.index(start, offsetBy: text.distance(from: start, to: next) / 2)
                if let clauseBreak, clauseBreak >= midpoint { return clauseBreak }
                if let wordBreak, wordBreak >= midpoint { return wordBreak }
                return next
            }
            cursor = next
        }
        return end
    }

    private static func languageCode(_ tag: String?) -> String? {
        guard let tag, !tag.isEmpty else { return nil }
        return Locale(identifier: tag).language.languageCode?.identifier
    }

    private static func language(in text: String, fallback: String) -> String {
        // A Chinese sentence with embedded Latin names is still Chinese. Kana,
        // Hangul and Devanagari also disambiguate short headings.
        var hasHan = false
        var letters = 0
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x3040...0x30ff, 0xff66...0xff9f: return "ja"
            case 0x1100...0x11ff, 0xac00...0xd7af: return "ko"
            case 0x0900...0x097f: return "hi"
            case 0x3400...0x9fff, 0x20000...0x323af: hasHan = true
            default:
                if CharacterSet.letters.contains(scalar) { letters += 1 }
            }
        }
        if hasHan { return fallback == "ja" ? "ja" : "zh" }
        if letters == 0 { return fallback }
        let latinFallback = ["zh", "ja", "ko", "hi"].contains(fallback) ? "en" : fallback
        guard letters >= 18 else { return latinFallback }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let candidates = recognizer.languageHypotheses(withMaximum: 1)
        guard let best = candidates.first, best.value >= 0.65 else { return latinFallback }
        return languageCode(best.key.rawValue) ?? latinFallback
    }
}
