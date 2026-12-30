//
//  AIConfig.swift
//  LanRead
//

import Foundation

struct AIConfiguration {
    let providerID: String
    let ticket: String
    let completionURL: URL
    let grant: String
}

struct AIProviderDescriptor: Decodable {
    let id: String
    let name: String
    let host: String
    let model: String
    let notices: [String: String]

    static let unknown = AIProviderDescriptor(id: "", name: "", host: "", model: "", notices: [:])

    var displayNameWithHost: String {
        "\(name) (\(host))"
    }

    var notice: String {
        notices[AppSettings.shared.language.resolved().rawValue] ?? notices["en"] ?? ""
    }

    static func validID(_ value: String) -> Bool {
        value.count == 64 && value.allSatisfy { $0.isHexDigit }
    }

    var isUnknown: Bool {
        !Self.validID(id) || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        host.range(of: #"^(?:[a-z0-9][a-z0-9-]*\.)+[a-z]{2,63}$"#, options: .regularExpression) == nil ||
        notice.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

enum AIConfigError: LocalizedError, Equatable {
    case permissionRequired
    case unavailable

    var errorDescription: String? {
        switch self {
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
            guard AIConsentManager.shared.permits(config.providerID, grant: grant) else {
                throw AIConfigError.permissionRequired
            }
            let relay = try SecureServerConfig.current().baseURL.appendingPathComponent("v2/ios/ai/chat/completions")
            return AIConfiguration(
                providerID: config.providerID, ticket: config.ticket, completionURL: relay, grant: grant
            )
        } catch let error as AIConfigError {
            throw error
        } catch {
            _ = try AIConsentManager.shared.requireOnlineAccess()
            throw AIConfigError.unavailable
        }
    }

    static func send(_ request: URLRequest, using config: AIConfiguration) async throws -> (Data, URLResponse) {
        guard request.url == config.completionURL else {
            throw AIConfigError.permissionRequired
        }
        var outgoing = request
        for attempt in 0...1 {
            guard AIConsentManager.shared.permits(config.providerID, grant: config.grant) else {
                throw AIConfigError.permissionRequired
            }
            let result = try await PrivateTransport.shared.data(for: outgoing)
            guard AIConsentManager.shared.currentGrant == config.grant else {
                throw AIConfigError.permissionRequired
            }
            switch (result.1 as? HTTPURLResponse)?.statusCode {
            case 409:
                await AIConsentManager.shared.invalidateIfChanged(config.grant)
                throw AIConfigError.permissionRequired
            case 401 where attempt == 0:
                // The relay rejected this ticket before forwarding any text.
                await SecureAPIKeyService.shared.cache.clear()
                let renewed = try await current()
                guard renewed.grant == config.grant, renewed.providerID == config.providerID else {
                    throw AIConfigError.permissionRequired
                }
                outgoing.setValue("Bearer \(renewed.ticket)", forHTTPHeaderField: "Authorization")
            default:
                return result
            }
        }
        throw AIConfigError.unavailable
    }

    static func currentProviderDescriptor() async -> AIProviderDescriptor {
        let consent = AIConsentManager.shared
        let grant = consent.currentGrant
        guard let descriptor = try? await SecureAPIKeyService.shared.provider() else { return .unknown }
        if let grant, !consent.permits(descriptor.id, grant: grant) {
            await consent.invalidateIfChanged(grant)
        }
        return descriptor
    }
}

final class AIConsentManager: ObservableObject {
    static let shared = AIConsentManager()

    @Published var isLaunchConsentPresented = false

    private enum Keys {
        static let permissionGranted = "aiPrivacyPermissionGranted"
        static let suppressLaunchPrompt = "aiPrivacySuppressLaunchPrompt"
        static let approvedProviderID = "aiPrivacyApprovedProviderID"
        static let grant = "aiPrivacyGrant"
        static let consentVersion = "aiPrivacyConsentVersion"
    }

    private let requiredConsentVersion = 5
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

        guard !defaults.bool(forKey: Keys.suppressLaunchPrompt) else {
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
    func recordConsentDecision(granted: Bool, suppressFutureLaunchPrompt: Bool, providerID: String? = nil) {
        if granted {
            guard let providerID, AIProviderDescriptor.validID(providerID) else { return }
        }
        defaults.removeObject(forKey: Keys.grant)
        defaults.set(granted ? providerID : nil, forKey: Keys.approvedProviderID)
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
        for key in [Keys.grant, Keys.permissionGranted, Keys.approvedProviderID, Keys.suppressLaunchPrompt, Keys.consentVersion] {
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
              defaults.string(forKey: Keys.approvedProviderID) != nil else { return nil }
        return defaults.string(forKey: Keys.grant)
    }

    func permits(_ providerID: String, grant: String) -> Bool {
        currentGrant == grant && providerID == defaults.string(forKey: Keys.approvedProviderID)
    }

    // Never use an ATT, analytics or Google consent result as an AI entitlement.
    var currentGrant: String? {
        dataSharingGrant
    }

    var accessError: AIConfigError? {
        dataSharingGrant == nil ? .permissionRequired : nil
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
