import Foundation
import StoreKit

/// Reading content, Apple proofs and service tickets must not be cached, sent with
/// cookies or forwarded to a different URL in response to a redirect.
final class PrivateTransport: NSObject, URLSessionTaskDelegate {
    static let shared = PrivateTransport()
    private let session: URLSession

    init(configuration: URLSessionConfiguration = .ephemeral) {
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: configuration)
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        guard let url = request.url, url.scheme == "https", url.host != nil,
              url.user == nil, url.password == nil else { throw URLError(.badURL) }
        try Task.checkCancellation()
        return try await session.data(for: request, delegate: self)
    }
}

struct StoreAccess {
    enum Purpose: String {
        case ai = "ai/ticket"
        case metrics
    }

    private struct Proof: Encodable {
        let signedAppTransaction: String
    }

    static let shared = StoreAccess()
    var transport: PrivateTransport = .shared
    var proof: () async throws -> String = {
        let result = try await AppTransaction.shared
        guard case .verified(let transaction) = result,
              transaction.bundleID == Bundle.main.bundleIdentifier else {
            throw URLError(.userAuthenticationRequired)
        }
        return result.jwsRepresentation
    }

    func request<Response: Decodable>(
        _ purpose: Purpose,
        permitted: () -> Bool
    ) async throws -> Response {
        guard permitted() else { throw CancellationError() }
        let baseURL = try SecureServerConfig.current().baseURL
        let transaction = try await proof()
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        var request = URLRequest(url: baseURL.appendingPathComponent("v2/ios/\(purpose.rawValue)"))
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.httpBody = try encoder.encode(Proof(signedAppTransaction: transaction))
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        guard permitted() else { throw CancellationError() }
        let (data, response) = try await transport.data(for: request)
        guard permitted(), (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(Response.self, from: data)
    }
}
