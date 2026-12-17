import Foundation

struct PortionObservationGroup: Equatable {
    let mealCount: Int
    let mealsWithReports: Int
    let overlappingMealCount: Int
    let minGrams: Double
    let maxGrams: Double
}

struct PortionEvidence: Identifiable, Equatable {
    let foodName: String
    let medianGrams: Double
    let smaller: PortionObservationGroup
    let larger: PortionObservationGroup
    let excludedMissingWeightCount: Int
    var id: String { foodName }
}

enum PortionEvidenceCalculator {
    private struct Sample {
        let grams: Double
        let reported: Bool
        let overlapping: Bool
    }

    /// Descriptive comparison, not a dose-response estimate or safe portion.
    /// A minimum of three distinct meals per group limits tiny comparisons.
    static func calculate(meals: [Meal], symptoms: [Symptom], observationEnd: Date,
                          window: ClosedRange<TimeInterval> = 7200...28800,
                          generalSymptoms: [GeneralSymptomEntry] = []) -> [PortionEvidence] {
        guard window.lowerBound >= 0, window.upperBound.isFinite else { return [] }
        let unique = meals.deduplicatedKeepingNewest()
        let reportDates = SymptomObservation.dates(bowel: symptoms, general: generalSymptoms)
        var samples: [String: [Sample]] = [:]
        var missing: [String: Int] = [:]
        for meal in unique where meal.date.addingTimeInterval(window.upperBound) <= observationEnd {
            let start = meal.date.addingTimeInterval(window.lowerBound)
            let end = meal.date.addingTimeInterval(window.upperBound)
            let reported = SymptomObservation.hasReport(in: reportDates, from: start, through: end)
            let overlapping = unique.contains { other in
                other.id != meal.id && other.date.addingTimeInterval(window.lowerBound) <= end &&
                other.date.addingTimeInterval(window.upperBound) >= start
            }
            let foods = Dictionary(grouping: meal.foodItems) {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            }
            for (name, items) in foods where !name.isEmpty {
                let weights = items.compactMap(\.servingGrams)
                guard weights.count == items.count, weights.allSatisfy({ $0.isFinite && $0 > 0 }) else {
                    missing[name, default: 0] += 1
                    continue
                }
                let grams = weights.reduce(0, +)
                guard grams.isFinite else { missing[name, default: 0] += 1; continue }
                samples[name, default: []].append(Sample(grams: grams, reported: reported, overlapping: overlapping))
            }
        }
        func group(_ values: [Sample]) -> PortionObservationGroup? {
            guard values.count >= 3, let low = values.map(\.grams).min(), let high = values.map(\.grams).max() else { return nil }
            return PortionObservationGroup(mealCount: values.count,
                mealsWithReports: values.filter(\.reported).count,
                overlappingMealCount: values.filter(\.overlapping).count,
                minGrams: low, maxGrams: high)
        }
        return samples.compactMap { name, values -> PortionEvidence? in
            guard values.count >= 6 else { return nil }
            let sorted = values.map(\.grams).sorted()
            let midpoint = sorted.count / 2
            let median = sorted.count.isMultiple(of: 2)
                ? sorted[midpoint - 1] / 2 + sorted[midpoint] / 2 : sorted[midpoint]
            guard let smaller = group(values.filter { $0.grams <= median }),
                  let larger = group(values.filter { $0.grams > median }) else { return nil }
            return PortionEvidence(foodName: name, medianGrams: median, smaller: smaller,
                larger: larger, excludedMissingWeightCount: missing[name, default: 0])
        }.sorted {
            let a = $0.smaller.mealCount + $0.larger.mealCount
            let b = $1.smaller.mealCount + $1.larger.mealCount
            return a == b ? $0.foodName < $1.foodName : a > b
        }
    }
}
