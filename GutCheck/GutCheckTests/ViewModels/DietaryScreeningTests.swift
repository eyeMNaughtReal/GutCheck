import Foundation
import Testing
@testable import GutCheck

@MainActor
struct DietaryScreeningTests {
    @Test func milkProteinAliases() {
        let restriction = DietaryRestriction(food: "Milk", kind: .allergy)
        for text in ["Whey protein", "CASEIN", "Sodium caseinate", "Buttermilk"] {
            let matches = DietaryScreeningService.conflicts(restrictions: [restriction], recordedText: [text])
            #expect(matches.count == 1)
            #expect(matches.first?.matchedText == text)
        }
    }

    @Test func lactoseIsNotMilkProtein() {
        let restriction = DietaryRestriction(food: "Lactose", kind: .intolerance)
        #expect(DietaryScreeningService.conflicts(restrictions: [restriction], recordedText: ["Casein"]).isEmpty)
        #expect(DietaryScreeningService.conflicts(restrictions: [restriction], recordedText: ["Lactose"]).count == 1)
    }

    @Test func wordBoundariesAndPluralVariants() {
        let restriction = DietaryRestriction(food: "Egg", kind: .allergy)
        #expect(DietaryScreeningService.conflicts(restrictions: [restriction], recordedText: ["Eggplant"]).isEmpty)
        #expect(DietaryScreeningService.conflicts(restrictions: [restriction], recordedText: ["Contains eggs"]).count == 1)
    }

    @Test func ingredientAndAdvisoryMatches() {
        let restriction = DietaryRestriction(food: "Peanuts", kind: .allergy)
        let food = FoodItem(name: "Snack", quantity: "1 serving", ingredients: ["Rice flour"], allergens: ["May contain peanut"])
        #expect(DietaryScreeningService.conflicts(restrictions: [restriction], food: food).count == 1)
    }

    @Test func customPhraseAndEmptyRestriction() {
        let restriction = DietaryRestriction(food: "Red pepper", kind: .preference)
        let empty = DietaryRestriction(food: " ", kind: .allergy)
        let matches = DietaryScreeningService.conflicts(restrictions: [restriction, empty], recordedText: ["Dried RED-pepper flakes"])
        #expect(matches.count == 1)
        #expect(matches.first?.restriction.id == restriction.id)
    }

    @Test func exposureDeduplicationAndIncompleteWindow() {
        let end = Date(timeIntervalSince1970: 2_000_000)
        let food = FoodItem(name: "Rice", quantity: "1 serving")
        let past = Meal(id: "past", name: "Lunch", date: end.addingTimeInterval(-10 * 3600), type: .lunch, source: .manual, foodItems: [food, food])
        let recent = Meal(id: "recent", name: "Lunch", date: end.addingTimeInterval(-3600), type: .lunch, source: .manual, foodItems: [food])
        let report = Symptom(date: end.addingTimeInterval(-6 * 3600), stoolType: .type4, painLevel: .mild, urgencyLevel: .none, createdBy: "test")
        let results = FoodExposureCalculator.calculate(meals: [past, past, recent], symptoms: [report], observationEnd: end)
        #expect(results.count == 1)
        #expect(results.first?.observedMealCount == 1)
        #expect(results.first?.mealsWithReportedSymptoms == 1)
        #expect(results.first?.mealsWithoutReportedSymptoms == 0)
    }
}
