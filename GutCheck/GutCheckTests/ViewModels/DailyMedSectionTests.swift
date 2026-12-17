import Foundation
import Testing
@testable import GutCheck

@MainActor
struct DailyMedSectionTests {
    private let setID = UUID(uuidString: "fdbfe194-b845-42c5-bb87-a48118bc72e7")!

    private func document(_ body: String, version: String = "25") -> Data {
        Data("""
        <?xml version="1.0" encoding="UTF-8"?>
        <document xmlns="urn:hl7-org:v3">
          <setId root="\(setID.uuidString)"/>
          <versionNumber value="\(version)"/>
          <component><structuredBody>\(body)</structuredBody></component>
        </document>
        """.utf8)
    }

    private func section(_ code: String, content: String) -> String {
        """
        <component><section><code code="\(code)" codeSystem="2.16.840.1.113883.6.1"/>
        \(content)
        </section></component>
        """
    }

    @Test func readsSimpleNarrativeWithoutHighlights() throws {
        let data = document(section("34084-4", content: """
        <text><paragraph>Example first paragraph &amp; context.</paragraph><paragraph>Second paragraph.</paragraph></text>
        <excerpt><highlight><text>Do not substitute highlights.</text></highlight></excerpt>
        """))
        let parsed = try DailyMedSectionDocument.parse(data, expectedSetID: setID, expectedVersion: "25")
        let result = try #require(parsed.sections.first)
        #expect(result.kind == .adverseReactions)
        let narrative = try #require(result.plainNarrative)
        #expect(narrative.contains("Example first paragraph & context."))
        #expect(narrative.contains("Second paragraph."))
        #expect(!narrative.contains("Do not substitute highlights."))
    }

    @Test func tableAndNestedSectionRequireFullLabel() throws {
        let table = section("34073-7", content: "<text><paragraph>Example context</paragraph><table><tbody><tr><td>Example</td></tr></tbody></table></text>")
        let nested = section("43685-7", content: "<text>Example context</text>" + section("34084-4", content: "<text>Nested example</text>"))
        let parsed = try DailyMedSectionDocument.parse(document(table + nested), expectedSetID: setID, expectedVersion: "25")
        #expect(parsed.sections.count == 2)
        #expect(parsed.sections.allSatisfy { $0.plainNarrative == nil })
    }

    @Test func rejectsDifferentSetIDAndVersion() {
        let data = document(section("34066-1", content: "<text>Example</text>"))
        #expect(throws: DailyMedReferenceError.self) {
            try DailyMedSectionDocument.parse(data, expectedSetID: UUID(), expectedVersion: "25")
        }
        #expect(throws: DailyMedReferenceError.self) {
            try DailyMedSectionDocument.parse(data, expectedSetID: setID, expectedVersion: "26")
        }
    }

    @Test func rejectsDTDAndMalformedXML() {
        let dtd = Data("<!DOCTYPE document [<!ENTITY test 'Example'>]><document/>".utf8)
        #expect(throws: DailyMedReferenceError.self) {
            try DailyMedSectionDocument.parse(dtd, expectedSetID: setID, expectedVersion: "25")
        }
        #expect(throws: DailyMedReferenceError.self) {
            try DailyMedSectionDocument.parse(Data("<document>".utf8), expectedSetID: setID, expectedVersion: "25")
        }
    }

    @Test func duplicateSectionsNeverProducePartialNarrative() throws {
        let body = section("34084-4", content: "<text>First</text>") + section("34084-4", content: "<text>Second</text>")
        let parsed = try DailyMedSectionDocument.parse(document(body), expectedSetID: setID, expectedVersion: "25")
        #expect(parsed.sections.count == 1)
        #expect(parsed.sections.first?.plainNarrative == nil)
    }
}
