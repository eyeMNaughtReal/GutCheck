import Foundation
import Testing
@testable import GutCheck

@MainActor
struct PreparationEvidenceTests {
    private let end = Date(timeIntervalSince1970: 2_000_000)

    private func meal(_ n: Int, preparation: FoodPreparation?) -> Meal {
        Meal(id: "meal-\(n)", name: "Lunch", date: end.addingTimeInterval(-Double(n + 1) * 86400),
             type: .lunch, source: .manual,
             foodItems: [FoodItem(name: "Potato", quantity: "1 serving", preparation: preparation)])
    }

    @Test func comparesExplicitMethodsAndSkipsUnknown() {
        let meals = (0..<6).map { meal($0, preparation: $0 < 3 ? .boiled : .fried) }
        let reports = meals.suffix(3).map {
            Symptom(date: $0.date.addingTimeInterval(4 * 3600), stoolType: .type4,
                    painLevel: .mild, urgencyLevel: .none)
        }
        let result = PreparationEvidenceCalculator.calculate(meals: meals + [meal(8, preparation: nil), meals[0]],
            symptoms: reports, observationEnd: end)
        #expect(result.count == 1)
        #expect(result.first?.methods.first(where: { $0.preparation == .boiled })?.mealsWithReports == 0)
        #expect(result.first?.methods.first(where: { $0.preparation == .fried })?.mealsWithReports == 3)
    }

    @Test func requiresTwoMethodsWithEnoughMeals() {
        let meals = (0..<5).map { meal($0, preparation: $0 < 3 ? .boiled : .fried) }
        #expect(PreparationEvidenceCalculator.calculate(meals: meals, symptoms: [], observationEnd: end).isEmpty)
    }

    @Test func oldFoodJSONDecodesWithoutPreparation() throws {
        let food = FoodItem(name: "Potato", quantity: "1 serving")
        let encoded = try JSONEncoder().encode(food)
        var object = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object.removeValue(forKey: "preparation")
        let legacy = try JSONSerialization.data(withJSONObject: object)
        #expect(try JSONDecoder().decode(FoodItem.self, from: legacy).preparation == nil)
    }
}
