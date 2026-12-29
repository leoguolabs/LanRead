//
//  SecureServerConfig.swift
//  LanRead
//

import Foundation

struct SecureServerConfiguration {
    let baseURL: URL
}

enum SecureServerConfigError: LocalizedError {
    case missing(keys: [String])
    case invalidURL
    case insecureURL

    var errorDescription: String? {
        switch self {
        case .missing(let keys):
            let joined = keys.joined(separator: ", ")
            return String(format: NSLocalizedString("server.config.missing_format", comment: ""), joined)
        case .invalidURL:
            return NSLocalizedString("server.config.invalid_url", comment: "")
        case .insecureURL:
            return NSLocalizedString("server.config.requires_https", comment: "")
        }
    }
}

enum SecureServerConfig {
    static var discoverySiteURL: URL {
        if let separate = publicURL(for: "DiscoverySiteURL") { return separate }
        let base = publicURL(for: "SecureServerBaseURL") ?? URL(string: "https://isla-reader.top")!
        return base.appendingPathComponent("discover", isDirectory: true)
    }

    private static func publicURL(for key: String) -> URL? {
        let value = trimmedValue(for: key)
        guard let url = URL(string: value), url.host != nil,
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil,
              url.scheme == "https" || (url.scheme == "http" && !parseBool(trimmedValue(for: "SecureServerRequireTLS"), defaultValue: true))
        else { return nil }
        return url
    }

    static func current() throws -> SecureServerConfiguration {
        guard let baseURL = publicURL(for: "SecureServerBaseURL") else {
            throw SecureServerConfigError.invalidURL
        }
        guard baseURL.scheme == "https", baseURL.port == nil || baseURL.port == 443 else {
            throw SecureServerConfigError.insecureURL
        }
        return SecureServerConfiguration(baseURL: baseURL)
    }

    private static func parseBool(_ value: String, defaultValue: Bool) -> Bool {
        guard !value.isEmpty else { return defaultValue }
        let lowered = value.lowercased()
        return lowered == "1" || lowered == "true" || lowered == "yes"
    }

    private static func trimmedValue(for infoPlistKey: String) -> String {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: infoPlistKey) as? String else {
            return ""
        }

        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        if value.hasPrefix("$(") {
            return ""
        }

        return value.replacingOccurrences(of: "\\/", with: "/")
    }
}
