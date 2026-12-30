import AppTrackingTransparency
import Foundation
import Testing
@testable import LanRead

private let approvedProviderID = String(repeating: "a", count: 64)

private final class PrivacyProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        do {
            let url = try #require(request.url)
            #expect(url.query == nil)
            #expect(url.scheme == "https")
            #expect(request.value(forHTTPHeaderField: "Cookie") == nil)
            #expect(!String(describing: request.allHTTPHeaderFields).contains("probe-8d72"))
            let body = try responseBody(for: url)
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    private func responseBody(for url: URL) throws -> Data {
        if url.path.hasPrefix("/discover/") || url.path == "/v2/ios/ai/provider" {
            #expect(request.httpMethod == "GET")
            #expect(request.httpBody == nil && request.httpBodyStream == nil)
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        }
        switch url.path {
        case "/discover/data/books.json":
            let rows = (1...61).map { index in
                [
                    "id": "OL\(index)W", "title": "Café \(index)", "authors": ["Writer"],
                    "aliases": ["An alias"], "zh": "咖啡", "subtitle": "Notes",
                    "readers": 1, "recommendations": 1, "topics": []
                ] as [String: Any]
            }
            return try JSONSerialization.data(withJSONObject: rows)
        case "/discover/data/guides.json":
            return Data(#"{"OL2W":{"en":"digest"}}"#.utf8)
        case "/discover/data/covers.json", "/discover/data/catalog.json":
            return Data("{}".utf8)
        case "/v2/ios/ai/provider":
            return try JSONSerialization.data(withJSONObject: [
                "id": approvedProviderID, "name": "Example AI", "host": "api.example.org",
                "model": "fixture", "notices": ["en": "Example terms"]
            ])
        case "/v2/ios/ai/ticket":
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Cache-Control") == "no-store")
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            let fixture = request.value(forHTTPHeaderField: "X-Fixture")
            return try JSONSerialization.data(withJSONObject: [
                "ticket": fixture == "permanent" ? "invalid-permanent-key" : "lr-test",
                "provider_id": fixture == "change" ? String(repeating: "b", count: 64) : approvedProviderID,
                "model": "test", "expires_in": 60
            ])
        default:
            Issue.record("Unexpected network request")
            throw URLError(.unsupportedURL)
        }
    }
}

struct ReleasePrivacyTests {
    private func configuration(_ fixture: String) -> URLSessionConfiguration {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [PrivacyProtocol.self]
        config.httpAdditionalHeaders = ["X-Fixture": fixture]
        return config
    }

    @Test
    func discoverSearchUsesOnlyPublicFilesAndNeverTransmitsTheQuery() async throws {
        let api = RecommendationAPI(
            site: URL(string: "https://example.test/discover/")!,
            session: URLSession(configuration: configuration("search"))
        )
        defer { api.session.invalidateAndCancel() }
        let hidden = try await api.page(search: "probe-8d72 ?&=#", readyOnly: false, offset: 0)
        #expect(hidden.total == 0)
        let first = try await api.page(search: "CAFE　writer", readyOnly: false, offset: 0)
        #expect(first.books.count == 60 && first.total == 61)
        #expect(first.nextOffset == 60)
        let next = try await api.page(search: "Notes alias", readyOnly: false, offset: 60)
        #expect(next.books.map(\.id) == ["OL61W"] && next.nextOffset == nil)
        let ready = try await api.page(search: "咖啡", readyOnly: true, offset: 0)
        #expect(ready.books.map(\.id) == ["OL2W"])
    }

    @Test @MainActor
    func discussionControlsFilterUnsafePostsAndRememberHiddenAuthorsLocally() throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let data = Data("""
            [[1,"first","2026-12-01","Useful guide."],
             [2,"other","2026-12-01","KILL YOURSELF"],
             [3,"third","2026-12-01","去死吧"],
             [4,"second","2026-12-01","Different opinion."],
             [5,"first","2026-12-02","Another post."],
             [0,"bogus","2026-12-02","Invalid reference"]]
            """.utf8)
        let posts = try JSONDecoder().decode([BooklistPost].self, from: data)
        let preferences = DiscussionPreferences(defaults: defaults)
        #expect(preferences.visible(posts).map(\.id) == [1, 4, 5])
        preferences.hide("first")
        let restored = DiscussionPreferences(defaults: defaults)
        #expect(restored.visible(posts).map(\.id) == [4])
        restored.show("first")
        #expect(restored.visible(posts).map(\.id) == [1, 4, 5])
        restored.hide("second")
        restored.reset()
        #expect(DiscussionPreferences(defaults: defaults).hidden.isEmpty)
    }

    @Test
    func epubUsesOnlyLocalResourcesAndReaderNavigation() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let chapter = root.appendingPathComponent("chapters")
        try FileManager.default.createDirectory(at: chapter, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let cover = root.appendingPathComponent("book cover.jpg")
        try Data([42]).write(to: cover)
        let url = EPubParser.localResource("../book%20cover.jpg#preview", relativeTo: chapter, in: root)
        #expect(url?.path == cover.resolvingSymlinksInPath().path)
        for path in ["https://example.test/image", "//example.test/image", "file:///photo.png", "../../outside.jpg"] {
            #expect(EPubParser.localResource(path, relativeTo: chapter, in: root) == nil)
        }
        #expect(ReaderContentPolicy.navigation(to: URL(string: "about:blank")) == .allow)
        #expect(ReaderContentPolicy.navigation(to: URL(string: "about:")) == .allow)
        #expect(ReaderContentPolicy.navigation(to: URL(string: "https://example.test/book")) == .cancel)
        #expect(ReaderContentPolicy.navigation(to: nil) == .cancel)
    }

    @Test
    func privacySettingsAndCredentialsAreSafeAtLaunch() {
        for key in ["AIAPIKey", "SecureServerClientID", "SecureServerClientSecret", "SecureServerMetricsToken"] {
            #expect(Bundle.main.object(forInfoDictionaryKey: key) == nil)
        }
        #expect(Bundle.main.object(forInfoDictionaryKey: "GADDelayAppMeasurementInit") as? Bool == true)
        let purpose = Bundle.main.object(forInfoDictionaryKey: "NSUserTrackingUsageDescription") as? String
        #expect(purpose?.contains("Google AdMob") == true)
        for language in ["en", "zh-Hans", "zh-Hant", "ja", "ko", "hi"] {
            let localized = Bundle.main.url(forResource: "InfoPlist", withExtension: "strings",
                                            subdirectory: nil, localization: language)
                .flatMap { try? Data(contentsOf: $0) }
                .flatMap { try? PropertyListDecoder().decode([String: String].self, from: $0) }
            #expect(localized?["NSUserTrackingUsageDescription"]?.contains("Google AdMob") == true)
        }
    }

    @Test
    func adRequestsRespectAdBuildAndRegionalConsent() {
        #expect(!AdRequestPolicy.allowsRequests(offersAds: false, canRequestAds: true, status: .notRequired, gdprApplies: false, purposeConsents: nil))
        #expect(!AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: false, status: .obtained, gdprApplies: true, purposeConsents: "111"))
        #expect(!AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .unknown, gdprApplies: false, purposeConsents: nil))
        #expect(!AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .required, gdprApplies: true, purposeConsents: "111"))
        for denied in [nil, "", "0", "011"] as [String?] {
            #expect(!AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .obtained, gdprApplies: true, purposeConsents: denied))
        }
        #expect(!AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .obtained, gdprApplies: false, purposeConsents: nil))
        #expect(!AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .notRequired, gdprApplies: true, purposeConsents: nil))
        #expect(AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .obtained, gdprApplies: true, purposeConsents: "100"))
        #expect(AdRequestPolicy.allowsRequests(offersAds: true, canRequestAds: true, status: .notRequired, gdprApplies: false, purposeConsents: nil))
    }

    @Test @MainActor
    func onlineAIRequiresExplicitSharingPermissionOnly() async throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let consent = AIConsentManager(defaults: defaults)
        let access = StoreAccess(transport: PrivateTransport(configuration: configuration("temporary"))) {
            "test-proof"
        }
        let service = SecureAPIKeyService(access: access, consent: consent)
        #expect(consent.currentGrant == nil)
        await #expect(throws: AIConfigError.permissionRequired) { try await service.fetchAIConfiguration() }
        // Declining regional ad storage or usage metrics never blocks AI once AI sharing is granted.
        defaults.set("0000000", forKey: "IABTCF_PurposeConsents")
        #expect(defaults.object(forKey: UsageMetricsReporter.grantKey) == nil)
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: approvedProviderID)
        #expect(consent.isPermissionGranted())
        let original = try #require(consent.currentGrant)
        _ = try await service.fetchAIConfiguration()
        #expect(await service.cache.cached(for: original) != nil)
        #expect(consent.permits(approvedProviderID, grant: original))
        consent.recordConsentDecision(granted: false, suppressFutureLaunchPrompt: true)
        #expect(consent.currentGrant == nil)
        #expect(!consent.permits(approvedProviderID, grant: original))
        await #expect(throws: AIConfigError.permissionRequired) { try await service.fetchAIConfiguration() }
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: approvedProviderID)
        let next = try #require(consent.currentGrant)
        #expect(next != original)
        #expect(!consent.permits(approvedProviderID, grant: original))
        #expect(await service.cache.cached(for: next) == nil)
    }

    @Test @MainActor
    func consentRevocationDuringAppVerificationPreventsSendingTheProof() async throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let consent = AIConsentManager(defaults: defaults)
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: approvedProviderID)
        let grant = try #require(consent.currentGrant)
        let access = StoreAccess(transport: PrivateTransport(configuration: configuration("temporary"))) {
            await MainActor.run {
                consent.recordConsentDecision(granted: false, suppressFutureLaunchPrompt: true)
                consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: approvedProviderID)
            }
            return "outdated-proof"
        }
        let service = SecureAPIKeyService(access: access, consent: consent)
        await #expect(throws: CancellationError.self) { try await service.fetchAIConfiguration() }
        #expect(await service.cache.cached(for: grant) == nil)
        #expect(consent.currentGrant != grant)
    }

    @Test
    func trackingPromptOnlyRunsWhenActiveAndUndeterminedAndControlsPersonalization() {
        #expect(AdRequestPolicy.shouldRequestTracking(isActive: true, authorization: .notDetermined))
        #expect(!AdRequestPolicy.shouldRequestTracking(isActive: false, authorization: .notDetermined))
        for status in [ATTrackingManager.AuthorizationStatus.denied, .restricted, .authorized] {
            #expect(!AdRequestPolicy.shouldRequestTracking(isActive: true, authorization: status))
        }
        #expect(AdRequestPolicy.allowsPersonalizedAds(authorization: .authorized))
        for status in [ATTrackingManager.AuthorizationStatus.notDetermined, .denied, .restricted] {
            #expect(!AdRequestPolicy.allowsPersonalizedAds(authorization: status))
        }
    }

    @Test @MainActor
    func providerDisclosureDoesNotRequestAnAppleProofAndGrantsAreRevocable() async throws {
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(true, forKey: "aiPrivacyPermissionGranted")
        defaults.set(3, forKey: "aiPrivacyConsentVersion")
        defaults.set("dashscope-us.aliyuncs.com", forKey: "aiPrivacyApprovedHost")
        defaults.set("previous-grant", forKey: "aiPrivacyGrant")
        let consent = AIConsentManager(defaults: defaults)
        let access = StoreAccess(transport: PrivateTransport(configuration: configuration("disclosure"))) {
            Issue.record("The disclosure or denied state requested a proof")
            throw CancellationError()
        }
        let service = SecureAPIKeyService(access: access, consent: consent)
        let provider = try await service.provider()
        #expect(!consent.hasExplicitPermission())
        await #expect(throws: AIConfigError.self) { try await service.fetchAIConfiguration() }
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: "invalid")
        #expect(!consent.hasExplicitPermission())
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: provider.id)
        let grant = try #require(consent.currentGrant)
        #expect(provider.name == "Example AI")
        #expect(provider.host == "api.example.org")
        #expect(consent.permits(provider.id, grant: grant))
        #expect(!consent.permits(String(repeating: "b", count: 64), grant: grant))
        consent.recordConsentDecision(granted: false, suppressFutureLaunchPrompt: true)
        #expect(!consent.hasExplicitPermission())
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: provider.id)
        #expect(consent.currentGrant != grant)
        consent.reset()
        #expect(!consent.hasExplicitPermission())
    }

    @Test(arguments: ["temporary", "permanent", "change"]) @MainActor
    func acceptsOnlyTemporaryAccessForTheApprovedProvider(_ fixture: String) async throws {
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let consent = AIConsentManager(defaults: defaults)
        consent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: true, providerID: approvedProviderID)
        let grant = try #require(consent.currentGrant)
        let access = StoreAccess(transport: PrivateTransport(configuration: configuration(fixture))) { "test-proof" }
        let service = SecureAPIKeyService(access: access, consent: consent)
        if fixture == "temporary" {
            let result = try await service.fetchAIConfiguration()
            #expect(result.ticket == "lr-test")
            consent.reset()
            await #expect(throws: AIConfigError.self) { try await service.fetchAIConfiguration() }
        } else {
            await #expect(throws: AIConfigError.self) { try await service.fetchAIConfiguration() }
            #expect(await service.cache.cached(for: grant) == nil)
            if fixture == "change" {
                #expect(!consent.hasExplicitPermission())
                #expect(consent.isLaunchConsentPresented)
            }
        }
    }

    @Test
    func metricsAreOffUnlessExplicitlyEnabledAndRevocationPreventsSendingProof() async throws {
        let name = UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let access = StoreAccess(transport: PrivateTransport(configuration: configuration("metrics"))) {
            defaults.removeObject(forKey: UsageMetricsReporter.grantKey)
            return "test-proof"
        }
        let reporter = UsageMetricsReporter(defaults: defaults, access: access)
        #expect(!reporter.isEnabled)
        reporter.setEnabled(true)
        #expect(reporter.isEnabled)
        await #expect(throws: CancellationError.self) {
            let _: String = try await access.request(.metrics) { reporter.isEnabled }
        }
        #expect(!reporter.isEnabled)
        reporter.setEnabled(true)
        reporter.setEnabled(false)
        #expect(!reporter.isEnabled)
    }
}
