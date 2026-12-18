import SwiftUI

struct DigestiveConditionProfileView: View {
    @State private var profile = DigestiveConditionProfile()
    @State private var selected: DigestiveCondition?
    @State private var status: ConditionReportStatus?
    @State private var loaded = false
    @State private var error: String?
    @State private var symptoms: [GeneralSymptomEntry] = []
    @State private var symptomHistoryUnavailable = false

    var body: some View {
        Form {
            JournalWelcome(title: "A little more context", detail: "Share only what you want to track. Your choices won’t change food restrictions or medication instructions.", tint: .sky)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            Section("Conditions you report") {
                if !loaded {
                    Button("Retry loading profile") { load() }
                } else if profile.entries.isEmpty {
                    Text("No conditions recorded.")
                } else {
                    ForEach(profile.entries) { entry in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(entry.condition.rawValue).font(.headline)
                            Text(entry.status.rawValue).font(.caption)
                            Text(entry.condition.trackingPrompt).font(.subheadline)
                            if !symptomHistoryUnavailable && !entry.condition.symptomKinds.isEmpty {
                                let count = symptoms.filter { entry.condition.symptomKinds.contains($0.kind) }.count
                                Text("\(count) selected symptom entries in the last 30 days. These are not diagnostic criteria.")
                                    .font(.caption)
                            }
                            if let url = entry.condition.referenceURL {
                                Link("Read clinical information", destination: url)
                                    .frame(minHeight: 44)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { offsets in
                        let conditions = offsets.map { profile.entries[$0].condition }
                        save { updated in
                            for condition in conditions { updated.remove(condition) }
                        }
                    }
                }
            }
            Section("Add or update a condition") {
                Picker("Condition", selection: $selected) {
                    Text("Choose a condition").tag(nil as DigestiveCondition?)
                    ForEach(DigestiveCondition.allCases) { condition in
                        Text(condition.rawValue).tag(Optional(condition))
                    }
                }
                Picker("Status", selection: $status) {
                    Text("Choose a status").tag(nil as ConditionReportStatus?)
                    ForEach(ConditionReportStatus.allCases) { value in
                        Text(value.rawValue).tag(Optional(value))
                    }
                }
                Button("Save condition") {
                    guard let selected, let status else { return }
                    save { $0.set(selected, status: status) }
                }
                .disabled(selected == nil || status == nil)
            }
            .disabled(!loaded)
            if symptomHistoryUnavailable {
                Section { Text("Symptom history could not be loaded. Your condition profile is separate.") }
            }
            if let error {
                Section { Text(error).foregroundStyle(.secondary) }
            }
            Section {
                Text("Stored in your encrypted local profile. Tracking prompts are educational; they are not a personalized treatment plan. Consult your care team before dietary changes, especially if conditions overlap.")
                    .font(.footnote)
            }
        }
        .scrollContentBackground(.hidden)
        .background(ColorTheme.background)
        .navigationTitle("Digestive conditions")
        .task { load() }
    }

    private func load() {
        do {
            profile = try LocalStorageService.shared.readPrivateData(type: "digestiveConditions",
                id: LocalUserService.currentProfileId, as: DigestiveConditionProfile.self) ?? DigestiveConditionProfile()
            loaded = true
            error = nil
        } catch {
            loaded = false
            self.error = "Could not read your condition profile. Existing records have not been overwritten."
        }
        do {
            let end = Date.now
            let start = Calendar.current.date(byAdding: .day, value: -30, to: end) ?? end
            symptoms = try WellnessJournalStore.shared.load().symptoms.filter {
                $0.isValid && $0.date >= start && $0.date <= end
            }
            symptomHistoryUnavailable = false
        } catch {
            symptoms = []
            symptomHistoryUnavailable = true
        }
    }

    private func save(_ change: (inout DigestiveConditionProfile) -> Void) {
        guard loaded, !LocalUserService.shared.isLoading else { return }
        do {
            var updated = try LocalStorageService.shared.readPrivateData(type: "digestiveConditions",
                id: LocalUserService.currentProfileId, as: DigestiveConditionProfile.self) ?? DigestiveConditionProfile()
            change(&updated)
            try LocalStorageService.shared.writePrivateData(updated, type: "digestiveConditions",
                id: LocalUserService.currentProfileId)
            profile = updated
            error = nil
        } catch {
            self.error = "Could not save your condition profile. Please try again."
        }
    }
}
