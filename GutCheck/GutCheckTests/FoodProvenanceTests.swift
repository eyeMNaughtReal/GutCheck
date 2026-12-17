import Foundation
import Testing
@testable import GutCheck

struct FoodProvenanceTests {
    @Test func selectedProviderSurvivesConversionAndCoding() throws {
        let result = FoodSearchResult(id: "123", name: "Example food",
            dataProvider: .openFoodFacts, protein: 5)
        let item = result.toFoodItem()
        #expect(item.dataProvider == .openFoodFacts)
        #expect(item.providerRecordID == "123")
        let encoded = try JSONEncoder().encode(item)
        let decoded = try JSONDecoder().decode(FoodItem.self, from: encoded)
        #expect(decoded.dataProvider == .openFoodFacts)
        #expect(decoded.providerRecordID == "123")
    }

    @Test func olderItemWithoutProvenanceDecodesAsUnknown() throws {
        let item = FoodItem(name: "Earlier entry", quantity: "1 serving")
        let encoded = try JSONEncoder().encode(item)
        var json = try #require(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        json.removeValue(forKey: "dataProvider")
        json.removeValue(forKey: "providerRecordID")
        let legacy = try JSONSerialization.data(withJSONObject: json)
        let decoded = try JSONDecoder().decode(FoodItem.self, from: legacy)
        #expect(decoded.dataProvider == nil)
        #expect(decoded.providerRecordID == nil)
    }

    @Test func enrichmentCannotSilentlyAddHypotheticalIngredients() {
        let item = FoodItem(name: "Pizza", quantity: "1 serving",
            ingredients: ["tomato"], allergens: [])
        #expect(IngredientBreakdownService.shared.enrichFoodItem(item) == item)
    }

    @Test func customFoodDoesNotRequireInventedNutrients() {
        let item = FoodItem(name: "Unknown dish", quantity: "1 serving")
        #expect(item.nutrition.calories == nil)
        #expect(item.nutrition.protein == nil)
        #expect(item.nutrition.sodium == nil)
        #expect(item.dataProvider == nil)
    }
}
