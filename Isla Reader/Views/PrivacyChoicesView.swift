import SwiftUI

/// The library stays usable without choosing either option. No consent SDK or
/// ad request runs while this choice is unanswered.
struct LibraryAdChoice: View {
    @ObservedObject private var privacy = AdPrivacy.shared
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        if settings.offersAds && privacy.choice == nil {
            VStack(alignment: .leading, spacing: 8) {
                Text("privacy.ads.intro")
                    .font(.footnote)
                    .foregroundStyle(LanReadColors.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    Button("privacy.ads.decline") { privacy.choose(false) }
                        .accessibilityIdentifier("privacy.ads.decline")
                    Button("privacy.ads.allow") { privacy.choose(true) }
                        .accessibilityIdentifier("privacy.ads.allow")
                    Spacer(minLength: 0)
                    Link(destination: settings.language.privacyPolicyURL) {
                        Image(systemName: "hand.raised")
                            .frame(width: 38, height: 38)
                    }
                    .accessibilityLabel(Text("app.privacy_policy"))
                }
                .buttonStyle(.bordered)
                .font(.subheadline.weight(.medium))
                .tint(LanReadColors.accent)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: 620)
            .background(LanReadColors.surface, in: RoundedRectangle(cornerRadius: 18))
            .padding(.horizontal, 12)
        }
    }
}

struct PrivacyChoicesView: View {
    @ObservedObject private var privacy = AdPrivacy.shared
    @ObservedObject private var settings = AppSettings.shared
    @AppStorage(UsageMetricsReporter.grantKey) private var metricsGrant: String?

    var body: some View {
        List {
            if settings.offersAds || privacy.choice == true || privacy.needsPrivacyOptions {
                Section {
                    Text("privacy.ads.explanation").font(.subheadline)
                    Toggle("privacy.ads.allow", isOn: Binding(
                        get: { privacy.choice == true },
                        set: { privacy.choose($0) }
                    ))
                    .accessibilityIdentifier("privacy.ads.toggle")
                    if privacy.isUpdating {
                        ProgressView("privacy.ads.checking")
                    }
                    if privacy.needsPrivacyOptions {
                        Button("privacy.ads.options") { privacy.refresh(manageOptions: true) }
                            .disabled(privacy.isUpdating)
                            .accessibilityIdentifier("privacy.ads.options")
                    }
                    if privacy.paused {
                        Text("privacy.ads.paused").font(.footnote)
                        Button("ai.summary.error.retry") {
                            privacy.refresh(manageOptions: privacy.needsPrivacyOptions)
                        }
                    }
                    AdReportLink()
                } header: {
                    Text("privacy.ads.title")
                }
                .listRowBackground(LanReadColors.surface)
            }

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

struct ReadingAdBanner: View {
    let adUnitID: String
    var placement: BannerAdPlacement?
    @State private var showOptions = false

    var body: some View {
        VStack(spacing: 6) {
            BannerAdView(adUnitID: adUnitID, placement: placement)
                .frame(width: 320, height: 50)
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
