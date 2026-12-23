import AppTrackingTransparency
import Foundation
import GoogleMobileAds
import UIKit
import UserMessagingPlatform

enum AdRequestPolicy {
    // UMP may allow limited ads after refusal. This app requires affirmative
    // device-storage consent where GDPR applies, in addition to local opt-in.
    static func allowsRequests(
        optedIn: Bool,
        canRequestAds: Bool,
        status: ConsentStatus,
        gdprApplies: Bool,
        purposeConsents: String?
    ) -> Bool {
        guard optedIn, canRequestAds else { return false }
        if status == .notRequired { return !gdprApplies }
        // Our only regional form is the European message. "Obtained" also
        // includes a refusal. Missing or inconsistent flags must fail closed.
        return status == .obtained && gdprApplies && purposeConsents?.first == "1"
    }

    static func shouldRequestTracking(
        userInitiated: Bool,
        isActive: Bool,
        authorization: ATTrackingManager.AuthorizationStatus
    ) -> Bool {
        userInitiated && isActive && authorization == .notDetermined
    }

    @MainActor
    static func configure() {
        UserDefaults.standard.set(true, forKey: "gad_rdp")
        let config = MobileAds.shared.requestConfiguration
        config.setPublisherFirstPartyIDEnabled(false)
        config.publisherPrivacyPersonalizationState = .disabled
        config.coarseLocationCollectionEnabled = false
        config.maxAdContentRating = .general
    }

    static func request() -> Request {
        let request = Request()
        let extras = Extras()
        extras.additionalParameters = ["npa": "1", "rdp": "1"]
        request.register(extras)
        return request
    }
}

@MainActor
final class AdPrivacy: ObservableObject {
    static let shared = AdPrivacy()
    private static let declinedGoogleKey = "declinedGoogleAdStorage"

    @Published private(set) var choice: Bool
    @Published private(set) var googleDeclined: Bool
    @Published private(set) var trackingStatus = ATTrackingManager.trackingAuthorizationStatus
    @Published private(set) var isUpdating = false
    @Published private(set) var needsPrivacyOptions = false
    @Published private(set) var paused = false

    private var generation = 0
    private var checkedAtLaunch = false
    private var hasCurrentConsentInfo = false
    private var started = false

    private init() {
        let defaults = UserDefaults.standard
        choice = defaults.string(forKey: AdDisplayPolicy.supportKey) != nil
        googleDeclined = defaults.bool(forKey: Self.declinedGoogleKey)
        // Keep the withdrawal entry point reachable after relaunch, without
        // contacting Google while local permission is off.
        needsPrivacyOptions = defaults.bool(forKey: "IABTCF_gdprApplies")
    }

    func resumeIfNeeded() {
        guard choice, AppSettings.shared.offersAds, !checkedAtLaunch, !googleDeclined else { return }
        refresh()
    }

    func updateTrackingStatus() {
        let status = ATTrackingManager.trackingAuthorizationStatus
        guard trackingStatus != status else { return }
        trackingStatus = status
        guard !isUpdating, choice, !googleDeclined, AppSettings.shared.offersAds else { return }
        // Discard preloaded ads if permission changed in iOS Settings.
        refresh()
    }

    func choose(_ enabled: Bool) {
        guard choice != enabled else { return }
        suspendRequests()
        AdDisplayPolicy.setAdSupport(enabled)
        choice = enabled
        if enabled {
            refresh(manageOptions: googleDeclined && needsPrivacyOptions, userInitiated: true)
        } else {
            SkimmingModeService.shared.clearAdProgress()
            Task { await SecureAPIKeyService.shared.cache.clear() }
        }
    }

    func reset() {
        suspendRequests()
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: AdDisplayPolicy.supportKey)
        defaults.removeObject(forKey: Self.declinedGoogleKey)
        defaults.removeObject(forKey: "contextualAdvertisingPermissionV1")
        choice = false
        googleDeclined = false
        hasCurrentConsentInfo = false
        needsPrivacyOptions = false
    }

    func suspendRequests() {
        checkedAtLaunch = false
        generation += 1
        isUpdating = false
        paused = false
        AppSettings.shared.setAdRequestsAllowed(false)
        BannerAdPreloadManager.shared.resetCache()
        ReadingInterstitialManager.shared.resetLoadedAds()
    }

    /// A user can reopen preferences immediately after a cold start, before
    /// UMP has preloaded its form. Only retry that specific preloading error.
    private func presentOptions(generation current: Int) async throws {
        let backoffMilliseconds: [UInt64] = [350, 700, 1_400, 2_000, 2_500]
        for attempt in 0...backoffMilliseconds.count {
            guard current == generation, UIApplication.shared.applicationState == .active else {
                throw CancellationError()
            }
            do {
                try await ConsentForm.presentPrivacyOptionsForm(from: UIViewController.topMostViewController())
                return
            } catch let error as FormError where error.code == .unavailable && attempt < backoffMilliseconds.count {
                try await Task.sleep(nanoseconds: backoffMilliseconds[attempt] * 1_000_000)
            }
        }
    }

    func refresh(manageOptions: Bool = false, userInitiated: Bool = false) {
        guard !isUpdating, manageOptions || (choice && AppSettings.shared.offersAds) else { return }
        suspendRequests()
        isUpdating = true
        checkedAtLaunch = choice
        let current = generation

        Task {
            defer { if current == generation { isUpdating = false } }
            let info = ConsentInformation.shared
            do {
                if !manageOptions || !hasCurrentConsentInfo {
                    let parameters = RequestParameters()
                    #if DEBUG && targetEnvironment(simulator)
                    // The SDK marks simulators as test devices. Only run geography
                    // overrides in explicitly requested QA sessions.
                    if ProcessInfo.processInfo.arguments.contains("-LanReadConsentTestEEA") {
                        let debug = DebugSettings()
                        debug.geography = .EEA
                        parameters.debugSettings = debug
                    }
                    #endif
                    try await info.requestConsentInfoUpdate(with: parameters)
                    guard generation == current else { return }
                    hasCurrentConsentInfo = true
                    needsPrivacyOptions = info.privacyOptionsRequirementStatus == .required
                }
                // Never open a consent form over the library on launch or resume.
                if !userInitiated && info.consentStatus == .required {
                    paused = choice
                    return
                }
                if manageOptions && needsPrivacyOptions && info.consentStatus != .required {
                    try await presentOptions(generation: current)
                } else {
                    try await ConsentForm.loadAndPresentIfRequired(from: UIViewController.topMostViewController())
                }
                guard generation == current else { return }
                needsPrivacyOptions = info.privacyOptionsRequirementStatus == .required
                let defaults = UserDefaults.standard
                let gdprApplies = defaults.bool(forKey: "IABTCF_gdprApplies")
                let purposes = defaults.string(forKey: "IABTCF_PurposeConsents")
                if info.consentStatus == .obtained, gdprApplies, purposes?.first == "0" {
                    // A regional storage refusal stops Google ads, never the
                    // user's choice of ad-supported reading or access to AI.
                    googleDeclined = true
                    defaults.set(true, forKey: Self.declinedGoogleKey)
                    SkimmingModeService.shared.clearAdProgress()
                    return
                }
                guard AdRequestPolicy.allowsRequests(
                    optedIn: choice && AppSettings.shared.offersAds,
                    canRequestAds: info.canRequestAds,
                    status: info.consentStatus,
                    gdprApplies: gdprApplies,
                    purposeConsents: purposes
                ) else {
                    paused = choice
                    return
                }

                googleDeclined = false
                defaults.removeObject(forKey: Self.declinedGoogleKey)

                // Let UMP finish first. ATT only affects access to the IDFA.
                // A denial or restriction never blocks non-personalized ads.
                if AdRequestPolicy.shouldRequestTracking(
                    userInitiated: userInitiated,
                    isActive: UIApplication.shared.applicationState == .active,
                    authorization: ATTrackingManager.trackingAuthorizationStatus
                ) {
                    _ = await ATTrackingManager.requestTrackingAuthorization()
                }
                guard generation == current, choice, AppSettings.shared.offersAds, info.canRequestAds else { return }
                trackingStatus = ATTrackingManager.trackingAuthorizationStatus
                AdRequestPolicy.configure()
                if !started {
                    _ = await MobileAds.shared.start()
                    started = true
                }
                guard generation == current, choice, info.canRequestAds else { return }
                AppSettings.shared.setAdRequestsAllowed(true)
                BannerAdPreloadManager.shared.preloadSummaryBannerIfNeeded(trigger: "consent")
            } catch {
                guard generation == current else { return }
                paused = choice || manageOptions
                DebugLogger.warning("AdMob: consent flow unavailable, ad requests paused")
            }
        }
    }
}
