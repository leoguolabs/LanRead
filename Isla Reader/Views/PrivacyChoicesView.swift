import SwiftUI

/// Never submit a pending passage just because the reader changed a preference.
struct OnlineAIAccessView: View {
    let onContinue: () -> Void
    @State private var showingSettings = false
    @State private var reason = AIConsentManager.shared.accessError

    var body: some View {
        VStack(spacing: 14) {
            if let reason {
                Text(reason.localizedDescription)
                    .foregroundStyle(LanReadColors.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button("ai.access.settings") { showingSettings = true }
                    .accessibilityIdentifier("ai.access.settings")
                    .buttonStyle(.bordered)
            } else {
                Button("ai.access.continue", action: onContinue)
                    .accessibilityIdentifier("ai.access.continue")
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(LanReadColors.paper)
                    .tint(LanReadColors.accent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .sheet(isPresented: $showingSettings, onDismiss: {
            reason = AIConsentManager.shared.accessError
        }) {
            NavigationStack {
                PrivacyChoicesView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("common.done") { showingSettings = false }
                        }
                    }
            }
        }
    }
}

struct PrivacyChoicesView: View {
    @ObservedObject private var privacy = AdPrivacy.shared
    @ObservedObject private var settings = AppSettings.shared
    @AppStorage(UsageMetricsReporter.grantKey) private var metricsGrant: String?
    @ObservedObject private var aiConsent = AIConsentManager.shared
    @State private var showingAIConsent = false

    var body: some View {
        List {
            if settings.offersAds || privacy.choice || privacy.needsPrivacyOptions {
                Section {
                    if settings.offersAds {
                        Toggle("privacy.ads.allow", isOn: Binding(
                            get: { privacy.choice },
                            set: { privacy.choose($0) }
                        ))
                        .accessibilityIdentifier("privacy.ads.toggle")
                        Text("privacy.ads.explanation")
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("privacy.ads.details").font(.footnote)
                            .foregroundStyle(LanReadColors.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if privacy.choice && privacy.googleDeclined {
                        Text("privacy.ads.on_device").font(.footnote)
                            .accessibilityIdentifier("privacy.ads.on_device")
                    }
                    if privacy.isUpdating {
                        ProgressView("privacy.ads.checking")
                    }
                    if privacy.needsPrivacyOptions {
                        Button("privacy.ads.options") { privacy.refresh(manageOptions: true, userInitiated: true) }
                            .disabled(privacy.isUpdating)
                            .accessibilityIdentifier("privacy.ads.options")
                    }
                    if privacy.paused {
                        Text("privacy.ads.paused").font(.footnote)
                        Button("ai.summary.error.retry") {
                            privacy.refresh(manageOptions: privacy.needsPrivacyOptions, userInitiated: true)
                        }
                    }
                    AdReportLink()
                } header: {
                    Text("privacy.ads.title")
                }
                .listRowBackground(LanReadColors.surface)
            }

            Section {
                Button { showingAIConsent = true } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("settings.ai_privacy.manage_title")
                        Text(LocalizedStringKey(aiConsent.isPermissionGranted()
                             ? "settings.ai_privacy.status_allowed" : "settings.ai_privacy.status_not_allowed"))
                            .font(.caption)
                            .foregroundStyle(LanReadColors.secondary)
                    }
                }
                .accessibilityIdentifier("privacy.ai.manage")
                .disabled(privacy.isUpdating)
            } header: {
                Text("settings.ai_privacy.section")
            }
            .listRowBackground(LanReadColors.surface)

            Section {
                Toggle("privacy.metrics.title", isOn: Binding(
                    get: { metricsGrant != nil },
                    set: { UsageMetricsReporter.shared.setEnabled($0) }
                ))
                .accessibilityIdentifier("privacy.metrics.toggle")
                Text("privacy.metrics.detail").font(.subheadline)
            }
            .listRowBackground(LanReadColors.surface)

            Section {
                Link("app.privacy_policy", destination: settings.language.privacyPolicyURL)
            }
            .listRowBackground(LanReadColors.surface)
        }
        .sheet(isPresented: $showingAIConsent) {
            AIPrivacyLaunchConsentSheet(
                onAllow: { dontShowAgain, host in
                    aiConsent.recordConsentDecision(granted: true, suppressFutureLaunchPrompt: dontShowAgain, host: host)
                    showingAIConsent = false
                },
                onDecline: { dontShowAgain in
                    aiConsent.recordConsentDecision(granted: false, suppressFutureLaunchPrompt: dontShowAgain)
                    showingAIConsent = false
                }
            )
        }
        .navigationTitle("privacy.choices.title")
        .navigationBarTitleDisplayMode(.inline)
        .tint(LanReadColors.accent)
        .scrollContentBackground(.hidden)
        .lanReadPage()
    }
}

private struct AdReportLink: View {
    private var mail: URL {
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = GuideRights.email
        parts.queryItems = [
            URLQueryItem(name: "subject", value: NSLocalizedString("privacy.ads.report", comment: "")),
            URLQueryItem(name: "body", value: NSLocalizedString("privacy.ads.report_body", comment: ""))
        ]
        return parts.url ?? URL(string: "mailto:\(GuideRights.email)")!
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Link(destination: mail) {
                Label("privacy.ads.report", systemImage: "flag")
            }
            .accessibilityIdentifier("privacy.ads.report")
            Text(GuideRights.email)
                .font(.footnote)
                .textSelection(.enabled)
                .foregroundStyle(LanReadColors.secondary)
        }
    }
}

/// Built-in promotion with no network request, identifier or analytics event.
struct ReadingAdBanner: View {
    var placement: BannerAdPlacement?
    var localOnly = false
    @ObservedObject private var privacy = AdPrivacy.shared
    @ObservedObject private var settings = AppSettings.shared
    @State private var showOptions = false

    var body: some View {
        if settings.offersAds && privacy.choice && (!localOnly || !settings.areAdsEnabled) {
            VStack(spacing: 6) {
                if settings.areAdsEnabled, let adUnitID = AdMobAdUnitIDs.fixedBanner {
                    BannerAdView(adUnitID: adUnitID, placement: placement)
                        .frame(width: 320, height: 50)
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "point.3.connected.trianglepath.dotted")
                            .font(.title2)
                            .foregroundStyle(LanReadColors.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("privacy.ads.house_label").font(.caption2.bold())
                            Text("privacy.ads.house_message").font(.footnote)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: 340, alignment: .leading)
                    .background(LanReadColors.selection, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("privacy.ads.house")
                }
                Button("privacy.ads.about") { showOptions = true }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(LanReadColors.secondary)
                    .padding(.vertical, 6)
            }
            .sheet(isPresented: $showOptions) {
                NavigationStack {
                    PrivacyChoicesView()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("common.done") { showOptions = false }
                            }
                        }
                }
            }
        }
    }
}
