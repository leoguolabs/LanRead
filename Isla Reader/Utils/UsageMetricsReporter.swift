//
//  UsageMetricsReporter.swift
//  LanRead
//

import Foundation

enum UsageMetricsSource: String {
    case startReading = "start_reading"
    case chapterSummary = "chapter_summary"
    case inlineTranslation = "inline_translation"
    case inlineExplain = "inline_explain"
    case inlineQuestion = "inline_question"
    case skimming = "skimming"
    case ads = "ads"
    case reader = "reader"
    case aiKnowledge = "ai_knowledge"
    case other = "other"
}

enum UsageMetricsInterface {
    static let chatCompletions = "/chat/completions"
    static let readerBookOpen = "reader.book_open"
    static let readerChapterOpen = "reader.chapter_open"
    static let readerSummaryOpen = "reader.summary_open"
    static let readerSkimmingChapterOpen = "reader.skimming_chapter_open"
    static let aiKnowledgeProbe = "ai.knowledge_probe"
    static let aiKnowledgeHit = "ai.knowledge_hit"
    static let aiKnowledgeProbeSummary = "ai.knowledge_probe.summary"
    static let aiKnowledgeHitSummary = "ai.knowledge_hit.summary"
    static let aiKnowledgeProbeSkimming = "ai.knowledge_probe.skimming"
    static let aiKnowledgeHitSkimming = "ai.knowledge_hit.skimming"
}

private struct APIMetricPayload: Encodable {
    let interface: String
    let statusCode: Int
    let latencyMs: Double
    let requestBytes: Int
    let tokens: Int?
    let retryCount: Int
    let source: String
    let timestamp: Date

    enum CodingKeys: String, CodingKey {
        case interface
        case statusCode = "status_code"
        case latencyMs = "latency_ms"
        case requestBytes = "request_bytes"
        case tokens
        case retryCount = "retry_count"
        case source
        case timestamp
    }
}

private actor MetricsTicketCache {
    struct Ticket: Decodable {
        let ticket: String
        let expiresIn: Int
    }

    private var pending: (grant: String, task: Task<Ticket, Error>)?
    private var cached: (grant: String, ticket: String, expires: Date)?

    func token(grant: String, access: StoreAccess, permitted: @escaping () -> Bool) async throws -> String {
        guard permitted() else { throw CancellationError() }
        if let cached, cached.grant == grant, cached.expires > Date() {
            return cached.ticket
        }
        if let pending, pending.grant == grant {
            return try await pending.task.value.ticket
        }

        let started = Date()
        let task = Task<Ticket, Error> {
            let response: Ticket = try await access.request(.metrics, permitted: permitted)
            guard !response.ticket.isEmpty, (15...900).contains(response.expiresIn) else {
                throw URLError(.badServerResponse)
            }
            return response
        }
        pending = (grant, task)
        defer { if pending?.grant == grant { pending = nil } }
        let response = try await task.value
        guard permitted() else { throw CancellationError() }
        cached = (grant, response.ticket, started.addingTimeInterval(TimeInterval(response.expiresIn - 10)))
        return response.ticket
    }

    func discard(grant: String) {
        if pending?.grant == grant {
            pending?.task.cancel()
            pending = nil
        }
        if cached?.grant == grant { cached = nil }
    }
}

final class UsageMetricsReporter {
    static let shared = UsageMetricsReporter()
    static let grantKey = "optionalUsageMetricsGrant"

    private let defaults: UserDefaults
    private let access: StoreAccess
    private let tickets = MetricsTicketCache()

    init(defaults: UserDefaults = .standard, access: StoreAccess = .shared) {
        self.defaults = defaults
        self.access = access
    }

    var isEnabled: Bool { defaults.string(forKey: Self.grantKey) != nil }

    func setEnabled(_ enabled: Bool) {
        guard enabled != isEnabled else { return }
        if enabled {
            defaults.set(UUID().uuidString, forKey: Self.grantKey)
        } else if let grant = defaults.string(forKey: Self.grantKey) {
            defaults.removeObject(forKey: Self.grantKey)
            Task { await tickets.discard(grant: grant) }
        }
    }

    func record(
        interface: String,
        statusCode: Int,
        latencyMs: Double,
        requestBytes: Int,
        tokens: Int? = nil,
        retryCount: Int = 0,
        source: UsageMetricsSource
    ) {
        guard let grant = defaults.string(forKey: Self.grantKey) else { return }
        let payload = APIMetricPayload(
            interface: interface,
            statusCode: statusCode,
            latencyMs: max(0, latencyMs),
            requestBytes: max(0, requestBytes),
            tokens: tokens,
            retryCount: retryCount,
            source: source.rawValue,
            timestamp: Date()
        )
        Task(priority: .utility) {
            try? await send(payload, grant: grant)
        }
    }

    private func send(_ payload: APIMetricPayload, grant: String) async throws {
        let permitted = { [defaults] in defaults.string(forKey: Self.grantKey) == grant }
        let ticket = try await tickets.token(grant: grant, access: access, permitted: permitted)
        let url = try SecureServerConfig.current().baseURL.appendingPathComponent("v1/metrics")
        var request = URLRequest(url: url, timeoutInterval: 8)
        request.httpMethod = "POST"
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(payload)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(ticket, forHTTPHeaderField: "X-Metrics-Key")
        guard permitted() else { return }
        let (_, response) = try await access.transport.data(for: request)
        if (response as? HTTPURLResponse)?.statusCode == 401 {
            await tickets.discard(grant: grant)
        }
    }
}
