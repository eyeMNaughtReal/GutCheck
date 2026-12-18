import SwiftUI

struct LogEntryView: View {
    @Environment(AppRouter.self) var router
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            JournalEntryChoices().padding()
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("New entry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { router.dismissSheet() }
            }
        }
    }
}

struct JournalEntryChoices: View {
    @Environment(AppRouter.self) private var router
    @State private var showingDose = false
    @State private var showingGeneralSymptom = false
    @State private var showingCheckIn = false

    var body: some View {
        VStack(spacing: 12) {
            Text("What would you like to log?").font(.headline).accessibilityAddTraits(.isHeader)
            Button { router.startMealLogging() } label: {
                JournalChoice(title: "Food and drink", detail: "A meal, snack or drink", icon: "fork.knife", tint: .apricot)
            }
            Button { router.startSymptomLogging() } label: {
                JournalChoice(title: "Bowel movement", detail: "Stool type, pain and urgency", icon: "toilet", tint: .sky)
            }
            .accessibilityLabel("Log bowel movement")
            Button { showingGeneralSymptom = true } label: {
                JournalChoice(title: "Digestive symptom", detail: "Bloating, pain, nausea and more", icon: "waveform.path.ecg", tint: .rose)
            }
            .accessibilityLabel("Log digestive symptom")
            Button { showingCheckIn = true } label: {
                JournalChoice(title: "Daily wellness check-in", detail: "How your gut felt today", icon: "heart.fill", tint: .sage)
            }
            Button { showingDose = true } label: {
                JournalChoice(title: "Medication dose", detail: "What you took and when", icon: "pills.fill", tint: .lilac)
            }
            .accessibilityLabel("Log medication dose")
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showingDose) { LogMedicationDoseView() }
        .sheet(isPresented: $showingGeneralSymptom) { WellnessEntryView(mode: .symptom) }
        .sheet(isPresented: $showingCheckIn) { WellnessEntryView(mode: .checkIn) }
    }
}

#Preview {
    LogEntryView()
        .environment(AppRouter.shared)
}
