import Foundation

struct CompoundCoOccurrence: Identifiable, Equatable {
    let id: String
    let name: String
    let sharedMealCount: Int
    let sharedMealsWithReports: Int
    let independentlyMatchedMealCount: Int
    let independentlyMatchedMealsWithReports: Int
}

struct CompoundContextEvidence: Equatable {
    let sourceIngredients: [String]
    let otherCompounds: [CompoundCoOccurrence]
}

enum CompoundContextCalculator {
    static func calculate(
        meals: [Meal],
        symptoms: [Symptom],
        observationEnd: Date,
        window: ClosedRange<TimeInterval> = 7200...28800,
        generalSymptoms: [GeneralSymptomEntry] = []
    ) -> [String: CompoundContextEvidence] {
        guard window.lowerBound >= 0, window.upperBound.isFinite else { return [:] }

        // Match the completed-window and symptom rules in FoodExposureCalculator.
        let uniqueMeals = meals.deduplicatedKeepingNewest()
        let reportDates = SymptomObservation.dates(bowel: symptoms, general: generalSymptoms)
        let observations = uniqueMeals.filter {
            $0.date.addingTimeInterval(window.upperBound) <= observationEnd
        }.map { meal in
            let candidates = CompoundExposureCatalog.candidates(for: meal)
            let start = meal.date.addingTimeInterval(window.lowerBound)
            let end = meal.date.addingTimeInterval(window.upperBound)
            let report = SymptomObservation.hasReport(in: reportDates, from: start, through: end)
            return (meal: meal, ids: Set(candidates.map(\.id)), reported: report)
        }

        var result: [String: CompoundContextEvidence] = [:]
        for definition in CompoundExposureCatalog.definitions {
            let exposed = observations.filter { $0.ids.contains(definition.id) }
            guard !exposed.isEmpty else { continue }
            let sources = exposed.reduce(into: Set<String>()) { set, observation in
                set.formUnion(CompoundExposureCatalog.matchedSources(for: definition, in: observation.meal))
            }
            let alternatives = CompoundExposureCatalog.definitions.compactMap { other -> CompoundCoOccurrence? in
                guard other.id != definition.id else { return nil }
                let shared = exposed.filter { $0.ids.contains(other.id) }
                guard !shared.isEmpty else { return nil }
                let separate = exposed.filter { !$0.ids.contains(other.id) }
                return CompoundCoOccurrence(
                    id: other.id, name: other.name,
                    sharedMealCount: shared.count,
                    sharedMealsWithReports: shared.filter(\.reported).count,
                    independentlyMatchedMealCount: separate.count,
                    independentlyMatchedMealsWithReports: separate.filter(\.reported).count
                )
            }.sorted {
                if $0.sharedMealCount != $1.sharedMealCount { return $0.sharedMealCount > $1.sharedMealCount }
                return $0.id < $1.id
            }
            result[definition.id] = CompoundContextEvidence(
                sourceIngredients: sources.sorted(), otherCompounds: alternatives
            )
        }
        return result
    }
}
