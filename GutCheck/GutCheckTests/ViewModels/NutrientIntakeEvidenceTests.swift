import Foundation
import Testing
@testable import GutCheck

struct NutrientIntakeEvidenceTests {
    private func meal(_ items: [FoodItem], date: Date = Date(timeIntervalSince1970: 1_760_000_000)) -> Meal {
        Meal(name: "Test", date: date, type: .lunch, source: .manual, foodItems: items)
    }

    @Test func explicitZeroSurvivesWhileMissingRemainsNil() {
        let a = FoodItem(name: "A", quantity: "1 serving", nutrition: NutritionInfo(calories: 0, fiber: 0))
        let b = FoodItem(name: "B", quantity: "1 serving")
        let totals = NutrientIntakeCalculator.totals(meals: [meal([a, b])])
        let fiber = totals.first { $0.nutrient == .fiber }
        #expect(fiber?.total == 0)
        #expect(fiber?.itemsWithValues == 1)
        #expect(fiber?.itemCount == 2)
        #expect(fiber?.hasCompleteItemCoverage == false)
        #expect(totals.first { $0.nutrient == .iron }?.total == nil)
        let summary = NutrientIntakeCalculator.summary(items: [a, b])
        #expect(summary.calories == 0)
        #expect(summary.fiber == 0)
        #expect(summary.protein == nil)
    }

    @Test func explicitUnitsConvertAndAmbiguousValuesAreRejected() {
        #expect(RecordedNutrient.parse("0.02mg", into: "mcg") == 20)
        #expect(RecordedNutrient.parse("20 μg", into: "mcg") == 20)
        #expect(RecordedNutrient.parse("2g", into: "mg") == 2000)
        for raw in ["1,093mg", "-5mg", "20%", "200IU", "5", "trace", "10mg/100g"] {
            #expect(RecordedNutrient.parse(raw, into: "mg") == nil)
        }
    }

    @Test func storedServingIsNotScaledTwiceAndSodiumConflictIsWithheld() {
        let item = FoodItem(name: "A", quantity: "2 servings", nutrition: NutritionInfo(protein: 18, sodium: 0.4),
                            nutritionDetails: ["Sodium": "400mg", "Vitamin B12": "2.4mcg"], servingCount: 2)
        let summary = NutrientIntakeCalculator.summary(items: [item])
        #expect(summary.protein == 18)
        #expect(summary.sodium == nil)
        #expect(RecordedNutrient.vitaminB12.value(in: item) == 2.4)
    }

    @Test func duplicateMealIDsDoNotIncreaseTotalsAndMissingDaysDoNotBecomeZeroes() {
        let a = FoodItem(name: "A", quantity: "1 serving", nutrition: NutritionInfo(fiber: 6))
        let b = FoodItem(name: "B", quantity: "1 serving")
        let first = meal([a])
        let second = meal([b], date: first.date.addingTimeInterval(172800))
        let result = NutrientIntakeCalculator.totals(meals: [first, first, second])
        let fiber = result.first { $0.nutrient == .fiber }
        #expect(fiber?.total == 6)
        #expect(fiber?.loggedDays == 2)
        #expect(fiber?.daysWithValues == 1)
        #expect(fiber?.averageOnDaysWithValues == 6)
    }
}
