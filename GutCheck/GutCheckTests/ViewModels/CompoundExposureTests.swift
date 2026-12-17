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

    @Test func coOccurrenceDistinguishesSharedAndSeparateMatches() {
        let end = Date(timeIntervalSince1970: 2_000_000)
        let wheat = meal(["Wheat flour"], date: end.addingTimeInterval(-36 * 3600))
        let gluten = meal(["Gluten"], date: end.addingTimeInterval(-24 * 3600))
        let recent = meal(["Wheat"], date: end.addingTimeInterval(-3600))
        let report = Symptom(date: end.addingTimeInterval(-32 * 3600), stoolType: .type4,
                             painLevel: .mild, urgencyLevel: .none, createdBy: "test")
        let result = CompoundContextCalculator.calculate(
            meals: [wheat, wheat, gluten, recent], symptoms: [report], observationEnd: end
        )
        let context = result["gluten"]
        #expect(context?.sourceIngredients == ["gluten", "wheat flour"])
        let fructans = context?.otherCompounds.first { $0.id == "fructans" }
        #expect(fructans?.sharedMealCount == 1)
        #expect(fructans?.sharedMealsWithReports == 1)
        #expect(fructans?.independentlyMatchedMealCount == 1)
        #expect(fructans?.independentlyMatchedMealsWithReports == 0)
    }

    @Test func compoundsThatAlwaysCoOccurRemainIndistinguishable() {
        let end = Date(timeIntervalSince1970: 2_000_000)
        let milk = meal(["Whole milk"], date: end.addingTimeInterval(-24 * 3600))
        let result = CompoundContextCalculator.calculate(meals: [milk], symptoms: [], observationEnd: end)
        let lactose = result["casein"]?.otherCompounds.first { $0.id == "lactose" }
        #expect(lactose?.sharedMealCount == 1)
        #expect(lactose?.independentlyMatchedMealCount == 0)
    }

    @Test func expandedCatalogSeparatesProteinFamiliesAndVariableCarbohydrates() {
        let eggs = Set(CompoundExposureCatalog.candidates(for: meal(["Egg white"])).map(\.id))
        #expect(eggs == Set(["ovomucoid", "ovalbumin"]))
        let pears = Set(CompoundExposureCatalog.candidates(for: meal(["Pear"])).map(\.id))
        #expect(pears.contains("excess-fructose"))
        #expect(pears.contains("polyols"))
        #expect(CompoundExposureCatalog.candidates(for: meal(["Peanut butter"])).contains { $0.id == "ara-h-2" })
        #expect(CompoundExposureCatalog.candidates(for: meal(["Shrimp"])).contains { $0.id == "tropomyosin" })
    }

    @Test func variableAmineCandidatesRequireRecordedMatches() {
        let candidates = CompoundExposureCatalog.candidates(for: meal(["Dry fermented sausage"]))
        #expect(candidates.contains { $0.id == "tyramine" })
        #expect(CompoundExposureCatalog.candidates(for: meal(["Mystery cheese"])).isEmpty)
        #expect(CompoundExposureCatalog.candidates(for: meal(["Histamine-free product"])).isEmpty)
        #expect(CompoundExposureCatalog.candidates(for: meal(["Peanut-free cookie"])).isEmpty)
    }

    @Test func catalogIdentitiesAreUniqueAndSourcesUseHTTPS() {
        let definitions = CompoundExposureCatalog.definitions
        #expect(definitions.count == 18)
        #expect(Set(definitions.map(\.id)).count == definitions.count)
        #expect(Set(definitions.map(\.name)).count == definitions.count)
        #expect(definitions.allSatisfy { !$0.exactRecordedSources.isEmpty && URL(string: $0.sourceURL)?.scheme == "https" })
    }
}
