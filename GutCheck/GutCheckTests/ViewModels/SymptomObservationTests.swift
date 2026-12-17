import Foundation
import Testing
@testable import GutCheck

@MainActor
struct SymptomObservationTests {
    private let end = Date(timeIntervalSince1970: 2_000_000)

    @Test func timedSymptomsAreCountedWithoutBowelEvents() {
        let date = end.addingTimeInterval(-30 * 3600)
        let meal = Meal(name: "Test", date: date, type: .lunch, source: .manual,
                        foodItems: [FoodItem(name: "Rice", quantity: "1 serving")])
        let nausea = GeneralSymptomEntry(date: date.addingTimeInterval(3600), kind: .nausea, severity: 4, notes: "")
        let early = FoodExposureCalculator.calculate(meals: [meal], symptoms: [], observationEnd: end,
            window: MealObservationWindow.early.seconds, generalSymptoms: [nausea])
        let delayed = FoodExposureCalculator.calculate(meals: [meal], symptoms: [], observationEnd: end,
            window: MealObservationWindow.delayed.seconds, generalSymptoms: [nausea])
        #expect(early.first?.mealsWithReportedSymptoms == 1)
        #expect(delayed.first?.mealsWithReportedSymptoms == 0)
        #expect(early.first?.observedMealCount == 1)
    }

    @Test func invalidReportsAndDailyRatingsAreNotTimedSymptoms() {
        let invalid = GeneralSymptomEntry(date: end, kind: .nausea, severity: 0, notes: "")
        let normalBowel = Symptom(date: end, stoolType: .type4, painLevel: .none, urgencyLevel: .none)
        var journal = WellnessJournal()
        _ = journal.upsert(DailyWellnessEntry(date: end, discomfort: 8, notes: ""))
        #expect(SymptomObservation.dates(bowel: [normalBowel], general: journal.symptoms + [invalid]).isEmpty)
    }

    @Test func completedWindowsAndBoundaryReports() {
        let mealDate = end.addingTimeInterval(-10 * 3600)
        let meal = Meal(name: "Test", date: mealDate, type: .lunch, source: .manual,
                        foodItems: [FoodItem(name: "Rice", quantity: "1 serving")])
        let report = GeneralSymptomEntry(date: mealDate.addingTimeInterval(2 * 3600),
                                        kind: .reflux, severity: 3, notes: "")
        let dates = SymptomObservation.dates(bowel: [], general: [report, report])
        #expect(dates.count == 1)
        #expect(SymptomObservation.hasReport(in: dates, from: mealDate, through: report.date))
        #expect(SymptomObservation.hasReport(in: dates, from: report.date, through: end))
        #expect(FoodExposureCalculator.calculate(meals: [meal], symptoms: [], observationEnd: end,
            window: MealObservationWindow.extended.seconds, generalSymptoms: [report]).isEmpty)
    }
}
