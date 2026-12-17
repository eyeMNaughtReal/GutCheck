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
        let upsertResult1 = journal.upsert(entry)
        #expect(upsertResult1)
        entry.severity = 7
        let upsertResult2 = journal.upsert(entry)
        #expect(upsertResult2)
        #expect(journal.symptoms == [entry])
        entry.severity = 0
        let upsertResult3 = journal.upsert(entry)
        #expect(!upsertResult3)
        #expect(journal.symptoms.first?.severity == 7)
    }

    @Test func missingCheckInIsNotZero() {
        var journal = WellnessJournal()
        #expect(journal.checkIn(on: date, calendar: calendar) == nil)
        let upsertResult4 = journal.upsert(DailyWellnessEntry(date: date, discomfort: 0, notes: ""), calendar: calendar)
        #expect(upsertResult4)
        #expect(journal.checkIn(on: date, calendar: calendar)?.discomfort == 0)
    }

    @Test func sameDayCheckInReplacesAndNextDayIsDistinct() throws {
        var journal = WellnessJournal()
        let upsertResult5 = journal.upsert(DailyWellnessEntry(date: date, discomfort: 0, notes: ""), calendar: calendar)
        #expect(upsertResult5)
        let upsertResult6 = journal.upsert(DailyWellnessEntry(date: date.addingTimeInterval(3600), discomfort: 4, notes: ""), calendar: calendar)
        #expect(upsertResult6)
        #expect(journal.checkIns.count == 1)
        #expect(journal.checkIn(on: date, calendar: calendar)?.discomfort == 4)
        let upsertResult7 = journal.upsert(DailyWellnessEntry(date: date.addingTimeInterval(86400), discomfort: 5, notes: ""), calendar: calendar)
        #expect(upsertResult7)
        #expect(journal.checkIns.count == 2)
        let upsertResult8 = journal.upsert(DailyWellnessEntry(date: date, discomfort: 11, notes: ""), calendar: calendar)
        #expect(!upsertResult8)
        let encoded = try JSONEncoder().encode(journal)
        #expect(try JSONDecoder().decode(WellnessJournal.self, from: encoded) == journal)
    }
}
