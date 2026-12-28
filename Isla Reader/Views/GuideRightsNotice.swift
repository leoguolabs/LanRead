import SwiftUI

/// Shared by the SwiftUI guide pages and the HTML chapter reader.
struct GuideRights {
    static let email = "support@isla-reader.top"

    let copy: BooklistCopy
    let title: String
    let author: String?
    let workID: String?
    let language: String?
    var read: String? = nil
    var chapterTitle: String? = nil
    var summary: String? = nil

    var freeGuide: (source: FreeGuidePolicy.Source, notice: FreeGuidePolicy.Notice)? {
        guard let workID, let policy = FreeGuidePolicy.credits(for: workID, summary: summary),
              let source = policy.works[workID],
              let notice = policy.messages[language ?? copy.language.resolved().rawValue] ?? policy.messages["en"]
        else { return nil }
        return (source, notice)
    }

    var notice: String {
        copy["guideRightsNotice"] + " " + copy["guideRightsRequest"]
    }

    var report: String { copy["guideRightsReport"] }

    var mailURL: URL {
        var lines = [title, author, chapterTitle].compactMap { $0 }.filter { !$0.isEmpty }
        if let workID {
            var page = URLComponents(url: SecureServerConfig.discoverySiteURL, resolvingAgainstBaseURL: false)
            var items = [URLQueryItem(name: "ui", value: copy.language.resolved().rawValue),
                         URLQueryItem(name: "book", value: workID)]
            if let language { items.append(URLQueryItem(name: "lang", value: language)) }
            if let read { items.append(URLQueryItem(name: "read", value: read)) }
            page?.queryItems = items
            if let url = page?.url { lines.append(url.absoluteString) }
        } else if let language {
            lines.append(language)
        }

        let subject = (report + " · " + title).components(separatedBy: .newlines).joined(separator: " ")
        var mail = URLComponents()
        mail.scheme = "mailto"
        mail.path = Self.email
        mail.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: lines.joined(separator: "\r\n"))
        ]
        // Some mail clients treat literal plus signs in titles such as C++ as spaces.
        mail.percentEncodedQuery = mail.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return mail.url ?? URL(string: "mailto:" + Self.email)!
    }
}

struct GuideRightsNotice: View {
    let rights: GuideRights

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            if let guide = rights.freeGuide {
                Text(verbatim: guide.notice.access).fontWeight(.semibold)
                    .accessibilityIdentifier("recommendations.freeGuide")
                Text(verbatim: guide.notice.changes)
                Text(verbatim: guide.source.credit)
                Link(destination: guide.source.sourceURL) { Text(verbatim: guide.source.title) }
                if guide.source.license.contains("-SA ") {
                    Text(verbatim: guide.notice.shareAlike)
                }
                Link(destination: guide.source.licenseURL) { Text(verbatim: guide.source.license) }
            }
            Text(verbatim: rights.notice)
                .foregroundStyle(LanReadColors.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: rights.mailURL) {
                VStack(alignment: .leading, spacing: 3) {
                    Label(rights.report, systemImage: "envelope")
                        .fontWeight(.semibold)
                    Text(verbatim: GuideRights.email)
                }
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44, alignment: .leading)
            }
            .accessibilityIdentifier("recommendations.copyright.report")
        }
        .font(.footnote)
    }
}
