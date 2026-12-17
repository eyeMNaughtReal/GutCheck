import Foundation
import Testing
@testable import GutCheck

@MainActor
struct MedicationExposureTests {
    private let end = Date(timeIntervalSince1970: 2_000_000)

    private func dose(_ id: String, medication: String = "a", hoursAgo: Double) -> MedicationDoseLog {
        MedicationDoseLog(id: id, medicationId: medication, medicationName: medication,
                          dosageAmount: 1, dosageUnit: "tablet",
                          dateTaken: end.addingTimeInterval(-hoursAgo * 3600))
    }

    private func meal(_ id: String, hoursAgo: Double) -> Meal {
        Meal(id: id, name: "Test meal", date: end.addingTimeInterval(-hoursAgo * 3600),
             type: .lunch, source: .manual, foodItems: [])
    }

    private func report(hoursAgo: Double) -> Symptom {
        Symptom(date: end.addingTimeInterval(-hoursAgo * 3600), stoolType: .type4,
                painLevel: .mild, urgencyLevel: .none)
    }

    @Test func completedWindowsAndDuplicateDoseIDs() {
        let recorded = dose("first", hoursAgo: 12)
        let result = MedicationExposureCalculator.calculate(
            doses: [recorded, recorded, dose("recent", hoursAgo: 1), dose("future", hoursAgo: -1)],
            meals: [meal("meal", hoursAgo: 11)], symptoms: [report(hoursAgo: 9)],
            observationEnd: end)
        #expect(result.count == 1)
        #expect(result.first?.observedDoseCount == 1)
        #expect(result.first?.dosesFollowedByReports == 1)
        #expect(result.first?.dosesWithMealOverlap == 1)
        #expect(result.first?.dosesWithOtherDoseOverlap == 0)
    }

    @Test func otherDoseAndMealWindowsAreCounted() {
        let result = MedicationExposureCalculator.calculate(
            doses: [dose("a", hoursAgo: 16), dose("b", medication: "b", hoursAgo: 12)],
            meals: [meal("m", hoursAgo: 18)], symptoms: [report(hoursAgo: 20)],
            observationEnd: end)
        let first = result.first { $0.id == "a" }
        #expect(first?.dosesWithOtherDoseOverlap == 1)
        #expect(first?.dosesWithMealOverlap == 1)
        #expect(first?.dosesFollowedByReports == 0)
    }

    @Test func mealComparisonUsesPriorRecordsNotSubsequentDoses() {
        let hours = [120.0, 96, 72, 48, 24, 12]
        let meals = hours.enumerated().map { meal("m\($0.offset)", hoursAgo: $0.element) }
        let doses = [dose("d1", hoursAgo: 121), dose("d2", hoursAgo: 97), dose("d3", hoursAgo: 73),
                     dose("after", hoursAgo: 10)]
        let result = MedicationExposureCalculator.mealContext(doses: doses, meals: meals,
            symptoms: [report(hoursAgo: 116), report(hoursAgo: 44)], observationEnd: end)
        #expect(result.first?.mealsWithPriorDose == 3)
        #expect(result.first?.mealsWithoutRecordedPriorDose == 3)
        #expect(result.first?.mealsWithPriorDoseAndReport == 1)
        #expect(result.first?.mealsWithoutRecordedPriorDoseAndReport == 1)
    }

    @Test func insufficientGroupsDoNotProduceMealComparison() {
        let result = MedicationExposureCalculator.mealContext(
            doses: [dose("d", hoursAgo: 25)], meals: [meal("m", hoursAgo: 24)],
            symptoms: [], observationEnd: end)
        #expect(result.isEmpty)
    }

    @Test func compoundComparisonUsesOnlyMatchingMeals() {
        let hours = [120.0, 96, 72, 48, 24, 12]
        let milkMeals = hours.enumerated().map { index, hoursAgo in
            Meal(id: "milk-\(index)", name: "Milk", date: end.addingTimeInterval(-hoursAgo * 3600),
                 type: .lunch, source: .manual,
                 foodItems: [FoodItem(name: "Whole milk", quantity: "1 serving")])
        }
        let otherMeals = [meal("other", hoursAgo: 36)]
        let doses = [dose("d1", hoursAgo: 121), dose("d2", hoursAgo: 97), dose("d3", hoursAgo: 73)]
        let result = MedicationExposureCalculator.compoundContext(
            doses: doses, meals: milkMeals + otherMeals + [milkMeals[0]],
            symptoms: [report(hoursAgo: 116), report(hoursAgo: 44)], observationEnd: end)
        let casein = result["casein"]?.first
        #expect(casein?.mealsWithPriorDose == 3)
        #expect(casein?.mealsWithoutRecordedPriorDose == 3)
        #expect(casein?.mealsWithPriorDoseAndReport == 1)
        #expect(casein?.mealsWithoutRecordedPriorDoseAndReport == 1)
        #expect(result["gluten"] == nil)
    }
}
