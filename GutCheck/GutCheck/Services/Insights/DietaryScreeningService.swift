import Foundation

struct DietaryConflict: Identifiable, Equatable {
    let restriction: DietaryRestriction
    let matchedText: String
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

    /// Matches recorded text only; no match is not an allergen clearance.
    static func conflicts(restrictions: [DietaryRestriction], recordedText: [String]) -> [DietaryConflict] {
        restrictions.compactMap { restriction in
            guard let match = recordedText.first(where: { matches(restriction.food, in: $0) }) else { return nil }
            return DietaryConflict(restriction: restriction, matchedText: match)
        }
    }

    static func conflicts(restrictions: [DietaryRestriction], food: FoodItem) -> [DietaryConflict] {
        conflicts(restrictions: restrictions, recordedText: [food.name] + food.ingredients + food.allergens)
    }
}
