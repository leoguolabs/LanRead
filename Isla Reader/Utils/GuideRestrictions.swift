import Foundation

/// Only LanRead's iOS editions are restricted. The public catalog, imported
/// books and advertising exemptions have separate policies.
enum GuideRestrictions {
    // Key by work, so another language or an updated file cannot bypass the restriction.
    static let hiddenWorkIDs: Set<String> = [
        "OL21221785W", // A Philosophy of Software Design
        "OL17930368W", // Atomic Habits
        "OL64365W",    // Brave New World
        "OL893414W",   // Dune
        "OL15444205W", // Eloquent JavaScript
        "OL8059441W",  // Linear Algebra Done Right
        "OL27258W",    // Neuromancer
        "OL16310859W", // Pro Git
        "OL8167707W",  // Programming Collective Intelligence
        "OL510405W",   // Ringworld
        "OL17075811W", // Sapiens
        "OL16797804W", // Sustainable Energy – Without the Hot Air
        "OL4988033W",  // The Box
        "OL38499W",    // The Diamond Age
        "OL1966485W",  // The God Delusion
        "OL1999873W",  // The Innovator's Dilemma
        "OL16086010W", // The Lean Startup
        "OL16700318W", // The Signal and the Noise
        "OL2824012W",  // The Visual Display of Quantitative Information
        "OL76827W",    // The Wealth of Nations
        "OL15992072W"  // Thinking, Fast and Slow
    ]

    // Match existing downloads before the first frame, even if the device is
    // offline or the guide file is missing. Leave notes and progress intact.
    private static let hiddenLibraryIDs: Set<UUID> = {
        var ids = Set<UUID>()
        for workID in hiddenWorkIDs {
            for language in AppLanguage.allCases where language != .system {
                ids.insert(RecommendationCatalog.libraryID(workID: workID, language: language.rawValue))
            }
        }
        return ids
    }()

    static func isHidden(_ book: Book) -> Bool {
        book.fileFormat == PublishedReadingGuide.fileFormat && hiddenLibraryIDs.contains(book.id)
    }

    static var visibleLibraryItems: NSPredicate {
        NSPredicate(format: "book.fileFormat != %@ OR NOT (book.id IN %@)",
                    PublishedReadingGuide.fileFormat, Array(hiddenLibraryIDs) as NSArray)
    }
}
