import Testing
@testable import GutCheck

@MainActor
struct IngredientSubstitutionTests {
    @Test func recordedMilkRestrictionOffersBeverageIdeas() {
        let restriction = DietaryRestriction(food: "Milk", kind: .allergy)
        let groups = IngredientSubstitutionService.groups(restrictions: [restriction])
        #expect(groups.count == 1)
        #expect(groups.first?.compoundIDs == ["casein", "whey"])
        #expect(groups.first?.alternatives.map(\.id) == ["soy-beverage", "rice-beverage"])
    }

    @Test func soyRestrictionExcludesSoyAlternative() {
        let milk = DietaryRestriction(food: "Milk", kind: .allergy)
        let soy = DietaryRestriction(food: "Soybeans", kind: .allergy)
        let groups = IngredientSubstitutionService.groups(restrictions: [milk, soy])
        #expect(groups.first?.alternatives.map(\.id) == ["rice-beverage"])
    }

    @Test func lactoseDoesNotImplyMilkProteinAllergy() {
        let restriction = DietaryRestriction(food: "Lactose", kind: .intolerance)
        let groups = IngredientSubstitutionService.groups(restrictions: [restriction])
        #expect(groups.first?.compoundIDs == ["lactose"])
    }

    @Test func mammalianMeatRestrictionDoesNotImplyAlphaGal() {
        let restriction = DietaryRestriction(food: "Beef", kind: .preference)
        let groups = IngredientSubstitutionService.groups(restrictions: [restriction])
        #expect(groups.first?.compoundIDs.isEmpty == true)
        #expect(groups.first?.alternatives.map(\.id) == ["chicken", "turkey"])
    }

    @Test func poultryRestrictionSuppressesAllPoultryIdeas() {
        let alphaGal = DietaryRestriction(food: "Alpha-gal", kind: .allergy)
        let poultry = DietaryRestriction(food: "Poultry", kind: .preference)
        let groups = IngredientSubstitutionService.groups(restrictions: [alphaGal, poultry])
        #expect(groups.first?.compoundIDs == ["alpha-gal"])
        #expect(groups.first?.alternatives.isEmpty == true)
    }

    @Test func emptyOrUnknownProfileProducesNoIdeas() {
        #expect(IngredientSubstitutionService.groups(restrictions: []).isEmpty)
        let restriction = DietaryRestriction(food: "Custom restriction", kind: .medical)
        #expect(IngredientSubstitutionService.groups(restrictions: [restriction]).isEmpty)
    }
}
