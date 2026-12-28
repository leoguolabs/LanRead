//
//  AdMobManager.swift
//  LanRead
//
//  Created by AI Assistant on 2025/3/4.
//

import Foundation
import GoogleMobileAds
import SwiftUI
import UIKit

private enum AdLoadPlacement: String {
    case banner = "admob_banner_load"
    case interstitial = "admob_interstitial_load"
}

private enum AdLoadMetricsRecorder {
    static func record(_ placement: AdLoadPlacement, statusCode: Int) {
        UsageMetricsReporter.shared.record(
            interface: placement.rawValue,
            statusCode: statusCode,
            latencyMs: 0,
            requestBytes: 0,
            source: .ads
        )
    }
}

private enum AdMobInfoPlistKey: String {
    case banner = "AdMobBannerAdUnitID"
    case interstitial = "AdMobInterstitialAdUnitID"
}

enum AdMobRuntimeConfiguration {
    static func normalizedAdUnitID(from rawValue: String) -> String {
        var value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)

        while let quote = value.first, value.last == quote, (quote == "\"" || quote == "'") {
            value = String(value.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return value.replacingOccurrences(of: "\\/", with: "/")
    }

    static func isAdMobAppID(_ value: String) -> Bool {
        value.range(of: #"^ca-app-pub-\d{16}~\d+$"#, options: .regularExpression) != nil
    }

    static func isWellFormedAdUnitID(_ value: String) -> Bool {
        value.range(of: #"^ca-app-pub-\d{16}/\d{10}$"#, options: .regularExpression) != nil
    }

    static func parseBooleanFlag(_ rawValue: String?) -> Bool {
        guard let rawValue else { return false }

        let value = rawValue.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if value.isEmpty || value.hasPrefix("$(") {
            return false
        }

        switch value {
        case "1", "true", "yes", "on":
            return true
        case "0", "false", "no", "off":
            return false
        default:
            DebugLogger.warning("AdMob: 无法解析布尔开关值 \(rawValue)，将按 false 处理")
            return false
        }
    }

    static func isRequestTypeMismatch(_ error: NSError) -> Bool {
        error.domain == "com.google.admob"
            && error.code == 0
            && error.localizedDescription.localizedCaseInsensitiveContains("Cannot determine request type")
    }

    static func redactedAdUnitID(_ value: String) -> String {
        guard let slashIndex = value.lastIndex(of: "/") else {
            return value
        }

        let publisherPrefix = value[..<value.index(after: slashIndex)]
        let suffix = value.suffix(4)
        return "\(publisherPrefix)****\(suffix)"
    }
}

enum AdMobAdUnitIDs {
    static var fixedBanner: String? {
        resolvedID(for: .banner)
    }

    static var interstitial: String? {
        resolvedID(for: .interstitial)
    }

    private static func resolvedID(for infoPlistKey: AdMobInfoPlistKey) -> String? {
        guard AppSettings.shared.areAdsEnabled else {
            DebugLogger.info("AdMob: 广告已关闭，跳过读取广告位 \(infoPlistKey.rawValue)")
            return nil
        }

        #if DEBUG
        switch infoPlistKey {
        case .banner: return "ca-app-pub-3940256099942544/2934735716"
        case .interstitial: return "ca-app-pub-3940256099942544/4411468910"
        }
        #else
        guard let raw = Bundle.main.object(forInfoDictionaryKey: infoPlistKey.rawValue) as? String else {
            DebugLogger.warning("AdMob: Info.plist 缺少键 \(infoPlistKey.rawValue)，已跳过广告请求")
            return nil
        }

        let value = AdMobRuntimeConfiguration.normalizedAdUnitID(from: raw)

        if value.isEmpty {
            DebugLogger.warning("AdMob: \(infoPlistKey.rawValue) 为空，已跳过广告请求")
            return nil
        }

        if value.hasPrefix("$(") {
            DebugLogger.warning("AdMob: \(infoPlistKey.rawValue) 未通过 xcconfig 替换，已跳过广告请求")
            return nil
        }

        if AdMobRuntimeConfiguration.isAdMobAppID(value) {
            DebugLogger.warning("AdMob: \(infoPlistKey.rawValue) 看起来是 App ID 而不是广告位 ID，已跳过广告请求")
            return nil
        }

        if !AdMobRuntimeConfiguration.isWellFormedAdUnitID(value) {
            DebugLogger.warning("AdMob: \(infoPlistKey.rawValue) 格式非法 (\(value))，已跳过广告请求")
            return nil
        }

        // Google 官方测试广告位 ID，发布不可使用
        if value.contains("ca-app-pub-3940256099942544") {
            DebugLogger.warning("AdMob: \(infoPlistKey.rawValue) 为测试广告位 ID，发布版禁用广告请求")
            return nil
        }

        return value
        #endif
    }
}

enum BannerAdPlacement: String {
    case summary = "summary"
}

@MainActor
final class BannerAdPreloadManager {
    static let shared = BannerAdPreloadManager()

    private struct CacheKey: Hashable {
        let adUnitID: String
        let placement: BannerAdPlacement
    }

    private struct CachedBanner {
        let bannerView: BannerView
        let cachedAt: Date
    }

    private let cacheTTL: TimeInterval = 55 * 60
    private var cachedBanners: [CacheKey: CachedBanner] = [:]
    // The SDK holds the delegate weakly. Retain both objects until the
    // matching request finishes or the reader turns ads off.
    private var pending: [CacheKey: PreloadDelegate] = [:]

    private init() {}

    func preloadSummaryBannerIfNeeded(trigger: String) {
        guard AppSettings.shared.areAdsEnabled else {
            resetCache()
            return
        }
        guard let adUnitID = AdMobAdUnitIDs.fixedBanner else { return }
        preloadBannerIfNeeded(adUnitID: adUnitID, placement: .summary, trigger: trigger)
    }

    func takePreloadedBanner(adUnitID: String, placement: BannerAdPlacement) -> BannerView? {
        guard AppSettings.shared.areAdsEnabled else { return nil }
        pruneExpiredCache(now: Date())
        let key = CacheKey(adUnitID: adUnitID, placement: placement)
        guard let cached = cachedBanners.removeValue(forKey: key) else { return nil }
        cached.bannerView.delegate = nil
        cached.bannerView.rootViewController = UIViewController.topMostViewController()
        DebugLogger.info(
            "AdMob: Consume preloaded banner placement=\(placement.rawValue) adUnitID=\(AdMobRuntimeConfiguration.redactedAdUnitID(adUnitID))"
        )
        return cached.bannerView
    }

    private func preloadBannerIfNeeded(adUnitID: String, placement: BannerAdPlacement, trigger: String) {
        pruneExpiredCache(now: Date())
        let key = CacheKey(adUnitID: adUnitID, placement: placement)

        if cachedBanners[key] != nil || pending[key] != nil {
            return
        }

        let bannerView = BannerView(adSize: AdSizeBanner)
        bannerView.adUnitID = adUnitID
        bannerView.rootViewController = UIViewController.topMostViewController()

        let preloadDelegate = PreloadDelegate(key: key, owner: self, bannerView: bannerView)
        pending[key] = preloadDelegate
        bannerView.delegate = preloadDelegate

        DebugLogger.info(
            "AdMob: Start preloading banner placement=\(placement.rawValue), trigger=\(trigger), adUnitID=\(AdMobRuntimeConfiguration.redactedAdUnitID(adUnitID))"
        )
        bannerView.load(AdRequestPolicy.request())
    }

    private func handlePreloadSuccess(for key: CacheKey, bannerView: BannerView) {
        guard AppSettings.shared.areAdsEnabled, pending[key]?.bannerView === bannerView else { return }
        pending[key] = nil
        bannerView.delegate = nil
        cachedBanners[key] = CachedBanner(
            bannerView: bannerView,
            cachedAt: Date()
        )

        DebugLogger.success(
            "AdMob: Banner preloaded placement=\(key.placement.rawValue), adUnitID=\(AdMobRuntimeConfiguration.redactedAdUnitID(key.adUnitID))"
        )
        AdLoadMetricsRecorder.record(.banner, statusCode: 200)
    }

    private func handlePreloadFailure(for key: CacheKey, bannerView: BannerView, error: NSError) {
        guard AppSettings.shared.areAdsEnabled, pending[key]?.bannerView === bannerView else { return }
        pending[key] = nil
        cachedBanners.removeValue(forKey: key)
        bannerView.delegate = nil

        DebugLogger.error(
            "AdMob: Banner preload failed placement=\(key.placement.rawValue), adUnitID=\(AdMobRuntimeConfiguration.redactedAdUnitID(key.adUnitID)), code=\(error.code)"
        )
        AdLoadMetricsRecorder.record(.banner, statusCode: error.code)
    }

    private func pruneExpiredCache(now: Date) {
        let expiredKeys = cachedBanners.compactMap { key, cached -> CacheKey? in
            guard now.timeIntervalSince(cached.cachedAt) >= cacheTTL else { return nil }
            return key
        }

        for key in expiredKeys {
            cachedBanners[key]?.bannerView.delegate = nil
            cachedBanners.removeValue(forKey: key)
            DebugLogger.info("AdMob: Drop expired preloaded banner placement=\(key.placement.rawValue)")
        }
    }

    func resetCache() {
        for cached in cachedBanners.values {
            cached.bannerView.delegate = nil
        }
        cachedBanners.removeAll()
        for request in pending.values {
            request.bannerView.delegate = nil
            request.bannerView.rootViewController = nil
        }
        pending.removeAll()
    }

    @MainActor
    private final class PreloadDelegate: NSObject, BannerViewDelegate {
        private let key: CacheKey
        private weak var owner: BannerAdPreloadManager?

        let bannerView: BannerView

        init(key: CacheKey, owner: BannerAdPreloadManager, bannerView: BannerView) {
            self.key = key
            self.owner = owner
            self.bannerView = bannerView
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            owner?.handlePreloadSuccess(for: key, bannerView: bannerView)
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: any Error) {
            owner?.handlePreloadFailure(for: key, bannerView: bannerView, error: error as NSError)
        }
    }
}

struct BannerAdView: UIViewRepresentable {
    let adUnitID: String
    let placement: BannerAdPlacement?

    init(adUnitID: String, placement: BannerAdPlacement? = nil) {
        self.adUnitID = adUnitID
        self.placement = placement
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    static func dismantleUIView(_ uiView: BannerView, coordinator: Coordinator) {
        uiView.delegate = nil
        uiView.rootViewController = nil
    }

    func makeUIView(context: Context) -> BannerView {
        guard AppSettings.shared.areAdsEnabled else { return BannerView(adSize: AdSizeBanner) }
        if let placement,
           let preloadedBanner = BannerAdPreloadManager.shared.takePreloadedBanner(
               adUnitID: adUnitID,
               placement: placement
           ) {
            preloadedBanner.delegate = context.coordinator
            preloadedBanner.rootViewController = UIViewController.topMostViewController()
            return preloadedBanner
        }

        let bannerView = BannerView(adSize: AdSizeBanner)
        bannerView.adUnitID = adUnitID
        bannerView.delegate = context.coordinator
        bannerView.rootViewController = UIViewController.topMostViewController()
        DebugLogger.info("AdMob: Start loading banner adUnitID=\(AdMobRuntimeConfiguration.redactedAdUnitID(adUnitID))")
        bannerView.load(AdRequestPolicy.request())
        return bannerView
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        guard AppSettings.shared.areAdsEnabled else { return }
        uiView.rootViewController = UIViewController.topMostViewController()
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            DebugLogger.success("AdMob: Banner ad loaded")
            AdLoadMetricsRecorder.record(.banner, statusCode: 200)
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: any Error) {
            let nsError = error as NSError
            DebugLogger.error("AdMob: Banner failed to load - adUnitID=\(bannerView.adUnitID ?? "nil") adSize=\(bannerView.adSize.size), code=\(nsError.code)")

            if AdMobRuntimeConfiguration.isRequestTypeMismatch(nsError) {
                DebugLogger.warning("AdMob: Banner 广告位与 banner 请求类型不匹配，请检查 Xcode Cloud 中的 AdMobBannerAdUnitID")
            }

            AdLoadMetricsRecorder.record(.banner, statusCode: nsError.code)
        }
    }
}

enum ReadingInterstitialAvailability {
    case ready
    case loading
    case notReady
}

enum ReadingInterstitialPresentationResult {
    case presented
    case skippedNotReady
    case skippedNoTopViewController
}

@MainActor
final class ReadingInterstitialManager: NSObject, FullScreenContentDelegate {
    static let shared = ReadingInterstitialManager()

    private var loaded: InterstitialAd?
    private var loadedAt: Date?
    private var loading = false
    private var generation = 0
    private var presenting = false

    func loadAd() {
        guard AppSettings.shared.areAdsEnabled else {
            resetLoadedAds()
            return
        }
        discardExpiredAd()
        guard loaded == nil, !loading, !presenting, let unit = AdMobAdUnitIDs.interstitial else { return }
        loading = true
        let current = generation
        Task {
            defer { if generation == current { loading = false } }
            do {
                guard current == generation, AppSettings.shared.areAdsEnabled else { return }
                let ad = try await InterstitialAd.load(with: unit, request: AdRequestPolicy.request())
                guard current == generation, AppSettings.shared.areAdsEnabled else { return }
                ad.fullScreenContentDelegate = self
                loaded = ad
                loadedAt = Date()
                AdLoadMetricsRecorder.record(.interstitial, statusCode: 200)
            } catch {
                guard current == generation, AppSettings.shared.areAdsEnabled else { return }
                AdLoadMetricsRecorder.record(.interstitial, statusCode: (error as NSError).code)
            }
        }
    }

    func availabilityStatus() -> ReadingInterstitialAvailability {
        guard AppSettings.shared.areAdsEnabled else { return .notReady }
        discardExpiredAd()
        if loaded != nil { return .ready }
        return loading ? .loading : .notReady
    }

    @discardableResult
    func presentFromTopControllerIfAvailable() -> ReadingInterstitialPresentationResult {
        guard AppSettings.shared.areAdsEnabled, !presenting else { return .skippedNotReady }
        discardExpiredAd()
        guard let ad = loaded else {
            loadAd()
            return .skippedNotReady
        }
        guard let controller = UIViewController.topMostViewController() else {
            return .skippedNoTopViewController
        }
        do {
            try ad.canPresent(from: controller)
            presenting = true
            loaded = nil
            ad.present(from: controller)
            return .presented
        } catch {
            resetLoadedAds()
            return .skippedNotReady
        }
    }

    private func discardExpiredAd() {
        if loaded != nil, let loadedAt, Date().timeIntervalSince(loadedAt) >= 55 * 60 {
            resetLoadedAds()
        }
    }

    func resetLoadedAds() {
        generation += 1
        loaded?.fullScreenContentDelegate = nil
        loaded = nil
        loadedAt = nil
        loading = false
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: any Error) {
        presenting = false
        loadAd()
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        presenting = false
        loadAd()
    }
}

extension UIViewController {
    static func topMostViewController(base: UIViewController? = UIViewController.activeRootViewController()) -> UIViewController? {
        if let navigationController = base as? UINavigationController {
            return topMostViewController(base: navigationController.visibleViewController)
        }
        if let tabController = base as? UITabBarController {
            return topMostViewController(base: tabController.selectedViewController)
        }
        if let presented = base?.presentedViewController {
            return topMostViewController(base: presented)
        }
        return base
    }

    private static func activeRootViewController() -> UIViewController? {
        let foregroundScenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }

        for scene in foregroundScenes {
            if let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController {
                return root
            }
        }
        return nil
    }
}
