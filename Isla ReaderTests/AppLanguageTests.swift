//
//  AppLanguageTests.swift
//  LanReadTests
//

import Foundation
import Testing
@testable import LanRead

struct AppLanguageTests {
    @Test
    func systemLanguageFollowsResolvedBundleLocalization() {
        let resolved = AppLanguage.system.resolved(
            preferredLocalizations: ["en"],
            localeIdentifier: "zh_CN"
        )

        #expect(resolved == .en)
        #expect(
            AppLanguage.system.aiOutputLanguageName(
                preferredLocalizations: ["en"],
                localeIdentifier: "zh_CN"
            ) == "English"
        )
    }

    @Test
    func systemLanguageFallsBackToLocaleWhenBundleLocalizationIsUnavailable() {
        let resolved = AppLanguage.system.resolved(
            preferredLocalizations: ["Base"],
            localeIdentifier: "ko_KR"
        )

        #expect(resolved == .ko)
        #expect(
            AppLanguage.system.aiOutputLanguageName(
                preferredLocalizations: ["Base"],
                localeIdentifier: "ko_KR"
            ) == "Korean"
        )
    }

    @Test
    func traditionalChineseUsesItsOwnScriptResourcesAndCache() {
        let language = AppLanguage.zhHant
        #expect(language.displayName == "繁體中文")
        #expect(language.aiOutputLanguageName().contains("Traditional Chinese"))
        #expect(language.cacheIdentifier() != AppLanguage.zhHans.cacheIdentifier())
        #expect(language.privacyPolicyURL.path == "/zh-hant/privacy")
        for identifier in ["zh-Hant", "zh_TW", "zh-HK", "zh-MO", "zh-Hant-CN"] {
            #expect(AppLanguage.system.resolved(preferredLocalizations: [identifier]) == language)
            #expect(AppLanguage.system.resolved(preferredLocalizations: ["Base"], localeIdentifier: identifier) == language)
        }
        for identifier in ["zh", "zh-CN", "zh-SG", "zh-Hans-TW"] {
            #expect(AppLanguage.system.resolved(preferredLocalizations: [identifier]) == .zhHans)
        }
        #expect(LocalizationHelper.localizedString("tab.library", language: language) == "書架")
        #expect(LocalizationHelper.localizedString("ai.summary.book.prompt.language", language: language).contains("繁體中文"))
    }

    @Test
    func hindiWorksAsAnExplicitAndSystemLanguage() {
        let language = AppLanguage.hi
        #expect(language.displayName == "हिन्दी")
        #expect(language.locale.language.languageCode?.identifier == "hi")
        #expect(language.aiOutputLanguageName() == "Hindi")
        #expect(language.cacheIdentifier() == "hi")
        #expect(language.privacyPolicyURL.path == "/hi/privacy")
        #expect(AppLanguage.system.resolved(preferredLocalizations: ["hi"], localeIdentifier: "en_US") == .hi)
        #expect(AppLanguage.system.resolved(preferredLocalizations: ["Base"], localeIdentifier: "hi_IN") == .hi)

        let bundleURL = Bundle.main.url(forResource: "hi", withExtension: "lproj")
        let bundle = bundleURL.flatMap(Bundle.init(url:))
        #expect(bundle?.localizedString(forKey: "tab.library", value: nil, table: nil) == "लाइब्रेरी")
        #expect(bundle?.localizedString(forKey: "ai.summary.book.prompt.language", value: nil, table: nil) == "कृपया हिन्दी में जवाब दें।")
    }

    @Test @MainActor
    func hindiGuideUsesHindiPromptAndRejectsEnglishCache() throws {
        let persistence = PersistenceController(inMemory: true)
        let book = Book(context: persistence.container.viewContext)
        book.id = UUID()
        book.title = "LanRead"
        book.aiSummary = "An earlier English guide"
        book.aiSummaryGeneratedAt = Date()
        let cache = AISummaryService.SavedGuideDetails(keyPoints: ["A point"], language: "en")
        book.aiKeyPoints = String(decoding: try JSONEncoder().encode(cache), as: UTF8.self)

        let service = AISummaryService.shared
        #expect(service.cachedSummary(for: book, language: .en)?.summary == book.aiSummary)
        #expect(service.cachedSummary(for: book, includingOutdated: true, language: .hi) == nil)

        #expect(service.cachedSummary(for: book, includingOutdated: true, language: .zhHant) == nil)
        book.aiKeyPoints = #"["Earlier point"]"#
        #expect(service.cachedSummary(for: book, includingOutdated: true, language: .en)?.keyPoints == ["Earlier point"])
        #expect(service.cachedSummary(for: book, includingOutdated: true, language: .zhHant) == nil)

        let chapter = Chapter(title: "सूरज", content: "पहली किरण से पहाड़ की चोटी पर उजाला फैलता है।",
                              htmlContent: "", order: 0)
        let prompt = try service.bookSummaryPrompt(for: book, chapters: [chapter], language: .hi)
        #expect(prompt.contains(chapter.content))
        #expect(prompt.contains("कृपया हिन्दी में जवाब दें।"))
    }

    @Test
    func skimmingCacheKeyIncludesEffectiveLanguage() {
        let bookID = UUID(uuidString: "00000000-0000-0000-0000-000000000123")!

        let englishKey = SkimmingModeService.cacheKey(
            bookID: bookID,
            chapterOrder: 4,
            language: .system,
            preferredLocalizations: ["en"],
            localeIdentifier: "zh_CN"
        )
        let chineseKey = SkimmingModeService.cacheKey(
            bookID: bookID,
            chapterOrder: 4,
            language: .system,
            preferredLocalizations: ["zh-Hans"],
            localeIdentifier: "en_US"
        )

        #expect(englishKey == "00000000-0000-0000-0000-000000000123-4-en")
        #expect(chineseKey == "00000000-0000-0000-0000-000000000123-4-zh-Hans")
        #expect(englishKey != chineseKey)
    }
}
