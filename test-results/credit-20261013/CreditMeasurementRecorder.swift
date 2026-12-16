import Foundation

enum CreditMeasurementRecorder {
    private static let lock = NSLock()
    static func record(data: Data, response: URLResponse, source: String, requestBytes: Int) {
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        let choices = json["choices"] as? [[String: Any]] ?? []
        let record: [String: Any] = ["timestamp": ISO8601DateFormatter().string(from: Date()), "source": source, "status": (response as? HTTPURLResponse)?.statusCode ?? 0, "model": json["model"] ?? "", "request_id": json["id"] ?? "", "usage": json["usage"] ?? [:], "finish_reason": choices.first?["finish_reason"] ?? "", "request_bytes": requestBytes]
        guard let encoded = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]), let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        lock.lock(); defer { lock.unlock() }
        let path = directory.appendingPathComponent("credit-measurements-20261013.jsonl")
        if !FileManager.default.fileExists(atPath: path.path) { FileManager.default.createFile(atPath: path.path, contents: nil) }
        guard let handle = try? FileHandle(forWritingTo: path) else { return }
        defer { try? handle.close() }
        try? handle.seekToEnd(); try? handle.write(contentsOf: encoded); try? handle.write(contentsOf: Data([10]))
    }
}
