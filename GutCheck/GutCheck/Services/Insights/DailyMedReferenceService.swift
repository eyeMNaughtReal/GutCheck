import Foundation

/// A search result is a candidate product label, never a confirmed medication match.
struct DailyMedLabel: Decodable, Identifiable, Equatable {
    let setid: UUID
    let title: String
    let publishedDate: String
    let splVersion: String
    var id: UUID { setid }

    enum CodingKeys: String, CodingKey {
        case setid, title
        case publishedDate = "published_date"
        case splVersion = "spl_version"
    }

    var sourceURL: URL? {
#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
        if splVersion == "Example" { return nil }
#endif
        var components = URLComponents()
        components.scheme = "https"
        components.host = "dailymed.nlm.nih.gov"
        components.path = "/dailymed/drugInfo.cfm"
        components.queryItems = [URLQueryItem(name: "setid", value: setid.uuidString.lowercased())]
        return components.url
    }
}

struct DailyMedSearchPage: Decodable, Equatable {
    struct Metadata: Decodable, Equatable {
        let currentPage: String
        let totalPages: String
        enum CodingKeys: String, CodingKey {
            case currentPage = "current_page"
            case totalPages = "total_pages"
        }
    }
    let metadata: Metadata
    let data: [DailyMedLabel]

    var hasMore: Bool {
        guard let current = Int(metadata.currentPage), let total = Int(metadata.totalPages) else { return false }
        return current < total
    }
}

enum DailyMedReferenceError: LocalizedError {
    case invalidQuery, invalidResponse, serverUnavailable, invalidPage

    var errorDescription: String? {
        switch self {
        case .invalidQuery: return "Enter a medication name, up to 120 characters."
        case .invalidResponse: return "The medication reference returned an unexpected response."
        case .serverUnavailable: return "DailyMed is unavailable right now. Your journal remains available."
        case .invalidPage: return "This search page is unavailable."
        }
    }
}

private final class RejectRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

enum DailyMedReferenceService {
    /// A user-submitted drug name and pagination parameters leave the device on search.
    /// Section retrieval sends the explicitly selected public product set ID.
    /// No profile identifiers, history, symptom records or dose details are sent.
    static func searchURL(name: String, page: Int = 1) throws -> URL {
        let query = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, query.count <= 120,
              !query.unicodeScalars.contains(where: { CharacterSet.controlCharacters.contains($0) })
        else { throw DailyMedReferenceError.invalidQuery }
        guard page > 0 else { throw DailyMedReferenceError.invalidPage }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "dailymed.nlm.nih.gov"
        components.path = "/dailymed/services/v2/spls.json"
        components.queryItems = [
            URLQueryItem(name: "drug_name", value: query),
            URLQueryItem(name: "pagesize", value: "20"),
            URLQueryItem(name: "page", value: String(page))
        ]
        // Form-style query decoders may interpret a literal plus as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else { throw DailyMedReferenceError.invalidQuery }
        return url
    }

    static func search(name: String, page: Int = 1) async throws -> DailyMedSearchPage {
        let url = try searchURL(name: name, page: page)
        let data = try await fetch(url, maximumBytes: 2_000_000)
        return try JSONDecoder().decode(DailyMedSearchPage.self, from: data)
    }

    static func labelSections(for label: DailyMedLabel) async throws -> DailyMedSectionDocument {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "dailymed.nlm.nih.gov"
        components.path = "/dailymed/services/v2/spls/\(label.setid.uuidString.lowercased()).xml"
        guard let url = components.url else { throw DailyMedReferenceError.invalidResponse }
        let data = try await fetch(url, maximumBytes: 8_000_000)
        return try DailyMedSectionDocument.parse(data, expectedSetID: label.setid, expectedVersion: label.splVersion)
    }

    private static func fetch(_ url: URL, maximumBytes: Int) async throws -> Data {
        guard ExternalLookupProvider.dailyMed.canLookup else { throw ExternalLookupConsentError.disabled }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCredentialStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        let session = URLSession(configuration: configuration, delegate: RejectRedirects(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        try Task.checkCancellation()
        guard ExternalLookupProvider.dailyMed.canLookup else { throw ExternalLookupConsentError.disabled }
        let (data, response) = try await session.data(from: url)
        guard ExternalLookupProvider.dailyMed.canLookup else { throw ExternalLookupConsentError.disabled }
        guard let http = response as? HTTPURLResponse,
              http.url?.scheme == "https", http.url?.host == "dailymed.nlm.nih.gov"
        else { throw DailyMedReferenceError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw DailyMedReferenceError.serverUnavailable }
        guard data.count <= maximumBytes else { throw DailyMedReferenceError.invalidResponse }
        return data
    }
}
