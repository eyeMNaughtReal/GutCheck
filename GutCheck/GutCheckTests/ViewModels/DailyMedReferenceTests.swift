import Foundation
import Testing
@testable import GutCheck

@MainActor
struct DailyMedReferenceTests {
    @Test func queryIsEncodedAsOneParameter() throws {
        let url = try DailyMedReferenceService.searchURL(name: " Test & drug + name ", page: 2)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.scheme == "https")
        #expect(components.host == "dailymed.nlm.nih.gov")
        #expect(components.path == "/dailymed/services/v2/spls.json")
        #expect(components.queryItems?.count == 3)
        #expect(components.queryItems?.first { $0.name == "drug_name" }?.value == "Test & drug + name")
        #expect(components.queryItems?.first { $0.name == "page" }?.value == "2")
    }

    @Test func invalidQueriesDoNotProduceURLs() {
        #expect(throws: DailyMedReferenceError.self) { try DailyMedReferenceService.searchURL(name: " ") }
        #expect(throws: DailyMedReferenceError.self) { try DailyMedReferenceService.searchURL(name: "a", page: 0) }
        #expect(throws: DailyMedReferenceError.self) { try DailyMedReferenceService.searchURL(name: String(repeating: "x", count: 121)) }
    }

    @Test func parsesDocumentedJSONShape() throws {
        let json = """
        {"metadata":{"current_page":"1","total_pages":"2"},"data":[{"setid":"fdbfe194-b845-42c5-bb87-a48118bc72e7","title":"EXAMPLE PRODUCT TABLET","published_date":"Nov 01, 2013","spl_version":"25"}]}
        """
        let page = try JSONDecoder().decode(DailyMedSearchPage.self, from: Data(json.utf8))
        #expect(page.hasMore)
        let label = try #require(page.data.first)
        #expect(label.splVersion == "25")
        #expect(label.sourceURL?.host == "dailymed.nlm.nih.gov")
        #expect(label.sourceURL?.absoluteString == "https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid=fdbfe194-b845-42c5-bb87-a48118bc72e7")
    }

    @Test func malformedSourceIdentifierIsRejected() {
        let json = """
        {"metadata":{"current_page":"1","total_pages":"1"},"data":[{"setid":"https://example.com","title":"Invalid","published_date":"Unknown","spl_version":"1"}]}
        """
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(DailyMedSearchPage.self, from: Data(json.utf8))
        }
    }

    @Test func emptyResultsDoNotImplySafety() throws {
        let json = """
        {"metadata":{"current_page":"1","total_pages":"0"},"data":[]}
        """
        let page = try JSONDecoder().decode(DailyMedSearchPage.self, from: Data(json.utf8))
        #expect(page.data.isEmpty)
        #expect(!page.hasMore)
    }
}
