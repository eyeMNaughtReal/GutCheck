import Foundation

struct PreparationObservation: Identifiable, Equatable {
    let preparation: FoodPreparation
    let mealCount: Int
    let mealsWithReports: Int
    let overlappingMealCount: Int
    var id: String { preparation.rawValue }
}

struct PreparationEvidence: Identifiable, Equatable {
    let foodName: String
    let methods: [PreparationObservation]
    var id: String { foodName }
}

enum PreparationEvidenceCalculator {
    private struct Counts {
        var meals = 0
        var reports = 0
        var overlaps = 0
    }

    static func calculate(meals: [Meal], symptoms: [Symptom], observationEnd: Date,
                          window: ClosedRange<TimeInterval> = 7200...28800,
                          generalSymptoms: [GeneralSymptomEntry] = []) -> [PreparationEvidence] {
        guard window.lowerBound >= 0, window.upperBound.isFinite else { return [] }
        let unique = meals.deduplicatedKeepingNewest()
        let reportDates = SymptomObservation.dates(bowel: symptoms, general: generalSymptoms)
        var counts: [String: [FoodPreparation: Counts]] = [:]
        for meal in unique where meal.date.addingTimeInterval(window.upperBound) <= observationEnd {
            let start = meal.date.addingTimeInterval(window.lowerBound)
            let end = meal.date.addingTimeInterval(window.upperBound)
            let reported = SymptomObservation.hasReport(in: reportDates, from: start, through: end)
            let overlaps = unique.contains { other in
                other.id != meal.id && other.date.addingTimeInterval(window.lowerBound) <= end &&
                other.date.addingTimeInterval(window.upperBound) >= start
            }
            let foods = Dictionary(grouping: meal.foodItems) {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            }
            for (name, items) in foods where !name.isEmpty {
                // Exclude missing or mixed methods for this food in a meal.
                let methods = Set(items.compactMap(\.preparation))
                guard items.allSatisfy({ $0.preparation != nil }),
                      methods.count == 1, let method = methods.first, method != .other else { continue }
                var value = counts[name]?[method] ?? Counts()
                value.meals += 1
                if reported { value.reports += 1 }
                if overlaps { value.overlaps += 1 }
                counts[name, default: [:]][method] = value
            }
        }
        return counts.compactMap { name, methods -> PreparationEvidence? in
            let observations = methods.compactMap { method, count -> PreparationObservation? in
                guard count.meals >= 3 else { return nil }
                return PreparationObservation(preparation: method, mealCount: count.meals,
                    mealsWithReports: count.reports, overlappingMealCount: count.overlaps)
            }.sorted { $0.preparation.rawValue < $1.preparation.rawValue }
            guard observations.count >= 2 else { return nil }
            return PreparationEvidence(foodName: name, methods: observations)
        }.sorted { $0.foodName < $1.foodName }
    }
}
