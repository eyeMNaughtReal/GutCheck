import Foundation
import Testing
@testable import GutCheck

@MainActor
struct CompoundExposureTests {
    private func meal(_ names: [String], date: Date = Date.now, ingredients: [String] = []) -> Meal {
        Meal(id: UUID().uuidString, name: "Test meal", date: date, type: .lunch, source: .manual,
             foodItems: names.map { FoodItem(name: $0, quantity: "1 serving", ingredients: ingredients) })
    }

    @Test func milkHasMultipleCandidateCompounds() {
        let ids = Set(CompoundExposureCatalog.candidates(for: meal(["Whole milk"])).map(\.id))
        #expect(ids.contains("casein"))
        #expect(ids.contains("whey"))
        #expect(ids.contains("lactose"))
        #expect(ids.contains("alpha-gal"))
    }

    @Test func caseinIsNotAutomaticallyLactose() {
        let ids = Set(CompoundExposureCatalog.candidates(for: meal(["Casein"])).map(\.id))
        #expect(ids == Set(["casein"]))
    }

    @Test func wheatHasBothProteinAndCarbohydrateCandidates() {
        let ids = Set(CompoundExposureCatalog.candidates(for: meal(["Wheat flour"])).map(\.id))
        #expect(ids.contains("gluten"))
        #expect(ids.contains("fructans"))
    }

    @Test func unknownCompositeIsNotGuessed() {
        #expect(CompoundExposureCatalog.candidates(for: meal(["Mystery casserole"])).isEmpty)
    }

    @Test func ingredientsAndRepeatedFoodsCountOncePerMeal() {
        let end = Date(timeIntervalSince1970: 2_000_000)
        let first = meal(["Beef", "Pork"], date: end.addingTimeInterval(-20 * 3600))
        let second = meal(["Stew"], date: end.addingTimeInterval(-10 * 3600), ingredients: ["Venison"])
        let report = Symptom(date: end.addingTimeInterval(-6 * 3600), stoolType: .type4, painLevel: .mild, urgencyLevel: .none, createdBy: "test")
        let results = CompoundExposureCatalog.evidence(meals: [first, second], symptoms: [report], observationEnd: end)
        let alphaGal = results.first { $0.foodName == "Alpha-gal" }
        #expect(alphaGal?.observedMealCount == 2)
        #expect(alphaGal?.mealsWithReportedSymptoms == 1)
    }
}
