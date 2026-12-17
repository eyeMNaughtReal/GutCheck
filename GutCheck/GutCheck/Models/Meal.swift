//
//  Meal.swift
//  GutCheck
//

import Foundation

enum MealType: String, Codable, CaseIterable {
    case breakfast, lunch, dinner, snack, drink
}

enum MealSource: String, Codable {
    case manual, barcode, lidar, ai
}

// MARK: - Per-Meal Nutrition
extension Meal {
    /// Nutrition summed across this meal's food items.
    /// Fields stay nil when nothing contributed, so the UI can tell
    /// "no data" apart from a genuine zero.
    var nutrition: NutritionInfo {
        NutrientIntakeCalculator.summary(items: foodItems)
    }
}

struct Meal: Identifiable, Codable, Hashable, Equatable, LocalRecord {
    var id: String = UUID().uuidString
    var name: String
    var date: Date
    var type: MealType
    var source: MealSource
    var foodItems: [FoodItem]
    var notes: String?
    var tags: [String] = []
    var createdBy: String = ""

    /// When the record was written, as distinct from `date` (when the meal was
    /// eaten). Sync conflict resolution orders on these, matching Symptom.
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now

    /// The risk assessment the user was shown when this meal was saved.
    ///
    /// Optional, and nil for every meal logged before this was recorded — those
    /// records genuinely have no assessment, and inventing one now by scoring
    /// them against today's compound database would put words in the app's
    /// mouth. The UI treats nil as "not recorded" rather than "no risk".
    var riskSnapshot: MealRiskSnapshot?

    // MARK: - Privacy Classification

    /// How sensitive this meal is. Everything is stored on-device, so this no
    /// longer decides *where* the record goes — it marks which entries carry
    /// free-text or personal detail, which the healthcare export uses to decide
    /// what may leave the device.
    var privacyLevel: DataPrivacyLevel {
        // Personal notes and detailed observations are private
        if let notes = notes, !notes.isEmpty {
            return .private
        }
        
        // Location-based meals are private
        if tags.contains("location") || tags.contains("personal") {
            return .private
        }
        
        // Basic meal structure and nutrition is non-private
        return .public
    }

    // MARK: - Initializers
    
    init(id: String = UUID().uuidString,
         name: String,
         date: Date,
         type: MealType,
         source: MealSource,
         foodItems: [FoodItem],
         notes: String? = nil,
         tags: [String] = [],
         createdBy: String = "",
         riskSnapshot: MealRiskSnapshot? = nil) {
        self.id = id
        self.name = name
        self.date = date
        self.type = type
        self.source = source
        self.foodItems = foodItems
        self.notes = notes
        self.tags = tags
        self.createdBy = createdBy
        self.riskSnapshot = riskSnapshot
    }
}

