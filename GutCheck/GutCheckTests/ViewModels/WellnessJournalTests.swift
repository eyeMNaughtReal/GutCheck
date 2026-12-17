import Foundation
import Testing
@testable import GutCheck

struct WellnessJournalTests {
    private let date = Date(timeIntervalSince1970: 1767225600)
    private var calendar: Calendar {
        var result = Calendar(identifier: .gregorian)
        result.timeZone = TimeZone(secondsFromGMT: 0)!
        return result
    }

    @Test func symptomsCanBeRecordedAndEditedWithoutBowelData() {
        var journal = WellnessJournal()
        var entry = GeneralSymptomEntry(date: date, kind: .nausea, severity: 3, notes: "")
        #expect(journal.upsert(entry))
        entry.severity = 7
        #expect(journal.upsert(entry))
        #expect(journal.symptoms == [entry])
        entry.severity = 0
        #expect(!journal.upsert(entry))
        #expect(journal.symptoms.first?.severity == 7)
    }

    @Test func missingCheckInIsNotZero() {
        var journal = WellnessJournal()
        #expect(journal.checkIn(on: date, calendar: calendar) == nil)
        #expect(journal.upsert(DailyWellnessEntry(date: date, discomfort: 0, notes: ""), calendar: calendar))
        #expect(journal.checkIn(on: date, calendar: calendar)?.discomfort == 0)
    }

    @Test func sameDayCheckInReplacesAndNextDayIsDistinct() throws {
        var journal = WellnessJournal()
        #expect(journal.upsert(DailyWellnessEntry(date: date, discomfort: 0, notes: ""), calendar: calendar))
        #expect(journal.upsert(DailyWellnessEntry(date: date.addingTimeInterval(3600), discomfort: 4, notes: ""), calendar: calendar))
        #expect(journal.checkIns.count == 1)
        #expect(journal.checkIn(on: date, calendar: calendar)?.discomfort == 4)
        #expect(journal.upsert(DailyWellnessEntry(date: date.addingTimeInterval(86400), discomfort: 5, notes: ""), calendar: calendar))
        #expect(journal.checkIns.count == 2)
        #expect(!journal.upsert(DailyWellnessEntry(date: date, discomfort: 11, notes: ""), calendar: calendar))
        let encoded = try JSONEncoder().encode(journal)
        #expect(try JSONDecoder().decode(WellnessJournal.self, from: encoded) == journal)
    }
}
