import Foundation

/// Descriptive observations only. Missing symptom reports are not confirmed tolerance.
struct FoodExposureEvidence: Equatable {
    let foodName: String
    let observedMealCount: Int
    let mealsWithReportedSymptoms: Int
    let overlappingMealCount: Int

    var mealsWithoutReportedSymptoms: Int {
        observedMealCount - mealsWithReportedSymptoms
    }
}

enum FoodExposureCalculator {
    static func calculate(
        meals: [Meal],
        symptoms: [Symptom],
        observationEnd: Date,
        window: ClosedRange<TimeInterval> = 7200...28800,
        generalSymptoms: [GeneralSymptomEntry] = [],
        groupSharedMeals: Bool = false,
        labels: (Meal) -> [String] = { $0.foodItems.map(\.name) }
    ) -> [FoodExposureEvidence] {
        guard window.lowerBound >= 0, window.upperBound.isFinite else { return [] }
        let reportDates = SymptomObservation.dates(bowel: symptoms, general: generalSymptoms)
        struct Counts {
            var name: String
            var mealIDs = Set<String>()
            var exposures = 0
            var reports = 0
            var overlaps = 0
        }
        var counts: [String: Counts] = [:]
        let uniqueMeals = meals.deduplicatedKeepingNewest()
        let eligible = uniqueMeals.filter {
            $0.date.addingTimeInterval(window.upperBound) <= observationEnd
        }
        for meal in eligible {
            let start = meal.date.addingTimeInterval(window.lowerBound)
            let end = meal.date.addingTimeInterval(window.upperBound)
            let reported = SymptomObservation.hasReport(in: reportDates, from: start, through: end)
            let overlaps = uniqueMeals.contains { other in
                other.id != meal.id &&
                other.date.addingTimeInterval(window.lowerBound) <= end &&
                other.date.addingTimeInterval(window.upperBound) >= start
            }
            var seen = Set<String>()
            for label in labels(meal) {
                let name = label.trimmingCharacters(in: .whitespacesAndNewlines)
                let key = name.lowercased()
                guard !key.isEmpty, seen.insert(key).inserted else { continue }
                var count = counts[key] ?? Counts(name: name)
                if groupSharedMeals { count.mealIDs.insert(meal.id) }
                count.exposures += 1
                if reported { count.reports += 1 }
                if overlaps { count.overlaps += 1 }
                counts[key] = count
            }
        }
        // Equal counts alone cannot establish that foods were eaten together.
        let rows: [Counts]
        if groupSharedMeals {
            rows = Dictionary(grouping: counts.values, by: \.mealIDs).values.compactMap { group in
                guard var first = group.first else { return nil }
                first.name = group.map(\.name).sorted().joined(separator: " + ")
                return first
            }
        } else {
            rows = Array(counts.values)
        }
        return rows.map {
            FoodExposureEvidence(foodName: $0.name, observedMealCount: $0.exposures,
                mealsWithReportedSymptoms: $0.reports, overlappingMealCount: $0.overlaps)
        }.sorted {
            if $0.mealsWithReportedSymptoms != $1.mealsWithReportedSymptoms {
                return $0.mealsWithReportedSymptoms > $1.mealsWithReportedSymptoms
            }
            return $0.foodName.localizedStandardCompare($1.foodName) == .orderedAscending
        }
    }
}
