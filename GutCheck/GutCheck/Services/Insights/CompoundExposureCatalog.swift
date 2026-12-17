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
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/high-and-low-fodmap-foods/",
              exactRecordedSources: ["fructan", "fructans", "inulin", "onion", "onions", "garlic", "wheat", "wheat flour", "rye"]),
        .init(id: "gos", name: "Galacto-oligosaccharides (GOS)", classification: "Fermentable carbohydrate",
              explanation: "A FODMAP group found in legumes. Amounts depend on preparation and portion.",
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/high-and-low-fodmap-foods/",
              exactRecordedSources: ["galacto-oligosaccharides", "gos", "chickpeas", "lentils", "kidney beans", "black beans"]),
        .init(id: "polyols", name: "Polyols", classification: "Sugar alcohols",
              explanation: "A FODMAP group including sorbitol and mannitol. The amount consumed is not inferred.",
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/high-and-low-fodmap-foods/",
              exactRecordedSources: ["sorbitol", "mannitol", "xylitol", "maltitol", "isomalt", "lactitol", "apple", "apples", "pear", "pears"]),
        .init(id: "ara-h-2", name: "Ara h 2", classification: "Protein · peanut storage protein",
              explanation: "A peanut 2S albumin. Ingredient matching cannot establish sensitization to this protein.",
              sourceURL: "https://www.allergen.org/viewallergen.php?aid=78",
              exactRecordedSources: ["ara h 2","peanut","peanuts","peanut flour","peanut butter"]),
        .init(id: "ovomucoid", name: "Ovomucoid (Gal d 1)", classification: "Protein · egg white",
              explanation: "An egg-white protein and protease inhibitor. Cooking and individual immune responses vary.",
              sourceURL: "https://pmc.ncbi.nlm.nih.gov/articles/PMC8276640/",
              exactRecordedSources: ["ovomucoid","gal d 1","egg","eggs","egg white","egg whites","chicken egg","whole egg"]),
        .init(id: "ovalbumin", name: "Ovalbumin (Gal d 2)", classification: "Protein · egg white",
              explanation: "A major egg-white protein, distinct from ovomucoid. Both may occur in the same egg ingredient.",
              sourceURL: "https://www.rcsb.org/structure/1OVA",
              exactRecordedSources: ["ovalbumin","gal d 2","egg","eggs","egg white","egg whites","chicken egg","whole egg"]),
        .init(id: "beta-conglycinin", name: "Beta-conglycinin (Gly m 5)", classification: "Protein · soybean storage protein",
              explanation: "A soybean 7S storage protein. Soy processing can change the amount of protein present.",
              sourceURL: "https://www.rcsb.org/structure/1IPK",
              exactRecordedSources: ["beta-conglycinin","β-conglycinin","gly m 5","soybean","soybeans","soy flour","edamame"]),
        .init(id: "sesame-albumin", name: "Sesame 2S albumins", classification: "Protein family · sesame",
              explanation: "Sesame storage proteins include Ses i 1 and Ses i 2. These are related but distinct proteins.",
              sourceURL: "https://pmc.ncbi.nlm.nih.gov/articles/PMC8276640/",
              exactRecordedSources: ["ses i 1","ses i 2","sesame seeds","sesame seed","tahini","sesame flour"]),
        .init(id: "parvalbumin", name: "Fish parvalbumins", classification: "Protein family · fish",
              explanation: "Fish muscle proteins that differ across species. Ingredient names do not establish the amount present or an allergy.",
              sourceURL: "https://pmc.ncbi.nlm.nih.gov/articles/PMC8276640/",
              exactRecordedSources: ["parvalbumin","beta-parvalbumin","cod","carp"]),
        .init(id: "tropomyosin", name: "Crustacean tropomyosins", classification: "Protein family · crustacean",
              explanation: "Coiled-coil muscle proteins found in crustaceans; related proteins occur in other organisms.",
              sourceURL: "https://pmc.ncbi.nlm.nih.gov/articles/PMC8276640/",
              exactRecordedSources: ["tropomyosin","shrimp","prawn","prawns","crab","lobster"]),
        .init(id: "excess-fructose", name: "Fructose (possible excess)", classification: "Fermentable carbohydrate",
              explanation: "Fructose in excess of glucose can contribute to malabsorption. The balance and amount vary by serving and product.",
              sourceURL: "https://www.monashfodmap.com/about-fodmap-and-ibs/high-and-low-fodmap-foods/",
              exactRecordedSources: ["fructose","honey","apple","apples","pear","pears"]),
        .init(id: "histamine", name: "Histamine", classification: "Biogenic amine",
              explanation: "Amounts in foods vary with processing, microorganisms and storage. A food match does not establish a significant amount or histamine intolerance.",
              sourceURL: "https://pmc.ncbi.nlm.nih.gov/articles/PMC7305651/",
              exactRecordedSources: ["histamine","emmental cheese","smoked mackerel"]),
        .init(id: "tyramine", name: "Tyramine", classification: "Biogenic amine",
              explanation: "May form during microbial fermentation and aging. Concentration varies; this match cannot assess medication interactions or establish safety.",
              sourceURL: "https://pmc.ncbi.nlm.nih.gov/articles/PMC7305651/",
              exactRecordedSources: ["tyramine","aged cheese","dry fermented sausage"])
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
