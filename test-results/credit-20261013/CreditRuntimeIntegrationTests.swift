import Foundation
import Testing
@testable import LanRead

struct CreditRuntimeIntegrationTests {
    @Test @MainActor
    func realProviderCallsUseApplicationServices() async throws {
        try #require(AIConsentManager.shared.hasExplicitPermission(), "User consent must already be present")
        let passage = "LanRead lets readers build a structural map of a book before reading it deeply. Highlights and notes can be synchronized to Notion for later review."
        let service = ReadingAIService.shared
        var results: [[String: String]] = []
        func record(_ feature: String, _ output: String) throws {
            results.append(["feature": feature, "output": output, "timestamp": ISO8601DateFormatter().string(from: Date()), "test_layer": "Swift application service integration, not UI automation"])
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("credit-service-results-20261013.json")
            try JSONSerialization.data(withJSONObject: results, options: [.prettyPrinted, .sortedKeys]).write(to: url)
        }
        let translated = try await service.translate(text: passage, targetLanguage: .zhHans)
        try record("inline_translation", translated)
        #expect(!translated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        #expect(translated.contains("Notion"))
        #expect(translated.unicodeScalars.contains { (0x4E00...0x9FFF).contains(Int($0.value)) })
        let explanation = try await service.explain(text: passage, locale: .zhHans)
        try record("inline_explain", explanation)
        #expect(!explanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        #expect(explanation.unicodeScalars.contains { (0x4E00...0x9FFF).contains(Int($0.value)) })
        let answer = try await service.ask(question: "Which service stores the highlights and notes for later review?", about: passage, locale: .en)
        try record("inline_question", answer)
        #expect(answer.localizedCaseInsensitiveContains("Notion"))
    }
}
