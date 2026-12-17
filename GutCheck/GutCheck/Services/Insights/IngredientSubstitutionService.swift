import Foundation

struct IngredientAlternative: Identifiable, Equatable {
    let id: String
    let name: String
    let recordedIngredients: [String]
    let culinaryUse: String
    let nutritionNote: String
}

struct IngredientSubstitutionGroup: Identifiable, Equatable {
    let restriction: DietaryRestriction
    let compoundIDs: [String]
    let alternatives: [IngredientAlternative]
    let sourceURL: String
    var id: UUID { restriction.id }
}

/// Educational options for known restrictions, not prescriptions, allergy
/// clearance, or automatic elimination of foods associated with symptoms.
enum IngredientSubstitutionService {
    private static let dairySource = "https://www.fda.gov/consumers/consumer-updates/milk-and-plant-based-milk-alternatives-know-nutrient-difference"
    private static let glutenSource = "https://www.niddk.nih.gov/health-information/digestive-diseases/celiac-disease/eating-diet-nutrition"
    private static let allergySource = "https://www.fda.gov/consumers/consumer-updates/have-food-allergies-read-label"
    private static let alphaGalSource = "https://www.cdc.gov/alpha-gal-syndrome/data-research/products-containing-alpha-gal/index.html"

    private static let beverages: [IngredientAlternative] = [
        .init(id: "soy-beverage", name: "Fortified unsweetened soy beverage", recordedIngredients: ["soy", "soybeans"],
              culinaryUse: "A beverage or liquid for sauces and cooking; flavor and texture may differ.",
              nutritionNote: "Compare protein, calcium, vitamin D, potassium and added sugar on the label."),
        .init(id: "rice-beverage", name: "Fortified unsweetened rice beverage", recordedIngredients: ["rice"],
              culinaryUse: "A lighter liquid for beverages or cooking; thickening may need adjustment.",
              nutritionNote: "Protein may be lower than dairy milk. Compare fortification and carbohydrates.")
    ]
    private static let grains: [IngredientAlternative] = [
        .init(id: "rice", name: "Plain rice", recordedIngredients: ["rice"],
              culinaryUse: "A grain base or side dish; not a direct replacement for wheat in baking.",
              nutritionNote: "Compare fiber and enrichment; verify additives and cross-contact."),
        .init(id: "corn", name: "Plain cornmeal", recordedIngredients: ["corn", "cornmeal"],
              culinaryUse: "A grain or coating alternative, with different texture from wheat.",
              nutritionNote: "Compare fiber and enrichment. Use products appropriate for your medical restrictions.")
    ]
    private static let poultry: [IngredientAlternative] = [
        .init(id: "chicken", name: "Plain chicken", recordedIngredients: ["chicken", "poultry"],
              culinaryUse: "A different protein ingredient.",
              nutritionNote: "Compare iron, vitamin B12 and fat. Check marinades, stocks and cooking fats."),
        .init(id: "turkey", name: "Plain turkey", recordedIngredients: ["turkey", "poultry"],
              culinaryUse: "A different protein ingredient.",
              nutritionNote: "Compare iron, vitamin B12 and fat. Check seasonings, fillers and cooking fats.")
    ]

    private static let seedSpread: [IngredientAlternative] = [
        .init(id: "sunflower-spread", name: "Plain sunflower seed spread",
              recordedIngredients: ["sunflower seed", "sunflower seeds", "sunflower"],
              culinaryUse: "A spread alternative to nut or sesame paste, if seeds are appropriate for you.",
              nutritionNote: "Compare protein, fat and added ingredients. Verify shared equipment and allergy restrictions.")
    ]
    private static let plainProtein: [IngredientAlternative] = poultry + [
        .init(id: "plain-tofu", name: "Plain tofu", recordedIngredients: ["soy", "soybean", "tofu"],
              culinaryUse: "A different protein ingredient, not a like-for-like substitute in every use.",
              nutritionNote: "Compare protein, iron, calcium and fortification; verify soy restrictions.")
    ]

    private static func key(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func groups(restrictions: [DietaryRestriction]) -> [IngredientSubstitutionGroup] {
        restrictions.compactMap { restriction in
            let candidates: [IngredientAlternative]
            let compounds: [String]
            let source: String
            switch key(restriction.food) {
            case "milk", "dairy", "cow's milk", "milk protein":
                candidates = beverages; compounds = ["casein", "whey"]; source = dairySource
            case "casein":
                candidates = beverages; compounds = ["casein"]; source = dairySource
            case "whey", "whey protein", "whey proteins":
                candidates = beverages; compounds = ["whey"]; source = dairySource
            case "lactose":
                candidates = beverages; compounds = ["lactose"]; source = dairySource
            case "gluten", "wheat":
                candidates = grains; compounds = ["gluten"]; source = glutenSource
            case "alpha-gal", "alpha gal":
                candidates = poultry; compounds = ["alpha-gal"]; source = alphaGalSource
            case "red meat", "mammalian meat", "beef", "pork", "venison", "lamb":
                candidates = poultry; compounds = []; source = alphaGalSource
            case "peanut", "peanuts":
                candidates = seedSpread; compounds = ["ara-h-2"]; source = allergySource
            case "sesame", "sesame seeds", "tahini":
                candidates = seedSpread; compounds = ["sesame-albumin"]; source = allergySource
            case "egg", "eggs", "egg white":
                candidates = plainProtein; compounds = ["ovomucoid", "ovalbumin"]; source = allergySource
            case "fish":
                candidates = plainProtein; compounds = ["parvalbumin"]; source = allergySource
            case "shellfish", "crustacean", "crustacean shellfish", "shrimp", "crab", "lobster":
                candidates = plainProtein; compounds = ["tropomyosin"]; source = allergySource
            case "soy", "soybean", "soybeans", "soya":
                candidates = poultry; compounds = ["beta-conglycinin"]; source = allergySource
            default:
                return nil
            }

            // Only a limited screen of the base ingredients; product labels,
            // derivatives, cross-contact and individual requirements are unknown.
            let filtered = candidates.filter { candidate in
                DietaryScreeningService.conflicts(restrictions: restrictions,
                    recordedText: [candidate.name] + candidate.recordedIngredients).isEmpty
            }
            return IngredientSubstitutionGroup(restriction: restriction, compoundIDs: compounds,
                alternatives: filtered, sourceURL: source)
        }
    }
}
