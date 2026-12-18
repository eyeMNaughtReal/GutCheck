import SwiftUI

struct MedicationEvidenceCard: View {
    let evidence: [MedicationExposureEvidence]
    let mealWindow: MealObservationWindow
    let mealContext: [MedicationMealContext]
    let isLoading: Bool
    let unavailable: Bool

    var body: some View {
        GutCheckWellnessCard {
            Label("Medication observations", systemImage: "pills")
                .font(.headline)
            Text("Last 30 days · Recorded doses and timed symptom reports")
                .font(.subheadline)
            if isLoading {
                ProgressView()
            } else if unavailable {
                Text("Medication observations could not be loaded. Pull down to retry.")
            } else if evidence.isEmpty {
                Text("No recorded doses with a completed eight-hour observation window yet.")
            } else {
                ForEach(evidence) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.medicationName).font(.headline)
                        Text("\(item.dosesFollowedByReports) of \(item.observedDoseCount) doses followed by a report within 8 hours")
                            .font(.subheadline)
                        ProgressView(value: Double(item.dosesFollowedByReports), total: Double(item.observedDoseCount))
                            .tint(GutCheckBrand.plum)
                        Text("\(item.dosesWithMealOverlap) dose windows overlapped meal windows")
                        Text("\(item.dosesWithOtherDoseOverlap) dose windows overlapped other recorded doses")
                        if let context = mealContext.first(where: { $0.id == item.id }) {
                            Divider()
                            Text("Meal context · reports \(mealWindow.title) after meals").font(.subheadline.weight(.semibold))
                            Text("Dose recorded in prior 24 hours: \(context.mealsWithPriorDoseAndReport) of \(context.mealsWithPriorDose) meals followed by a report")
                            Text("No dose recorded in prior 24 hours: \(context.mealsWithoutRecordedPriorDoseAndReport) of \(context.mealsWithoutRecordedPriorDose) meals followed by a report")
                        } else {
                            Text("Not enough meals in both dose-recording groups to compare.")
                        }
                        NavigationLink {
                            MedicationReferenceView(journalEvidence: item,
                                journalMealContext: mealContext.first { $0.id == item.id })
                        } label: {
                            Label("Review label alongside these observations", systemImage: "text.book.closed")
                                .frame(minHeight: 44)
                        }
                    }
                    .font(.caption)
                    .accessibilityElement(children: .combine)
                    Divider()
                }
            }
            NavigationLink {
                MedicationReferenceView()
            } label: {
                Label("Look up official medication information", systemImage: "text.book.closed")
                    .frame(minHeight: 44)
            }
            Text("The eight- and 24-hour windows are journal comparisons, not drug-specific action periods. Missing dose or symptom records do not establish non-use or tolerance. These observations do not diagnose side effects or interactions. Do not change medication or dosage based on them; review concerns with your pharmacist or prescriber.")
                .font(.footnote)
        }
    }
}
