import SwiftUI

struct DailyMedSectionsView: View {
    let label: DailyMedLabel
    @State private var document: DailyMedSectionDocument?
    @State private var loading = false
    @State private var error = false
    @State private var request: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Official label sections").font(.headline)
            Text("Read the full official label before drawing conclusions. These sections are not personalized medical advice or an interaction check.")
                .font(.footnote)
            if loading {
                ProgressView("Retrieving official label")
            } else if let document {
                Text("DailyMed · label version \(document.version)")
                    .font(.caption)
                ForEach(DailyMedSectionKind.allCases) { kind in
                    let section = document.sections.first { $0.kind == kind }
                    DisclosureGroup(kind.title) {
                        if let narrative = section?.plainNarrative {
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
                Button(error ? "Retry label retrieval" : "Load official label sections") {
                    load()
                }
                .buttonStyle(GutCheckPrimaryButtonStyle())
            }
        }
        .onDisappear { request?.cancel(); loading = false }
    }

    @MainActor
    private func load() {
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
