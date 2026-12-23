//
//  AIConfig.swift
//  LanRead
//

import Foundation

struct AIConfiguration {
    let endpoint: String
    let apiKey: String
    let model: String
    let grant: String
}

struct AIEndpointLocationDescriptor {
    let code: String
    let descriptionLocalizationKey: String
}

private struct AIEndpointLocationRule {
    let code: String
    let descriptionLocalizationKey: String
    let hostPatterns: [String]

    func matches(host: String) -> Bool {
        hostPatterns.contains { pattern in
            host == pattern
        }
    }
}

private enum AIEndpointLocationRegistry {
    // Extend this list when adding new endpoint regions.
    static let rules: [AIEndpointLocationRule] = [
        AIEndpointLocationRule(
            code: "us",
            descriptionLocalizationKey: "ai.provider.location.us",
            hostPatterns: ["dashscope-us.aliyuncs.com"]
        ),
        AIEndpointLocationRule(
            code: "intl",
            descriptionLocalizationKey: "ai.provider.location.intl",
            hostPatterns: ["dashscope-intl.aliyuncs.com"]
        )
    ]

    static func resolve(host: String) -> AIEndpointLocationDescriptor? {
        guard let matched = rules.first(where: { $0.matches(host: host) }) else {
            return nil
        }
        return AIEndpointLocationDescriptor(
            code: matched.code,
            descriptionLocalizationKey: matched.descriptionLocalizationKey
        )
    }
}

struct AIProviderDescriptor {
    let providerName: String
    let host: String
    let endpointLocation: AIEndpointLocationDescriptor?

    var displayNameWithHost: String {
        "\(providerName) (\(host))"
    }

    var isUnknown: Bool {
        providerName == AIProviderDescriptor.unknown.providerName &&
        host == AIProviderDescriptor.unknown.host
    }

    static var unknown: AIProviderDescriptor {
        AIProviderDescriptor(providerName: "Unknown Provider", host: "Unknown Host", endpointLocation: nil)
    }

    static func from(endpoint: String) -> AIProviderDescriptor? {
        guard let url = URL(string: endpoint), url.scheme == "https",
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil,
              url.port == nil || url.port == 443, let host = url.host?.lowercased(),
              let location = AIEndpointLocationRegistry.resolve(host: host) else { return nil }
        return AIProviderDescriptor(
            providerName: "Alibaba Cloud (DashScope)",
            host: host,
            endpointLocation: location
        )
    }
}

enum AIConfigError: LocalizedError, Equatable {
    case adsRequired
    case permissionRequired
    case unavailable

    var errorDescription: String? {
        switch self {
        case .adsRequired:
            return LocalizationHelper.localizedString("ai.error.ads_required")
        case .permissionRequired:
            return NSLocalizedString("ai.error.permission_required", comment: "")
        case .unavailable:
            return NSLocalizedString("ai.error.service_unavailable", comment: "")
        }
    }
}

enum AIConfig {
    static func current() async throws -> AIConfiguration {
        let grant = try AIConsentManager.shared.requireOnlineAccess()
        do {
            let config = try await SecureAPIKeyService.shared.fetchAIConfiguration()
            guard AIConsentManager.shared.permits(config.endpoint, grant: grant) else {
                throw AIConfigError.permissionRequired
            }
            return AIConfiguration(endpoint: config.endpoint, apiKey: config.apiKey, model: config.model, grant: grant)
        } catch let error as AIConfigError {
            throw error
        } catch {
            _ = try AIConsentManager.shared.requireOnlineAccess()
            throw AIConfigError.unavailable
        }
    }

    static func send(_ request: URLRequest, using config: AIConfiguration) async throws -> (Data, URLResponse) {
        guard let url = request.url, AIConsentManager.shared.permits(url.absoluteString, grant: config.grant) else {
            throw AIConfigError.permissionRequired
        }
        let result = try await PrivateTransport.shared.data(for: request)
        guard AIConsentManager.shared.currentGrant == config.grant else { throw AIConfigError.permissionRequired }
        return result
    }

    static func currentProviderDescriptor() async -> AIProviderDescriptor {
        (try? await SecureAPIKeyService.shared.provider()) ?? .unknown
    }
}

enum AICompatibilityOptions {
    static func shouldExplicitlyDisableThinking(for endpoint: String) -> Bool {
        guard let host = URL(string: endpoint)?.host?.lowercased() else {
            return false
        }
        return host.contains("dashscope") || host.contains("aliyun") || host.contains("tongyi")
    }
}

final class AIConsentManager: ObservableObject {
    static let shared = AIConsentManager()

    @Published var isLaunchConsentPresented = false

    private enum Keys {
        static let permissionGranted = "aiPrivacyPermissionGranted"
        static let suppressLaunchPrompt = "aiPrivacySuppressLaunchPrompt"
        static let approvedHost = "aiPrivacyApprovedHost"
        static let grant = "aiPrivacyGrant"
        static let consentVersion = "aiPrivacyConsentVersion"
    }

    private let requiredConsentVersion = 3
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    @MainActor
    func presentLaunchConsentIfNeeded() {
        if needsConsentRefresh() {
            defaults.set(false, forKey: Keys.permissionGranted)
            defaults.set(false, forKey: Keys.suppressLaunchPrompt)
        }

        guard AdDisplayPolicy.accessToken(defaults: defaults) != nil,
              !defaults.bool(forKey: Keys.suppressLaunchPrompt) else {
            isLaunchConsentPresented = false
            return
        }
        isLaunchConsentPresented = true
    }

    @MainActor
    func presentLaunchConsentManually() {
        isLaunchConsentPresented = true
    }

    @MainActor
    func recordConsentDecision(granted: Bool, suppressFutureLaunchPrompt: Bool, host: String? = nil) {
        if granted {
            guard let host, AIProviderDescriptor.from(endpoint: "https://\(host)")?.host == host else { return }
        }
        defaults.removeObject(forKey: Keys.grant)
        defaults.set(granted ? host : nil, forKey: Keys.approvedHost)
        defaults.set(granted, forKey: Keys.permissionGranted)
        defaults.set(suppressFutureLaunchPrompt, forKey: Keys.suppressLaunchPrompt)
        defaults.set(requiredConsentVersion, forKey: Keys.consentVersion)
        if granted {
            defaults.set(UUID().uuidString, forKey: Keys.grant)
        } else {
            Task { await SecureAPIKeyService.shared.cache.clear() }
        }
        isLaunchConsentPresented = false
    }

    @MainActor
    func reset() {
        for key in [Keys.grant, Keys.permissionGranted, Keys.approvedHost, Keys.suppressLaunchPrompt, Keys.consentVersion] {
            defaults.removeObject(forKey: key)
        }
        isLaunchConsentPresented = false
    }

    @MainActor
    func invalidateIfChanged(_ grant: String) {
        guard currentGrant == grant else { return }
        recordConsentDecision(granted: false, suppressFutureLaunchPrompt: false)
        isLaunchConsentPresented = true
    }

    private var dataSharingGrant: String? {
        guard defaults.bool(forKey: Keys.permissionGranted), !needsConsentRefresh(),
              defaults.string(forKey: Keys.approvedHost) != nil else { return nil }
        return defaults.string(forKey: Keys.grant)
    }

    func permits(_ endpoint: String, grant: String) -> Bool {
        guard let provider = AIProviderDescriptor.from(endpoint: endpoint) else { return false }
        return currentGrant == grant && provider.host == defaults.string(forKey: Keys.approvedHost)
    }

    // Never use an ATT, analytics or Google consent result as an AI entitlement.
    // Re-enabling ads issues a new grant, so pre-withdrawal requests stay invalid.
    var currentGrant: String? {
        guard let support = AdDisplayPolicy.accessToken(defaults: defaults),
              let sharing = dataSharingGrant else { return nil }
        return "\(support).\(sharing)"
    }

    var accessError: AIConfigError? {
        if AdDisplayPolicy.accessToken(defaults: defaults) == nil { return .adsRequired }
        return dataSharingGrant == nil ? .permissionRequired : nil
    }

    func requireOnlineAccess() throws -> String {
        guard let grant = currentGrant else { throw accessError ?? AIConfigError.permissionRequired }
        return grant
    }

    func isPermissionGranted() -> Bool { dataSharingGrant != nil }

    func hasExplicitPermission() -> Bool { currentGrant != nil }

    private func needsConsentRefresh() -> Bool {
        defaults.integer(forKey: Keys.consentVersion) != requiredConsentVersion
    }
}
