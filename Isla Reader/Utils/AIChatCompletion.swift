import Foundation

struct AIChatCompletion {
    let content: String
    let tokens: Int?

    init?(data: Data) {
        guard let response = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = response["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        self.content = content
        let usage = response["usage"] as? [String: Any]
        tokens = usage?["total_tokens"] as? Int ?? usage?["completion_tokens"] as? Int
    }
}
