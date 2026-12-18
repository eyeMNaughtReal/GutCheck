import SwiftUI

struct DigestiveTrendsCard: View {
    @State private var store = WellnessJournalStore.shared
    @State private var journal: WellnessJournal?
    @State private var unavailable = false
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var days = 7
    @State private var showCheckIn = false

    private var summary: DigestiveTrendSummary? {
        journal.map { DigestiveTrendSummary.calculate(journal: $0, through: .now, days: days) }
    }

    var body: some View {
        GutCheckWellnessCard {
            Label("Digestive symptom trends", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)
            if textSize.isAccessibilitySize {
                Picker("Review period", selection: $days) {
                    Text("7 days").tag(7)
                    Text("30 days").tag(30)
                }.pickerStyle(.menu)
            } else {
                Picker("Review period", selection: $days) {
                    Text("7 days").tag(7)
                    Text("30 days").tag(30)
                }.pickerStyle(.segmented)
            }
            if unavailable {
                Text("Independent symptom history is unavailable.")
                Button("Retry") { load() }
            } else if let summary {
                if let mean = summary.meanDiscomfort {
                    let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 16))
                    layout {
                        ZStack {
                            Circle().stroke(Color.secondary.opacity(0.18), lineWidth: 6)
                            Circle().trim(from: 0, to: CGFloat(summary.checkInCount) / CGFloat(days))
                                .stroke(ColorTheme.primary, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            if !textSize.isAccessibilitySize {
                                Text("\(summary.checkInCount)/\(days)").font(.caption.bold())
                            }
                        }
                        .frame(width: 70, height: 70)
                        .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(summary.checkInCount) of \(days) days rated").font(.caption)
                            Text("\(mean.formatted(.number.precision(.fractionLength(1))))/10 average discomfort").font(.headline)
                            Text("\(summary.zeroDays) days rated zero").font(.subheadline)
                        }
                    }.padding(.vertical, 6)
                } else {
                    Button { showCheckIn = true } label: {
                        Label("Check in for today", systemImage: "heart.fill")
                            .frame(minHeight: 44)
                    }
                }
                Text("The period includes today. Only rated days count toward the average.").font(.footnote)
                DisclosureGroup("Symptoms logged separately") {
                    if summary.symptoms.isEmpty {
                        Text("No independent symptom entries recorded in this period.")
                    } else {
                        ForEach(summary.symptoms) { row in
                            Text("\(row.kind.rawValue): \(row.count) entries")
                                .font(.subheadline)
                        }
                    }
                }
            } else {
                ProgressView()
            }
        }
        .sheet(isPresented: $showCheckIn) { WellnessEntryView(mode: .checkIn) }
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
