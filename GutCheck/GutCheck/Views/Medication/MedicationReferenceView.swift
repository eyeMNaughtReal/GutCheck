import SwiftUI

struct MedicationReferenceView: View {
    @Environment(\.colorScheme) private var scheme
    let journalEvidence: MedicationExposureEvidence?
    let journalMealContext: MedicationMealContext?
    @State private var query: String
    @State private var submittedQuery = ""
    @AppStorage(ExternalLookupProvider.dailyMed.preferenceKey) private var dailyMedConsent = false
    private var dailyMedAllowed: Bool { dailyMedConsent && ExternalLookupProvider.dailyMed.isAvailableInBuild }
    @State private var results: [DailyMedLabel] = []
    @State private var currentPage = 0
    @State private var hasMore = false
    @State private var loading = false
    @State private var error: String?
    @State private var selected: DailyMedLabel?
    @State private var confirmedProduct = false
    @State private var request: Task<Void, Never>?

    init(journalEvidence: MedicationExposureEvidence? = nil, journalMealContext: MedicationMealContext? = nil) {
        self.journalEvidence = journalEvidence
        self.journalMealContext = journalMealContext
        _query = State(initialValue: journalEvidence?.medicationName ?? "")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let evidence = journalEvidence {
                    GutCheckWellnessCard {
                        Text("Your recorded observations").font(.headline)
                        Text(evidence.medicationName).font(.subheadline.weight(.semibold))
                        Text("\(evidence.dosesFollowedByReports) of \(evidence.observedDoseCount) recorded doses were followed by a timed symptom report within eight hours.")
                        Text("\(evidence.dosesWithMealOverlap) dose windows overlapped meal windows.")
                        if let context = journalMealContext {
                            Text("Prior 24-hour dose recorded: \(context.mealsWithPriorDoseAndReport) of \(context.mealsWithPriorDose) meals followed by a report.")
                            Text("No prior dose recorded: \(context.mealsWithoutRecordedPriorDoseAndReport) of \(context.mealsWithoutRecordedPriorDose) meals followed by a report.")
                        }
                        Text("These are local journal observations, not documented adverse reactions. The name below is prefilled for convenience; nothing is searched until you submit it.")
                            .font(.footnote)
                    }
                }
                GutCheckWellnessCard {
                    Label("Medication information", systemImage: "text.book.closed").font(.title2.weight(.semibold))
                    Text("Find published product labeling from DailyMed, a service of the U.S. National Library of Medicine.")
                    Text("Search is optional. Your entered name and any selected product label identifier are sent to DailyMed, not your journal, profile or dose history. Do not enter personal details.")
                        .font(.footnote)
#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
                    Button("Show fictional label results") {
                        submittedQuery = "Demo A"
                        results = [DemoJournal.label]
                    }.frame(minHeight: 44)
#endif
                    NavigationLink("Manage online lookup permissions") { ExternalLookupSettingsView() }
                    if !dailyMedAllowed {
                        Text("DailyMed lookup is off or unavailable in this build. You can still record medications manually.").font(.footnote)
                    }
                    TextField("Generic or brand medication name", text: $query)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .onSubmit { if dailyMedAllowed { startSearch() } }
                    Button("Search DailyMed") { startSearch() }
                        .buttonStyle(GutCheckPrimaryButtonStyle())
                        .disabled(!dailyMedAllowed || query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loading)
                }
                if let error {
                    GutCheckWellnessCard {
                        Text(error)
                        Button("Retry search") { startSearch() }
                    }
                }
                if !submittedQuery.isEmpty {
                    GutCheckWellnessCard {
                        Text("Product labels for \(submittedQuery)").font(.headline)
                        Text("Different strengths, manufacturers and formulations can have different instructions. Results are candidates, not verified matches.")
                            .font(.subheadline)
                        if results.isEmpty && !loading && error == nil {
                            Text("No matching labels found. Try the exact generic or brand name, or ask a pharmacist.")
                        }
                        ForEach(results) { label in
                            Button {
                                confirmedProduct = false
                                selected = label
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(label.title).font(.subheadline.weight(.medium))
                                    Text("Published \(label.publishedDate) · version \(label.splVersion)")
                                        .font(.caption)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                            Divider()
                        }
                        if loading { ProgressView("Looking up labels") }
                        if hasMore && !loading {
                            Button("Load more product labels") { loadNextPage() }
                                .frame(minHeight: 44)
                        }
                    }
                }
                GutCheckWellnessCard {
                    Text("What to look for on the official label").font(.headline)
                    Label("Adverse reactions: documented possible effects", systemImage: "list.bullet.clipboard")
                    Label("Drug interactions: other medications or foods mentioned in the label", systemImage: "arrow.triangle.branch")
                    Label("Warnings and precautions: important safety information", systemImage: "exclamationmark.shield")
                    Text("Product labeling is not a comprehensive interaction check. GutCheck does not determine whether a drug caused your symptoms, recommend medication changes or guarantee that a combination is safe.")
                        .font(.footnote)
                }
            }
            .padding()
            .foregroundStyle(GutCheckBrand.text(scheme))
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Medication reference")
        .onDisappear { request?.cancel(); loading = false }
        .onChange(of: dailyMedAllowed) { _, allowed in
            if !allowed {
                request?.cancel()
                results = []; submittedQuery = ""; selected = nil
                loading = false; hasMore = false; error = nil
            }
        }
        .sheet(item: $selected) { label in
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(label.title).font(.headline)
                        Text("Published \(label.publishedDate) · version \(label.splVersion)").font(.caption)
                        Text("Compare the name, strength, formulation and manufacturer with your package or pharmacy record. Ask your pharmacist if uncertain.")
                        Toggle("I have checked the product identity", isOn: $confirmedProduct)
                        if let url = label.sourceURL {
                            Link(destination: url) {
                                Label("Open official label to verify product", systemImage: "arrow.up.right.square")
                                    .frame(minHeight: 44)
                            }
                            // The full label is available before confirmation so the user can check the product.
                        }
                        if confirmedProduct {
                            DailyMedSectionsView(label: label).id(label.id)
                        }
                        Text("The linked label may have been updated since this search. Read the full current label, including tables and warnings. This reference is not a medication recommendation.")
                            .font(.footnote)
                    }
                    .padding()
                }
                .navigationTitle("Verify product")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { selected = nil }
                    }
                }
            }
        }
    }

    @MainActor
    private func startSearch() {
        guard dailyMedAllowed else { error = ExternalLookupConsentError.disabled.localizedDescription; return }
        request?.cancel()
        submittedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        results = []
        currentPage = 0
        hasMore = false
        error = nil
        load(page: 1)
    }

    @MainActor
    private func loadNextPage() {
        guard dailyMedAllowed, !loading, hasMore else { return }
        load(page: currentPage + 1)
    }

    @MainActor
    private func load(page: Int) {
        let name = submittedQuery
        loading = true
        error = nil
        request = Task {
            do {
                let response = try await DailyMedReferenceService.search(name: name, page: page)
                guard !Task.isCancelled else { return }
                var seen = Set(results.map(\.id))
                results.append(contentsOf: response.data.filter { seen.insert($0.id).inserted })
                currentPage = page
                hasMore = response.hasMore
                loading = false
            } catch {
                guard !Task.isCancelled else { return }
                self.error = "Could not retrieve medication labels. Check the name or connection and try again."
                loading = false
            }
        }
    }
}
