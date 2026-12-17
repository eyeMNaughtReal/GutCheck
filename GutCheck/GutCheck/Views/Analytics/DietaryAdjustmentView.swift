import SwiftUI

struct DietaryAdjustmentView: View {
    @Environment(LocalUserService.self) private var userService
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase
    @State private var plans: [DietaryAdjustmentPlan] = []
    @State private var description = ""
    @State private var duration = 14
    @State private var severity: Int?
    @State private var now = Date.now
    @State private var loading = true
    @State private var loaded = false
    @State private var saving = false
    @State private var error: String?
    @State private var confirmEnd = false
    @State private var acknowledged = false

    private let storageType = "dietaryAdjustments"
    private var active: DietaryAdjustmentPlan? {
        plans.first { $0.isActive(on: now) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GutCheckWellnessCard {
                    Text("My dietary adjustments").font(.title2.weight(.semibold))
                    Text("Observe a dietary change you have already chosen with appropriate guidance. Track a seven-day baseline, confirm when your change actually begins, then compare your own daily digestive symptom ratings.")
                    Text("Do not challenge known allergens, stop prescribed treatment, or start a restrictive diet based on GutCheck. Stop tracking a change if it is unsuitable or causes concerning symptoms.")
                        .font(.footnote)
                }
                if loading {
                    ProgressView("Loading your adjustment journal")
                } else if !loaded {
                    GutCheckWellnessCard {
                        Text("Your adjustment journal could not be opened.")
                        Button("Retry") { Task { await load() } }
                    }
                } else {
                    if let plan = active {
                        activeCard(plan)
                    } else {
                        newPlanCard
                    }
                    ForEach(plans.filter { $0.id != active?.id }) { plan in
                        GutCheckWellnessCard {
                            Text(plan.description).font(.headline)
                            Text(plan.ended ? "Stopped" : "Observation period ended").font(.caption)
                            summaryRows(plan)
                        }
                    }
                }
                if let error {
                    Text(error).font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Dietary adjustments")
        .task { await load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { updateToday() }
        }
        .confirmationDialog("Stop this adjustment journal?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("Stop tracking", role: .destructive) {
                guard let plan = active, let index = plans.firstIndex(where: { $0.id == plan.id }) else { return }
                var updated = plans
                updated[index].stop(on: Date.now)
                Task { _ = await save(updated) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your previous check-ins will be kept. This does not change your medical or dietary instructions.")
        }
    }

    private var newPlanCard: some View {
        GutCheckWellnessCard {
            Text("Start a personal observation").font(.headline)
            TextField("Describe the change you intend to make", text: $description, axis: .vertical)
                .textFieldStyle(.roundedBorder)
            Picker("Days after baseline", selection: $duration) {
                ForEach([7, 14, 28], id: \.self) { days in Text("\(days) days").tag(days) }
            }
            Toggle("I understand this journal is not a medical recommendation.", isOn: $acknowledged)
            Button("Begin seven-day baseline") {
                let text = description.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty, active == nil else { return }
                let plan = DietaryAdjustmentPlan(description: text, start: Date.now, observationDays: duration)
                Task {
                    if await save([plan] + plans) {
                        description = ""
                        acknowledged = false
                        severity = nil
                        updateToday()
                    }
                }
            }
            .buttonStyle(GutCheckPrimaryButtonStyle())
            .disabled(saving || !acknowledged || description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private func activeCard(_ plan: DietaryAdjustmentPlan) -> some View {
        GutCheckWellnessCard {
            Text(plan.description).font(.headline)
            if let phase = plan.phase(for: now) {
                Text("\(phase.rawValue) · Day \(plan.dayIndex(for: now) + 1)")
                    .font(.subheadline)
            }
            if plan.phase(for: now) == nil {
                Text("Baseline period ended. Begin follow-up only when your chosen adjustment actually starts.")
                    .font(.subheadline)
                Button("Confirm adjustment has begun") {
                    guard let index = plans.firstIndex(where: { $0.id == plan.id }) else { return }
                    var updated = plans
                    updated[index].beginObservation(on: Date.now)
                    Task { _ = await save(updated); updateToday() }
                }
                .buttonStyle(GutCheckPrimaryButtonStyle())
                .disabled(saving)
            } else {
                Text("How much digestive discomfort did you experience today?").font(.headline)
            Text("0 = none · 10 = worst imaginable").font(.caption)
            Picker("Daily discomfort", selection: $severity) {
                Text("Select a rating").tag(nil as Int?)
                ForEach(0...10, id: \.self) { score in
                    Text("\(score)").tag(Optional(score))
                }
            }
            Button("Save today's check-in") {
                let date = Date.now
                guard let severity, plan.phase(for: date) != nil,
                      let index = plans.firstIndex(where: { $0.id == plan.id }) else { updateToday(); return }
                var updated = plans
                updated[index].record(severity: severity, on: date)
                Task { _ = await save(updated); updateToday() }
            }
            .buttonStyle(GutCheckPrimaryButtonStyle())
            .disabled(severity == nil || saving)
            }
            summaryRows(plan)
            Button("Stop tracking", role: .destructive) { confirmEnd = true }
                .disabled(saving)
        }
    }

    private func summaryRows(_ plan: DietaryAdjustmentPlan) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(AdjustmentPhase.allCases, id: \.self) { phase in
                let summary = plan.summary(for: phase, through: now)
                VStack(alignment: .leading, spacing: 4) {
                    Text(phase.rawValue).font(.subheadline.weight(.semibold))
                    Text("\(summary.recordedDays) of \(summary.expectedDays) elapsed days rated")
                    if let mean = summary.meanSeverity {
                        Text("Average recorded discomfort: \(mean.formatted(.number.precision(.fractionLength(1)))) / 10")
                    } else {
                        Text("No ratings recorded")
                    }
                }
                .font(.caption)
            }
            Text("Only explicit ratings are averaged. Missing days are not zero. Different meals, medications and other factors can influence these observations; a change in averages is not proof of benefit.")
                .font(.footnote)
        }
    }

    @MainActor
    private func updateToday() {
        now = .now
        severity = active?.severity(for: now)
    }

    @MainActor
    private func load() async {
        guard !saving else { return }
        loading = true
        loaded = false
        error = nil
        defer { loading = false }
        do {
            plans = try await LocalStorageService.shared.retrievePrivateData(
                type: storageType, id: userService.currentProfileId, as: [DietaryAdjustmentPlan].self
            ) ?? []
            loaded = true
            updateToday()
        } catch {
            self.error = "Existing records have not been overwritten."
        }
    }

    @MainActor
    private func save(_ updated: [DietaryAdjustmentPlan]) async -> Bool {
        guard loaded, !saving else { return false }
        saving = true
        defer { saving = false }
        do {
            try await LocalStorageService.shared.storePrivateData(updated, type: storageType, id: userService.currentProfileId)
            plans = updated
            error = nil
            return true
        } catch {
            self.error = "Could not save your changes. Try again."
            return false
        }
    }
}
