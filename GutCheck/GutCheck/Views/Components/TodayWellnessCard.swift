import SwiftUI

struct TodayWellnessCard: View {
    @State private var store = WellnessJournalStore.shared
    @State private var entry: DailyWellnessEntry?
    @State private var unavailable = false
    @State private var showingCheckIn = false
    @AppStorage("gutcheck.showCompanion") private var showCompanion = true
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GutCheckWellnessCard {
            Label("How are you feeling today?", systemImage: "heart.circle")
                .font(.headline)
            if unavailable {
                Text("Your wellness journal is unavailable.").font(.subheadline)
                Button("Retry") { load() }
            } else if let entry {
                Text("Digestive discomfort: \(entry.discomfort)/10")
                    .font(.title3.weight(.semibold))
                Text("Your recorded rating today").font(.caption)
                if showCompanion {
                    HStack(spacing: 8) {
                        GusCompanionView(expression: .celebrating).frame(width: 64, height: 64)
                        Text("Thanks for recording how you feel. Every entry matters.").font(.subheadline)
                    }
                }
            } else {
                Text("Take a moment to record how you feel, even on a day without symptoms.")
                    .font(.subheadline)
            }
            Button(entry == nil ? "Daily check-in" : "Update today's check-in") {
                showingCheckIn = true
            }
            .buttonStyle(GutCheckPrimaryButtonStyle())
            .disabled(unavailable)
        }
        .task { load() }
        .onChange(of: store.revision) { _, _ in load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { load() }
        }
        .sheet(isPresented: $showingCheckIn, onDismiss: load) {
            WellnessEntryView(mode: .checkIn)
        }
    }

    private func load() {
        do {
            entry = try store.load().checkIn(on: .now)
            unavailable = false
        } catch {
            entry = nil
            unavailable = true
        }
    }
}
