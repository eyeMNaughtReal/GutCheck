import Foundation

enum RecordedNutrient: String, CaseIterable, Identifiable {
    case calories = "Calories", protein = "Protein", carbs = "Total Carbohydrate"
    case fat = "Total Fat", fiber = "Dietary Fiber", sugar = "Total Sugars", sodium = "Sodium"
    case saturatedFat = "Saturated Fat", transFat = "Trans Fat"
    case polyunsaturatedFat = "Polyunsaturated Fat", monounsaturatedFat = "Monounsaturated Fat"
    case cholesterol = "Cholesterol", potassium = "Potassium", calcium = "Calcium"
    case iron = "Iron", magnesium = "Magnesium", phosphorus = "Phosphorus", zinc = "Zinc"
    case copper = "Copper", manganese = "Manganese", selenium = "Selenium"
    case vitaminA = "Vitamin A", vitaminC = "Vitamin C", vitaminD = "Vitamin D"
    case vitaminE = "Vitamin E", vitaminK = "Vitamin K", thiamin = "Thiamin"
    case riboflavin = "Riboflavin", niacin = "Niacin", vitaminB6 = "Vitamin B6"
    case folate = "Folate", vitaminB12 = "Vitamin B12", biotin = "Biotin"
    case pantothenicAcid = "Pantothenic Acid"

    var id: String { rawValue }
    var unit: String {
        switch self {
        case .calories: return "kcal"
        case .protein, .carbs, .fat, .fiber, .sugar, .saturatedFat, .transFat,
             .polyunsaturatedFat, .monounsaturatedFat: return "g"
        case .selenium, .vitaminA, .vitaminD, .vitaminK, .folate, .vitaminB12, .biotin: return "mcg"
        default: return "mg"
        }
    }

    private func typedValue(_ item: FoodItem) -> Double? {
        switch self {
        case .calories: return item.nutrition.calories.map(Double.init)
        case .protein: return item.nutrition.protein
        case .carbs: return item.nutrition.carbs
        case .fat: return item.nutrition.fat
        case .fiber: return item.nutrition.fiber
        case .sugar: return item.nutrition.sugar
        case .sodium: return item.nutrition.sodium
        default: return nil
        }
    }

    /// A stored item already represents its logged serving. Never scale again.
    /// Conflicting sodium representations are withheld rather than guessing
    /// whether an older entry used grams or milligrams.
    func value(in item: FoodItem) -> Double? {
        let typed = typedValue(item).flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
        let raw = item.nutritionDetails[rawValue]
        if let typed {
            if self == .sodium, let raw {
                guard let detail = Self.parse(raw, into: unit),
                      abs(typed - detail) <= max(0.001, abs(detail) * 0.001) else { return nil }
            }
            return typed
        }
        // Do not repair an invalid typed field by substituting detail text.
        if typedValue(item) != nil { return nil }
        return raw.flatMap { Self.parse($0, into: unit) }
    }

    /// Accept only an unambiguous nonnegative decimal and an explicit unit.
    /// Older comma-containing values need source review; guessing separators
    /// can introduce a thousandfold error. IU/percent and unknown units are
    /// not converted because their meaning can depend on the nutrient form.
    static func parse(_ raw: String, into target: String) -> Double? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let range = text.range(of: #"^[0-9]+(?:\.[0-9]+)?"#, options: .regularExpression),
              let number = Double(text[range]), number.isFinite else { return nil }
        let suffix = text[range.upperBound...].trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: "µ", with: "u")
            .replacingOccurrences(of: "μ", with: "u")
        let source = suffix == "ug" ? "mcg" : suffix
        if source == target { return number }
        let factors: [String: Double] = ["g": 1_000_000, "mg": 1_000, "mcg": 1]
        guard let a = factors[source], let b = factors[target] else { return nil }
        let converted = number * (a / b)
        return converted.isFinite ? converted : nil
    }
}

struct RecordedNutrientTotal: Identifiable, Equatable {
    let nutrient: RecordedNutrient
    let total: Double?
    let itemsWithValues: Int
    let itemCount: Int
    let daysWithValues: Int
    let loggedDays: Int
    var id: String { nutrient.id }

    var averageOnDaysWithValues: Double? {
        guard daysWithValues > 0 else { return nil }
        return total.map { $0 / Double(daysWithValues) }
    }

    var hasCompleteItemCoverage: Bool {
        itemCount > 0 && itemsWithValues == itemCount
    }
}

enum NutrientIntakeCalculator {
    static func totals(meals: [Meal], calendar: Calendar = .current) -> [RecordedNutrientTotal] {
        let unique = meals.deduplicatedKeepingNewest()
        let items = unique.flatMap { meal in
            meal.foodItems.map { (day: calendar.startOfDay(for: meal.date), item: $0) }
        }
        let days = Set(items.map(\.day)).count
        return RecordedNutrient.allCases.map { nutrient in
            var sum = 0.0
            var count = 0
            var recordedDays = Set<Date>()
            for record in items {
                guard let value = nutrient.value(in: record.item) else { continue }
                sum += value
                count += 1
                recordedDays.insert(record.day)
            }
            return RecordedNutrientTotal(nutrient: nutrient,
                total: count > 0 && sum.isFinite ? sum : nil,
                itemsWithValues: count, itemCount: items.count,
                daysWithValues: recordedDays.count, loggedDays: days)
        }
    }

    static func summary(items: [FoodItem]) -> NutritionInfo {
        func total(_ nutrient: RecordedNutrient) -> Double? {
            let values = items.compactMap { nutrient.value(in: $0) }
            let sum = values.reduce(0, +)
            return !values.isEmpty && sum.isFinite ? sum : nil
        }
        return NutritionInfo(calories: total(.calories).flatMap { Int(exactly: $0.rounded()) },
            protein: total(.protein), carbs: total(.carbs), fat: total(.fat),
            fiber: total(.fiber), sugar: total(.sugar), sodium: total(.sodium))
    }
}
