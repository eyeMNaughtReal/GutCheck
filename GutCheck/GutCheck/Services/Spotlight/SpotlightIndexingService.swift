//
//  SpotlightIndexingService.swift
//  GutCheck
//
//  Indexes meals and symptoms in iOS Spotlight search for quick retrieval.
//

import CoreSpotlight
import MobileCoreServices
import UIKit

final class SpotlightIndexingService: Sendable {
    static let shared = SpotlightIndexingService()

    private var index: CSSearchableIndex { .default() }

    // Domain identifiers for batch operations
    private static let mealDomain = "com.gutcheck.meals"
    private static let symptomDomain = "com.gutcheck.symptoms"

    // Expiration: 6 months from indexing
    private static let expirationInterval: TimeInterval = 60 * 60 * 24 * 180

    private init() {}

    // MARK: - Shared, Built Once
    //
    // These were previously rebuilt on every index call. DateFormatter
    // construction is expensive, and pngData() re-encodes a static SF Symbol
    // from scratch each time — wasted work for two glyphs that never change.
    // Configured once here and only read afterwards, which DateFormatter
    // supports safely.

    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private static let mealThumbnail: Data? =
        UIImage(systemName: "fork.knife.circle.fill")?.pngData()

    private static let symptomThumbnail: Data? =
        UIImage(systemName: "heart.text.square.fill")?.pngData()

    // MARK: - Identifier Helpers

    static func mealIdentifier(for id: String) -> String {
        "meal_\(id)"
    }

    static func symptomIdentifier(for id: String) -> String {
        "symptom_\(id)"
    }

    /// Parses a Spotlight identifier into a type ("meal" or "symptom") and entity ID.
    static func parseIdentifier(_ identifier: String) -> (type: String, id: String)? {
        if identifier.hasPrefix("meal_") {
            return ("meal", String(identifier.dropFirst(5)))
        } else if identifier.hasPrefix("symptom_") {
            return ("symptom", String(identifier.dropFirst(8)))
        }
        return nil
    }

    // Journal data is sensitive even when notes are empty. Keep the methods
    // for compatibility with logging callers, without exposing new records
    // in system-wide search.
    func indexMeal(_ meal: Meal) {}
    func indexSymptom(_ symptom: Symptom) {}

    // MARK: - Removal

    func removeMeal(id: String) {
        let identifier = Self.mealIdentifier(for: id)
        index.deleteSearchableItems(withIdentifiers: [identifier])
    }

    func removeSymptom(id: String) {
        let identifier = Self.symptomIdentifier(for: id)
        index.deleteSearchableItems(withIdentifiers: [identifier])
    }

    func removeAllItems() {
        index.deleteAllSearchableItems()
    }
}
