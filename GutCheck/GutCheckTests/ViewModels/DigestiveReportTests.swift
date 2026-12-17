import Foundation
import Testing
@testable import GutCheck

struct DigestiveReportTests {
    @Test func digestivesTrendsCountOnlyReportedDays() {
        let end = Date(timeIntervalSince1970: 1767268800)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let previous = end.addingTimeInterval(-86400)
        let symptom = GeneralSymptomEntry(date: previous, kind: .nausea, severity: 5, notes: "")
        let journal = WellnessJournal(symptoms: [symptom, symptom], checkIns: [
            DailyWellnessEntry(date: previous, discomfort: 9, notes: ""),
            DailyWellnessEntry(date: previous.addingTimeInterval(1), discomfort: 0, notes: ""),
            DailyWellnessEntry(date: end, discomfort: 4, notes: ""),
            DailyWellnessEntry(date: end.addingTimeInterval(1), discomfort: 10, notes: "")
        ])
        let result = DigestiveTrendSummary.calculate(journal: journal, through: end, days: 7, calendar: calendar)
        #expect(result.checkInCount == 2)
        #expect(result.zeroDays == 1)
        #expect(result.meanDiscomfort == 2)
        #expect(result.symptoms.first?.count == 1)
        #expect(DigestiveTrendSummary.calculate(journal: WellnessJournal(), through: end, days: 7).meanDiscomfort == nil)
    }

    @Test func spreadsheetFormulaPrefixesAreProtected() {
        #expect(HealthcareReport.csvField("=1+1") == "\"'=1+1\"")
        #expect(HealthcareReport.csvField("  @SUM(A1)") == "\"'  @SUM(A1)\"")
        #expect(HealthcareReport.csvField("a,\"b\"") == "\"a,\"\"b\"\"\"")
        #expect(HealthcareReport.csvField("\ttext").hasPrefix("\"'"))
    }

    @Test func allowlistedReportOmitsNilNotes() throws {
        let now = Date(timeIntervalSince1970: 1767268800)
        let report = HealthcareReport(periodStart: now, periodEnd: now, scope: ["Meals"],
            limitations: ["Missing entries are not zero"],
            rows: [.init(date: now, category: "Meal", details: "a, b", notes: nil)])
        let bytes = try JSONEncoder().encode(report)
        let decoded = try JSONDecoder().decode(HealthcareReport.self, from: bytes)
        #expect(decoded == report)
        #expect(!String(decoding: bytes, as: UTF8.self).contains("\"notes\""))
        #expect(String(decoding: report.csv(), as: UTF8.self).contains("\"a, b\""))
    }
}
