import SwiftUI

struct DigestiveTrendsCard: View {
    @State private var store = WellnessJournalStore.shared
    @State private var journal: WellnessJournal?
    @State private var unavailable = false
    @State private var days = 30

    private var summary: DigestiveTrendSummary? {
        journal.map { DigestiveTrendSummary.calculate(journal: $0, through: .now, days: days) }
    }

    var body: some View {
        GutCheckWellnessCard {
            Label("Digestive symptom trends", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)
            Picker("Review period", selection: $days) {
                Text("7 days").tag(7)
                Text("30 days").tag(30)
            }
            .pickerStyle(.segmented)
            if unavailable {
                Text("Independent symptom history is unavailable.")
                Button("Retry") { load() }
            } else if let summary {
                Text("\(summary.checkInCount) of \(days) days have a recorded discomfort rating.")
                if let mean = summary.meanDiscomfort {
                    Text("Mean recorded discomfort: \(mean.formatted(.number.precision(.fractionLength(1))))/10")
                        .font(.headline)
                    Text("\(summary.zeroDays) days explicitly rated zero.")
                        .font(.caption)
                } else {
                    Text("No daily ratings recorded yet.")
                }
                Divider()
                Text("Independent symptom entries").font(.headline)
                if summary.symptoms.isEmpty {
                    Text("No independent symptom entries recorded in this period.")
                } else {
                    ForEach(summary.symptoms) { row in
                        Text("\(row.kind.rawValue): \(row.count) entries")
                            .font(.subheadline)
                    }
                }
                Text("Today is included. Missing days are not symptom-free days. These counts are not diagnoses or bowel-event counts.")
                    .font(.footnote)
            } else {
                ProgressView()
            }
        }
        .task(id: store.revision) { load() }
    }

    private func load() {
        do {
            journal = try store.load()
            unavailable = false
        } catch {
            journal = nil
            unavailable = true
        }
    }
}
