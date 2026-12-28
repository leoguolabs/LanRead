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
    let apiKey: String
    let endpoint: String
    let model: String
}

struct SecureAPIKeyService {
    static let shared = SecureAPIKeyService()

    private struct Provider: Decodable {
        let host: String
    }

    private struct KeyResponse: Decodable {
        let apiKey: String
        let apiEndpoint: String
        let model: String
        let expiresIn: Int
    }

    var access = StoreAccess.shared
    var consent = AIConsentManager.shared
    let cache = SecureAIConfigCache()

    func provider() async throws -> AIProviderDescriptor {
        let url = try SecureServerConfig.current().baseURL.appendingPathComponent("v1/ai/provider")
        let (data, response) = try await access.transport.data(for: URLRequest(url: url, timeoutInterval: 8))
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              let provider = try? JSONDecoder().decode(Provider.self, from: data),
              let descriptor = AIProviderDescriptor.from(endpoint: "https://\(provider.host)"),
              descriptor.host == provider.host else { throw AIConfigError.unavailable }
        return descriptor
    }

    func fetchAIConfiguration() async throws -> SecureAIConfiguration {
        let grant = try consent.requireOnlineAccess()
        if let cached = await cache.cached(for: grant), consent.permits(cached.endpoint, grant: grant) {
            return cached
        }

        let start = Date()
        let response: KeyResponse = try await access.request(.ai) { consent.currentGrant == grant }
        guard consent.permits(response.apiEndpoint, grant: grant) else {
            await consent.invalidateIfChanged(grant)
            throw AIConfigError.permissionRequired
        }
        guard response.apiKey.hasPrefix("st-"), response.apiKey.count > 3, !response.model.isEmpty,
              (1...300).contains(response.expiresIn),
              start.addingTimeInterval(TimeInterval(response.expiresIn)) > Date() else {
            throw AIConfigError.unavailable
        }
        let config = SecureAIConfiguration(
            apiKey: response.apiKey,
            endpoint: response.apiEndpoint,
            model: response.model
        )
        await cache.store(config, for: grant, issuedAt: start, expiresIn: response.expiresIn)
        guard consent.currentGrant == grant else {
            await cache.clear()
            throw AIConfigError.permissionRequired
        }
        return config
    }
}
