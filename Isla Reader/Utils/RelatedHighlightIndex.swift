import CoreData
import Foundation
import NaturalLanguage

/// An in-memory index for one reading session. No text or terms leave the device.
struct RelatedHighlightIndex: Sendable {
    struct Match: Identifiable, Sendable {
        let passage: ReadingPassage
        let terms: [String]
        var id: ReadingPassage.ID { passage.id }
    }

    private let passages: [ReadingPassage]
    private var postings: [String: [Int]] = [:]
    var isEmpty: Bool { postings.isEmpty }

    init(passages: [ReadingPassage]) {
        self.passages = passages
        let tokenizer = NLTokenizer(unit: .word)
        for (index, passage) in passages.enumerated() {
            var terms = Set(Self.keywords(in: passage.quote, tokenizer: tokenizer))
            // Notes can contain incidental words such as the color of a bookmark.
            // A note-only match needs a distinctive term to surface while reading.
            if let note = passage.note {
                terms.formUnion(Self.keywords(in: note, tokenizer: tokenizer).filter(Self.isDistinctive))
            }
            for term in terms {
                postings[term, default: []].append(index)
            }
        }
    }

    static func load(excluding book: NSManagedObjectID, language: AppLanguage,
                     coordinator: NSPersistentStoreCoordinator) async throws -> Self {
        let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator
        let passages = try await context.perform {
            let request = Highlight.fetchRequest()
            request.predicate = NSPredicate(format: "book != %@ AND book.libraryItem != nil", book)
            request.sortDescriptors = [NSSortDescriptor(keyPath: \Highlight.createdAt, ascending: false)]
            request.fetchBatchSize = 60
            return try context.fetch(request).compactMap { highlight -> ReadingPassage? in
                guard !GuideRestrictions.isHidden(highlight.book), !highlight.selectedText.isEmpty else { return nil }
                return ReadingPassage(highlight, language: language)
            }
        }
        try Task.checkCancellation()
        return Self(passages: passages)
    }

    nonisolated func matches(for text: String) async -> [Match] {
        guard !isEmpty else { return [] }
        let frequencies = Self.keywords(in: text).reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        var scores: [Int: Double] = [:]
        var shared: [Int: [String]] = [:]
        for (term, frequency) in frequencies {
            guard let hits = postings[term] else { continue }
            // Ignore vocabulary common to the collection, including recurring running headers.
            if passages.count >= 10 && hits.count * 3 > passages.count { continue }
            let rarity = log(1 + Double(passages.count) / Double(hits.count))
            let weight = Self.isDistinctive(term) ? 2.0 : 1.0
            for hit in hits {
                scores[hit, default: 0] += rarity * weight * (frequency > 1 ? 1.3 : 1)
                shared[hit, default: []].append(term)
            }
        }
        let ranked = scores.keys.sorted { lhs, rhs in
            let left = scores[lhs, default: 0]
            let right = scores[rhs, default: 0]
            return left == right ? lhs < rhs : left > right
        }
        var matches: [Match] = []
        var quotes = Set<String>()
        for index in ranked {
            guard let terms = shared[index], let first = terms.first,
                  terms.count >= 2 || Self.isDistinctive(first) || frequencies[first, default: 0] > 1,
                  quotes.insert(passages[index].quote).inserted else { continue }
            let strongest = terms.sorted {
                $0.count == $1.count ? $0 < $1 : $0.count > $1.count
            }
            matches.append(Match(passage: passages[index], terms: Array(strongest.prefix(3))))
            if matches.count == 3 { break }
        }
        return matches
    }

    /// A single short common word is too weak a reason to interrupt a page.
    private static func isDistinctive(_ term: String) -> Bool {
        term.count >= (isCompactScript(term) ? 3 : 8)
    }

    private static func isCompactScript(_ term: String) -> Bool {
        guard let first = term.unicodeScalars.first else { return false }
        switch first.value {
        case 0x3040...0x30ff, 0x3400...0x9fff, 0xac00...0xd7af: return true
        default: return false
        }
    }

    private static let stopWords: Set<String> = [
        "about", "after", "again", "also", "another", "before", "because", "being", "between", "book",
        "chapter", "could", "different", "every", "first", "from", "have", "into", "just", "little",
        "more", "most", "much", "never", "only", "other", "over", "people", "read", "reading", "same",
        "should", "some", "something", "such", "than", "that", "their", "them", "then", "there", "these",
        "they", "this", "those", "through", "time", "very", "were", "what", "when", "where", "which",
        "will", "with", "without", "would", "your",
        "一个", "一個", "一些", "他们", "他們", "但是", "什么", "什麼", "因为", "因為", "所以", "可以",
        "如果", "已经", "已經", "我们", "我們", "自己", "这个", "這個", "这样", "這樣", "那个", "那個",
        "就是", "没有", "沒有", "而且", "需要", "还是", "還是", "时候", "時候", "知道", "现在", "現在",
        "不会", "不會", "不是", "开始", "開始", "章节", "章節", "阅读", "閱讀", "书中", "書中", "可能", "沿着", "沿著",
        "これ", "それ", "こと", "もの", "ため", "いる", "ある", "する", "です", "ます", "から", "という",
        "있는", "하는", "하고", "대한", "그리고", "그것", "하지만", "않는", "있다", "않았다",
        "लेकिन", "क्योंकि", "उन्होंने", "उनके", "अपने", "नहीं", "करता"
    ]

    private static func keywords(in text: String, tokenizer: NLTokenizer = NLTokenizer(unit: .word)) -> [String] {
        tokenizer.string = text
        var result: [String] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, attributes in
            if !attributes.contains(.numeric), !attributes.contains(.symbolic) {
                let word = text[range].lowercased()
                if word.count >= (isCompactScript(word) ? 2 : 4), !stopWords.contains(word) {
                    result.append(word)
                }
            }
            return true
        }
        return result
    }
}
