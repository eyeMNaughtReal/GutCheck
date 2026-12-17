import Foundation

private final class FoodLookupRedirectGuard: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

/// Prevent persistent URL caches/cookies and credential-bearing redirects.
/// The provider still sees the request and may retain its own logs.
enum FoodLookupTransport {
    static func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        let allowedHosts: Set<String> = ["api.nal.usda.gov", "world.openfoodfacts.org"]
        guard let url = request.url, url.scheme == "https",
              let host = url.host, allowedHosts.contains(host),
              url.user == nil, url.password == nil else {
            throw URLError(.unsupportedURL)
        }
        let provider: ExternalLookupProvider = host == "api.nal.usda.gov" ? .usda : .openFoodFacts
        guard provider.isAllowed() else { throw ExternalLookupConsentError.disabled }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        let session = URLSession(configuration: configuration,
            delegate: FoodLookupRedirectGuard(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        var outgoing = request
        if host == "world.openfoodfacts.org" {
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "development"
            outgoing.setValue("GutCheck/\(version) (gutcheckapp@protonmail.com)", forHTTPHeaderField: "User-Agent")
        }
        try Task.checkCancellation()
        guard provider.isAllowed() else { throw ExternalLookupConsentError.disabled }
        let (data, response) = try await session.data(for: outgoing)
        guard provider.isAllowed() else { throw ExternalLookupConsentError.disabled }
        guard response.url?.host == host, response.url?.scheme == "https" else {
            throw URLError(.redirectToNonExistentLocation)
        }
        return (data, response)
    }
}
