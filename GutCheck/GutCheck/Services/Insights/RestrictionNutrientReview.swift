import Foundation

struct RestrictionNutrientTopic: Identifiable, Equatable {
    let id: String
    let restrictionName: String
    let nutrients: [RecordedNutrient]
    let note: String
    let sourceURL: String
}

/// Education about what to review, not a deficiency screen. No automatic
/// restrictions, reference targets, food substitutions or supplement doses.
enum RestrictionNutrientReview {
    static func topics(for restrictions: [DietaryRestriction]) -> [RestrictionNutrientTopic] {
        var result: [RestrictionNutrientTopic] = []
        var seen = Set<String>()
        for restriction in restrictions {
            let key = restriction.food.folding(options: [.caseInsensitive, .diacriticInsensitive],
                locale: Locale(identifier: "en_US_POSIX"))
                .lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            let topic: RestrictionNutrientTopic
            switch key {
            case "milk", "dairy", "cow's milk", "milk protein", "casein", "whey", "whey protein", "whey proteins", "lactose":
                topic = .init(id: "dairy", restrictionName: "Dairy-related restrictions",
                    nutrients: [.calcium, .vitaminD, .protein],
                    note: "If dairy foods are limited, review calcium, vitamin D and protein from foods actually consumed. Lactose intolerance does not necessarily require avoiding all dairy, and milk protein allergy is different. Discuss suitable sources with your clinician.",
                    sourceURL: "https://ods.od.nih.gov/factsheets/Calcium-HealthProfessional/")
            case "wheat", "gluten":
                topic = .init(id: "gluten", restrictionName: "Wheat or gluten restriction",
                    nutrients: [.fiber, .iron, .calcium],
                    note: "Compare nutrient coverage when grain choices change. If being evaluated for celiac disease, discuss testing with your clinician before changing gluten intake.",
                    sourceURL: "https://www.niddk.nih.gov/health-information/digestive-diseases/celiac-disease/eating-diet-nutrition")
            default:
                continue
            }
            if seen.insert(topic.id).inserted { result.append(topic) }
        }
        return result
    }
}
