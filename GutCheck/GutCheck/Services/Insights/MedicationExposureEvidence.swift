import Foundation

struct MedicationExposureEvidence: Identifiable, Equatable {
    let id: String
    let medicationName: String
    let observedDoseCount: Int
    let dosesFollowedByReports: Int
    let dosesWithMealOverlap: Int
    let dosesWithOtherDoseOverlap: Int
}

struct MedicationMealContext: Identifiable, Equatable {
    let id: String
    let medicationName: String
    let mealsWithPriorDose: Int
    let mealsWithPriorDoseAndReport: Int
    let mealsWithoutRecordedPriorDose: Int
    let mealsWithoutRecordedPriorDoseAndReport: Int
}

enum MedicationExposureCalculator {
    // Descriptive windows, not pharmacokinetic estimates. A recorded dose is
    // not a prescription, and no recorded dose does not establish non-use.
    static func calculate(doses: [MedicationDoseLog], meals: [Meal], symptoms: [Symptom],
                          observationEnd: Date, generalSymptoms: [GeneralSymptomEntry] = []) -> [MedicationExposureEvidence] {
        let reportDates = SymptomObservation.dates(bowel: symptoms, general: generalSymptoms)
        let unique = Dictionary(grouping: doses, by: \.id).compactMap { $0.value.first }
            .filter { $0.dateTaken <= observationEnd }
        let eligible = unique.filter { $0.dateTaken.addingTimeInterval(8 * 3600) <= observationEnd }
        return Dictionary(grouping: eligible, by: \.medicationId).map { id, records in
            var reports = 0, mealOverlap = 0, doseOverlap = 0
            for dose in records {
                let end = dose.dateTaken.addingTimeInterval(8 * 3600)
                if SymptomObservation.hasReport(in: reportDates, from: dose.dateTaken, through: end) { reports += 1 }
                if meals.contains(where: { $0.date <= end &&
                    $0.date.addingTimeInterval(8 * 3600) >= dose.dateTaken }) { mealOverlap += 1 }
                if unique.contains(where: { $0.id != dose.id && $0.dateTaken <= end &&
                    $0.dateTaken.addingTimeInterval(8 * 3600) >= dose.dateTaken }) { doseOverlap += 1 }
            }
            let name = records.max(by: { $0.dateTaken < $1.dateTaken })?.medicationName ?? "Medication"
            return MedicationExposureEvidence(id: id, medicationName: name,
                observedDoseCount: records.count, dosesFollowedByReports: reports,
                dosesWithMealOverlap: mealOverlap, dosesWithOtherDoseOverlap: doseOverlap)
        }.sorted { $0.medicationName == $1.medicationName ? $0.id < $1.id : $0.medicationName < $1.medicationName }
    }

    /// Restrict the same comparison to meals matching each compound. This is
    /// contextual stratification, not an interaction or causal estimate.
    static func compoundContext(doses: [MedicationDoseLog], meals: [Meal], symptoms: [Symptom],
                                observationEnd: Date, window: ClosedRange<TimeInterval> = 7200...28800,
                                generalSymptoms: [GeneralSymptomEntry] = []) -> [String: [MedicationMealContext]] {
        let unique = meals.deduplicatedKeepingNewest()
        var grouped: [String: [Meal]] = [:]
        for meal in unique {
            for definition in CompoundExposureCatalog.candidates(for: meal) {
                grouped[definition.id, default: []].append(meal)
            }
        }
        return grouped.reduce(into: [:]) { result, pair in
            let context = mealContext(doses: doses, meals: pair.value,
                                      symptoms: symptoms, observationEnd: observationEnd,
                                      window: window, generalSymptoms: generalSymptoms)
            if !context.isEmpty { result[pair.key] = context }
        }
    }

    static func mealContext(doses: [MedicationDoseLog], meals: [Meal], symptoms: [Symptom],
                            observationEnd: Date, window: ClosedRange<TimeInterval> = 7200...28800,
                            generalSymptoms: [GeneralSymptomEntry] = []) -> [MedicationMealContext] {
        guard window.lowerBound >= 0, window.upperBound.isFinite else { return [] }
        let reportDates = SymptomObservation.dates(bowel: symptoms, general: generalSymptoms)
        let eligible = meals.deduplicatedKeepingNewest().filter {
            $0.date.addingTimeInterval(window.upperBound) <= observationEnd
        }
        let observations = eligible.map { meal in
            (date: meal.date, reported: SymptomObservation.hasReport(in: reportDates,
                from: meal.date.addingTimeInterval(window.lowerBound),
                through: meal.date.addingTimeInterval(window.upperBound)))
        }
        let groups = Dictionary(grouping: doses.filter { $0.dateTaken <= observationEnd }, by: \.medicationId)
        return groups.compactMap { id, records -> MedicationMealContext? in
            let withDose = observations.filter { meal in
                records.contains { $0.dateTaken <= meal.date &&
                    $0.dateTaken >= meal.date.addingTimeInterval(-24 * 3600) }
            }
            let withoutDose = observations.count - withDose.count
            guard withDose.count >= 3, withoutDose >= 3 else { return nil }
            let withReports = withDose.filter(\.reported).count
            let allReports = observations.filter(\.reported).count
            return MedicationMealContext(id: id,
                medicationName: records.max(by: { $0.dateTaken < $1.dateTaken })?.medicationName ?? "Medication",
                mealsWithPriorDose: withDose.count, mealsWithPriorDoseAndReport: withReports,
                mealsWithoutRecordedPriorDose: withoutDose,
                mealsWithoutRecordedPriorDoseAndReport: allReports - withReports)
        }.sorted { $0.medicationName == $1.medicationName ? $0.id < $1.id : $0.medicationName < $1.medicationName }
    }
}
