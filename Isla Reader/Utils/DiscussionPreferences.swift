import Foundation

/// The public catalog is read-only. Filtering applies equally to ranking
/// excerpts, book discussions and source citations, including cached screens.
@MainActor
final class DiscussionPreferences: ObservableObject {
    static let shared = DiscussionPreferences()

    private static let hiddenKey = "hiddenDiscussionAuthors"
    private let defaults: UserDefaults
    @Published private(set) var hidden: Set<String>

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hidden = Set(defaults.stringArray(forKey: Self.hiddenKey) ?? [])
    }

    func hide(_ author: String) {
        guard !author.isEmpty else { return }
        hidden.insert(author)
        defaults.set(hidden.sorted(), forKey: Self.hiddenKey)
    }

    func show(_ author: String) {
        hidden.remove(author)
        defaults.set(hidden.sorted(), forKey: Self.hiddenKey)
    }

    func reset() {
        hidden.removeAll()
        defaults.removeObject(forKey: Self.hiddenKey)
    }

    func visible(_ posts: [BooklistPost]) -> [BooklistPost] {
        posts.filter { post in
            guard post.id > 0, !post.author.isEmpty, !hidden.contains(post.author) else { return false }
            let value = (post.author + " " + post.content)
                .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            return !Self.blockedPhrases.contains(where: value.contains)
        }
    }

    // A first pass for threats, explicit solicitations and common abusive
    // phrases. Readers can report an item and hide any other author.
    private static let blockedPhrases = [
        "kill yourself", "go die", "i will kill you", "fuck you", "fucking idiot",
        "child porn", "pornhub", "xxx video", "send nudes", "nsfw",
        "去死吧", "我要杀了你", "色情视频", "成人视频", "裸聊",
        "我要殺了你", "色情影片", "成人影片", "色情視頻", "成人視頻",
        "死ね", "殺してやる", "アダルト動画", "죽어버려", "죽여버릴", "성인 동영상",
        "मर जा", "जान से मार दूँगा", "अश्लील वीडियो"
    ]
}
