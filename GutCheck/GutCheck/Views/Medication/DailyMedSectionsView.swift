import SwiftUI

struct DailyMedSectionsView: View {
    let label: DailyMedLabel
    @State private var document: DailyMedSectionDocument?
    @State private var loading = false
    @State private var error = false
    @State private var request: Task<Void, Never>?
    @State private var reviewDigestiveTerms = false
    @State private var searchTerm = ""
    @State private var submittedTerm = ""

    private var reviewTerms: [String] {
        (reviewDigestiveTerms ? MedicationLabelReview.digestiveTerms : []) +
        (submittedTerm.isEmpty ? [] : [submittedTerm])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
            Text("Fictional label sections").font(.headline)
#else
            Text("Official label sections").font(.headline)
#endif
            Text("Read the full official label before drawing conclusions. These sections are not personalized medical advice or an interaction check.")
                .font(.footnote)
            if loading {
                ProgressView("Retrieving official label")
            } else if let document {
                Text("DailyMed · label version \(document.version)")
                    .font(.caption)
                Toggle("Find digestive symptom wording", isOn: $reviewDigestiveTerms)
                TextField("Find a food, medicine or other phrase", text: $searchTerm)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.search)
                    .onSubmit { submitTerm() }
                Button("Find wording in loaded sections") { submitTerm() }
                    .disabled(searchTerm.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if !submittedTerm.isEmpty {
                    Button("Clear search term") { submittedTerm = ""; searchTerm = "" }
                }
                Text("Search runs on this device. Matches are literal wording, not confirmed side effects or interactions. Negation, context and frequency must be read in the full section. No match is not a safety result.")
                    .font(.footnote)
                ForEach(DailyMedSectionKind.allCases) { kind in
                    let section = document.sections.first { $0.kind == kind }
                    DisclosureGroup(kind.title) {
                        if let narrative = section?.plainNarrative {
                            if !reviewTerms.isEmpty {
                                let matches = MedicationLabelReview.matches(terms: reviewTerms, in: narrative)
                                if !matches.isEmpty {
                                    Text("Wording found: " + matches.joined(separator: ", "))
                                        .font(.subheadline.weight(.medium))
                                } else {
                                    Text("No literal search-term match in this displayed section.")
                                        .font(.caption)
                                }
                            }
                            Text(verbatim: narrative)
                                .font(.body)
                                .textSelection(.enabled)
                        } else if section != nil {
                            Text("Read this section in the full official label to preserve tables, subsections and clinical formatting.")
                                .font(.subheadline)
                        } else {
                            Text("This section was not located in the supported label format. This does not establish absence of a warning, adverse reaction or interaction.")
                                .font(.subheadline)
                        }
                        if let url = label.sourceURL {
                            Link("Open full official label", destination: url)
                                .frame(minHeight: 44)
                        }
                    }
                    .padding(.vertical, 4)
                }
            } else {
                if error {
                    Text("Could not verify the selected label version or retrieve its sections. Search again for the current version or read the official label.")
                        .font(.subheadline)
                }
                Button(loadTitle) {
                    load()
                }
                .buttonStyle(GutCheckPrimaryButtonStyle())
            }
        }
        .onDisappear { request?.cancel(); loading = false }
    }

    private var loadTitle: String {
#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
        "Load fictional sections"
#else
        error ? "Retry label retrieval" : "Load official label sections"
#endif
    }

    private func submitTerm() {
        submittedTerm = String(searchTerm.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
    }

    @MainActor
    private func load() {
#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
        if label.id == DemoJournal.label.id {
            document = DailyMedSectionDocument(setID: label.id, version: "Fictional sample",
                sections: DailyMedSectionKind.allCases.map {
                    DailyMedSection(kind: $0, plainNarrative: "Fictional sample for testing text search. Example terms include nausea and bloating. No medical instructions.")
                })
            return
        }
#endif
        request?.cancel()
        loading = true
        error = false
        document = nil
        request = Task {
            do {
                let result = try await DailyMedReferenceService.labelSections(for: label)
                guard !Task.isCancelled else { return }
                document = result
                loading = false
            } catch {
                guard !Task.isCancelled else { return }
                self.error = true
                loading = false
            }
        }
    }
}
