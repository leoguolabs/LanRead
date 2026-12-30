//
//  SecureAPIKeyService.swift
//  LanRead
//

import Foundation

actor SecureAIConfigCache {
    private var entry: (config: SecureAIConfiguration, grant: String, issuedAt: Date, expiresAt: Date)?

    func cached(for grant: String, at date: Date = Date()) -> SecureAIConfiguration? {
        guard let entry, entry.grant == grant, date < entry.expiresAt else { return nil }
        return entry.config
    }

    func clear() {
        entry = nil
    }

    func store(_ config: SecureAIConfiguration, for grant: String, issuedAt: Date, expiresIn: Int) {
        if let entry, entry.issuedAt > issuedAt { return }
        entry = (config, grant, issuedAt, issuedAt.addingTimeInterval(TimeInterval(expiresIn)))
    }
}

struct SecureAIConfiguration {
    let ticket: String
    let providerID: String
}

struct SecureAPIKeyService {
    static let shared = SecureAPIKeyService()

    private struct TicketResponse: Decodable {
        let ticket: String
        let providerId: String
        let expiresIn: Int
    }

    var access = StoreAccess.shared
    var consent = AIConsentManager.shared
    let cache = SecureAIConfigCache()

    func provider() async throws -> AIProviderDescriptor {
        let url = try SecureServerConfig.current().baseURL.appendingPathComponent("v2/ios/ai/provider")
        let (data, response) = try await access.transport.data(for: URLRequest(url: url, timeoutInterval: 8))
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let descriptor = try? JSONDecoder().decode(AIProviderDescriptor.self, from: data),
              !descriptor.isUnknown else { throw AIConfigError.unavailable }
        return descriptor
    }

    func fetchAIConfiguration() async throws -> SecureAIConfiguration {
        let grant = try consent.requireOnlineAccess()
        if let cached = await cache.cached(for: grant), consent.permits(cached.providerID, grant: grant) {
            return cached
        }

        let start = Date()
        let response: TicketResponse = try await access.request(.ai) { consent.currentGrant == grant }
        guard consent.permits(response.providerId, grant: grant) else {
            await consent.invalidateIfChanged(grant)
            throw AIConfigError.permissionRequired
        }
        guard response.ticket.hasPrefix("lr-"), response.ticket.count > 3,
              (1...300).contains(response.expiresIn),
              start.addingTimeInterval(TimeInterval(response.expiresIn)) > Date() else {
            throw AIConfigError.unavailable
        }
        let config = SecureAIConfiguration(
            ticket: response.ticket,
            providerID: response.providerId
        )
        await cache.store(config, for: grant, issuedAt: start, expiresIn: response.expiresIn)
        guard consent.currentGrant == grant else {
            await cache.clear()
            throw AIConfigError.permissionRequired
        }
        return config
    }
}
