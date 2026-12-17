import Foundation

struct DietaryConflict: Identifiable, Equatable {
    let restriction: DietaryRestriction
    let matchedText: String
    let matchedTerm: String
    var id: UUID { restriction.id }
}

enum DietaryScreeningService {
    private static func tokens(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }

    private static func matches(_ restriction: String, in text: String) -> Bool {
        let needle = tokens(restriction)
        let haystack = tokens(text)
        guard !needle.isEmpty, haystack.count >= needle.count else { return false }
        return (0...(haystack.count - needle.count)).contains { index in
            Array(haystack[index..<(index + needle.count)]) == needle
        }
    }

    // Deliberately small, directional list. Milk protein is not equivalent
    // to lactose. These terms indicate possible conflicts, never clearance.
    // Source: FDA, Have Food Allergies? Read the Label:
    // https://www.fda.gov/consumers/consumer-updates/have-food-allergies-read-label
    private static func searchTerms(for restriction: DietaryRestriction) -> [String] {
        let key = tokens(restriction.food).joined(separator: " ")
        switch key {
        case "milk", "dairy", "cow milk", "cow s milk", "milk protein":
            return [restriction.food, "milk", "dairy", "whey", "casein", "caseinate", "buttermilk"]
        case "peanut", "peanuts":
            return [restriction.food, "peanut", "peanuts"]
        case "egg", "eggs":
            return [restriction.food, "egg", "eggs"]
        case "soy", "soybean", "soybeans", "soya":
            return [restriction.food, "soy", "soybean", "soybeans", "soya", "tofu", "edamame"]
        case "gluten":
            return [restriction.food, "wheat", "barley", "rye", "spelt", "durum", "semolina", "triticale"]
        case "wheat":
            return [restriction.food, "spelt", "durum", "semolina"]
        case "alpha gal", "alpha gal syndrome":
            return [restriction.food, "beef", "pork", "venison", "lamb", "mutton", "bison", "rabbit", "goat meat", "gelatin", "lard", "tallow", "suet", "milk", "whey", "casein"]
        case "red meat", "mammalian meat":
            return [restriction.food, "beef", "pork", "venison", "lamb", "mutton", "bison", "rabbit", "goat meat"]
        case "fish", "seafood":
            return key == "seafood" ? [restriction.food, "fish", "cod", "salmon", "tuna", "tilapia", "shrimp", "crab", "lobster", "scallop", "clam", "mussel", "oyster"] : [restriction.food, "cod", "salmon", "tuna", "tilapia", "trout", "carp", "mackerel"]
        case "shellfish", "crustacean", "crustacean shellfish":
            return [restriction.food, "shrimp", "prawn", "prawns", "crab", "lobster", "crayfish"]
        case "sesame", "sesame seed", "sesame seeds":
            return [restriction.food, "sesame", "tahini"]
        default:
            return [restriction.food]
        }
    }

    /// Matches recorded text and limited related terms. Negated claims and
    /// advisory statements are not interpreted as proof of absence.
    static func conflicts(restrictions: [DietaryRestriction], recordedText: [String]) -> [DietaryConflict] {
        restrictions.compactMap { restriction in
            for term in searchTerms(for: restriction) {
                if let match = recordedText.first(where: { matches(term, in: $0) }) {
                    return DietaryConflict(restriction: restriction, matchedText: match, matchedTerm: term)
                }
            }
            return nil
        }
    }

    static func conflicts(restrictions: [DietaryRestriction], food: FoodItem) -> [DietaryConflict] {
        conflicts(restrictions: restrictions, recordedText: [food.name] + food.ingredients + food.allergens)
    }
}
