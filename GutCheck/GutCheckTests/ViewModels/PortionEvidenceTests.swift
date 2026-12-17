import Foundation
import Testing
@testable import GutCheck

@MainActor
struct PortionEvidenceTests {
    private let end = Date(timeIntervalSince1970: 2_000_000)

    private func meal(_ n: Int, grams: Double?) -> Meal {
        Meal(id: "meal-\(n)", name: "Lunch", date: end.addingTimeInterval(-Double(n + 1) * 86400),
             type: .lunch, source: .manual,
             foodItems: [FoodItem(name: "Rice", quantity: "recorded", estimatedWeightInGrams: grams)])
    }

    @Test func comparesWithinFoodAndReportsMissingWeights() {
        let meals = [50.0, 60, 70, 100, 120, 150].enumerated().map { meal($0.offset, grams: $0.element) }
        let missing = meal(7, grams: nil)
        let reports = meals.suffix(3).map {
            Symptom(date: $0.date.addingTimeInterval(4 * 3600), stoolType: .type4,
                    painLevel: .mild, urgencyLevel: .none)
        }
        let result = PortionEvidenceCalculator.calculate(meals: meals + [missing, meals[0]], symptoms: reports, observationEnd: end)
        #expect(result.count == 1)
        #expect(result.first?.medianGrams == 85)
        #expect(result.first?.smaller.mealCount == 3)
        #expect(result.first?.smaller.mealsWithReports == 0)
        #expect(result.first?.larger.mealsWithReports == 3)
        #expect(result.first?.excludedMissingWeightCount == 1)
    }

    @Test func equalAmountsCannotFormTwoGroups() {
        let meals = (0..<8).map { meal($0, grams: 100) }
        #expect(PortionEvidenceCalculator.calculate(meals: meals, symptoms: [], observationEnd: end).isEmpty)
    }

    @Test func smallGroupsAreNotDisplayed() {
        let meals = (0..<5).map { meal($0, grams: Double($0 + 1) * 20) }
        #expect(PortionEvidenceCalculator.calculate(meals: meals, symptoms: [], observationEnd: end).isEmpty)
    }
}
