import Foundation

/// A possible constituent of a recorded ingredient, not a measured exposure.
struct CompoundExposureDefinition: Identifiable {
    let id: String
    let name: String
    let classification: String
    let explanation: String
    let sourceURL: String
    let exactRecordedSources: Set<String>
}

enum CompoundExposureCatalog {
    // Exact ingredient names only. No guesses from composite dishes or brands.
    // Processing, formulation, concentration and cross-contact remain unknown.
    static let definitions: [CompoundExposureDefinition] = [
        .init(id: "casein", name: "Casein", classification: "Protein",
              explanation: "Milk protein; distinct from lactose. A possible exposure is not a diagnosis of milk allergy.",
              sourceURL: "https://www.fda.gov/consumers/consumer-updates/have-food-allergies-read-label",
              exactRecordedSources: ["casein", "sodium caseinate", "caseinate", "cow's milk", "whole milk", "skim milk", "cheddar cheese"]),
        .init(id: "whey", name: "Whey proteins", classification: "Protein",
              explanation: "Milk proteins; formulations and residual lactose vary.",
              sourceURL: "https://www.fda.gov/consumers/consumer-updates/have-food-allergies-read-label",
              exactRecordedSources: ["whey", "whey protein", "whey protein concentrate", "whey protein isolate", "cow's milk", "whole milk", "skim milk"]),
        .init(id: "gluten", name: "Gluten", classification: "Protein complex",
              explanation: "Naturally present in wheat, barley and rye. Journal observations cannot distinguish celiac disease, wheat allergy or other explanations.",
              sourceURL: "https://www.niddk.nih.gov/health-information/digestive-diseases/celiac-disease/definition-facts",
              exactRecordedSources: ["gluten", "wheat", "wheat flour", "barley", "rye", "durum wheat", "semolina", "spelt"]),
        .init(id: "alpha-gal", name: "Alpha-gal", classification: "Carbohydrate epitope",
              explanation: "A carbohydrate structure associated with mammalian products. Alpha-gal allergy requires clinical assessment; delayed symptoms alone do not establish it.",
              sourceURL: "https://www.cdc.gov/alpha-gal-syndrome/about/index.html",
              exactRecordedSources: ["alpha-gal", "beef", "pork", "venison", "lamb", "mutton", "bison", "goat meat", "cow's milk", "whole milk", "skim milk", "gelatin"]),
        .init(id: "lactose", name: "Lactose", classification: "Sugar",
              explanation: "Milk sugar; malabsorption can occur when lactase activity is insufficient. Amounts vary by product.",
              sourceURL: "https://www.niddk.nih.gov/health-information/digestive-diseases/lactose-intolerance",
              exactRecordedSources: ["lactose", "cow's milk", "whole milk", "skim milk", "ice cream", "milk powder"]),
        .init(id: "fructans", name: "Fructans", classification: "Fermentable carbohydrate",
              explanation: "A FODMAP group found in foods including onions, garlic and wheat. Serving size and preparation matter.",
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/frequently-asked-questions/",
              exactRecordedSources: ["fructan", "fructans", "inulin", "onion", "onions", "garlic", "wheat", "wheat flour", "rye"]),
        .init(id: "gos", name: "Galacto-oligosaccharides (GOS)", classification: "Fermentable carbohydrate",
              explanation: "A FODMAP group found in legumes. Amounts depend on preparation and portion.",
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/frequently-asked-questions/",
              exactRecordedSources: ["galacto-oligosaccharides", "gos", "chickpeas", "lentils", "kidney beans", "black beans"]),
        .init(id: "polyols", name: "Polyols", classification: "Sugar alcohols",
              explanation: "A FODMAP group including sorbitol and mannitol. The amount consumed is not inferred.",
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/frequently-asked-questions/",
              exactRecordedSources: ["sorbitol", "mannitol"])
    ]

    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    static func matchedSources(for definition: CompoundExposureDefinition, in meal: Meal) -> Set<String> {
        let recorded = Set(meal.foodItems.flatMap { [$0.name] + $0.ingredients }.map(normalized))
        return definition.exactRecordedSources.intersection(recorded)
    }

    static func candidates(for meal: Meal) -> [CompoundExposureDefinition] {
        definitions.filter { !matchedSources(for: $0, in: meal).isEmpty }
    }

    static func evidence(meals: [Meal], symptoms: [Symptom], observationEnd: Date,
                         window: ClosedRange<TimeInterval> = 7200...28800,
                         generalSymptoms: [GeneralSymptomEntry] = []) -> [FoodExposureEvidence] {
        FoodExposureCalculator.calculate(meals: meals, symptoms: symptoms, observationEnd: observationEnd,
                                         window: window, generalSymptoms: generalSymptoms) { meal in
            candidates(for: meal).map(\.name)
        }
    }
}
