import Foundation

/// A navigation aid to find wording in an official label, not an interaction,
/// adverse-event, contraindication, or medication safety determination.
enum MedicationLabelReview {
    static let digestiveTerms = [
        "nausea", "vomiting", "diarrhea", "constipation", "abdominal pain",
        "abdominal discomfort", "bloating", "dyspepsia", "reflux",
        "gastric emptying", "gastroparesis", "flatulence"
    ]

    private static func tokens(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }

    static func matches(terms: [String], in narrative: String) -> [String] {
        let words = tokens(narrative)
        var seen = Set<String>()
        return terms.compactMap { term in
            let phrase = tokens(term)
            guard !phrase.isEmpty, phrase.count <= words.count,
                  seen.insert(phrase.joined(separator: " ")).inserted else { return nil }
            let found = (0...(words.count - phrase.count)).contains { offset in
                words[offset..<(offset + phrase.count)].elementsEqual(phrase)
            }
            return found ? term : nil
        }
    }
}
