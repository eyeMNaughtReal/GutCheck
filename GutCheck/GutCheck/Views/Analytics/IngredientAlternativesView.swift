import SwiftUI

struct IngredientAlternativesView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(LocalUserService.self) private var userService
    @State private var groups: [IngredientSubstitutionGroup] = []
    @State private var loading = true
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GutCheckWellnessCard {
                    Text("Explore alternatives").font(.title2.weight(.semibold))
                    Text("Ideas based on restrictions you recorded, not foods inferred to cause symptoms.")
                    Text("These are not verified safe products or nutritionally equivalent replacements. Check ingredient labels, preparation and your clinician's guidance.")
                        .font(.footnote)
                }
                if loading {
                    ProgressView("Reading your food profile")
                } else if failed {
                    GutCheckWellnessCard {
                        Text("Your dietary profile could not be read.")
                        Button("Retry") { Task { await load() } }
                    }
                } else if groups.isEmpty {
                    GutCheckWellnessCard {
                        Text("No supported restriction matches yet.")
                        Text("This catalog supports selected dairy, wheat, mammalian-meat and other protein restrictions. Other restrictions may require individualized guidance.")
                            .font(.subheadline)
                        NavigationLink("Review my food profile") { DietaryProfileView() }
                    }
                } else {
                    ForEach(groups) { group in
                        GutCheckWellnessCard {
                            Text(group.restriction.food).font(.headline)
                            Text(group.restriction.kind.rawValue).font(.subheadline)
                            ForEach(group.compoundIDs, id: \.self) { id in
                                if let definition = CompoundExposureCatalog.definitions.first(where: { $0.id == id }) {
                                    HStack {
                                        CompoundIcon(compoundID: id).frame(width: 36, height: 36)
                                        VStack(alignment: .leading) {
                                            Text(definition.name)
                                            Text(definition.classification).font(.caption)
                                        }
                                    }
                                    .accessibilityElement(children: .combine)
                                }
                            }
                            if group.alternatives.isEmpty {
                                Text("The available ideas match another recorded restriction. No alternatives shown.")
                            } else {
                                ForEach(group.alternatives) { alternative in
                                    Divider()
                                    Text(alternative.name).font(.headline)
                                    Text(alternative.culinaryUse).font(.subheadline)
                                    Text(alternative.nutritionNote).font(.caption)
                                }
                            }
                            if let url = URL(string: group.sourceURL) {
                                Link("Nutrition and ingredient guidance", destination: url)
                                    .frame(minHeight: 44)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Ingredient alternatives")
        .task { await load() }
        .refreshable { await load() }
    }

    @MainActor
    private func load() async {
        loading = true
        failed = false
        groups = []
        defer { loading = false }
        do {
            let restrictions = try await LocalStorageService.shared.retrievePrivateData(
                type: "dietaryProfile", id: userService.currentProfileId, as: [DietaryRestriction].self
            ) ?? []
            guard !Task.isCancelled else { return }
            groups = IngredientSubstitutionService.groups(restrictions: restrictions)
        } catch {
            failed = true
        }
    }
}
