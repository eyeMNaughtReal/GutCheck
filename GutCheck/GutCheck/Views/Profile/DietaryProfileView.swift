import SwiftUI

enum DietaryRestrictionKind: String, Codable, CaseIterable, Identifiable {
    case allergy = "Allergy"
    case intolerance = "Intolerance"
    case medical = "Medical restriction"
    case preference = "Preference"
    var id: String { rawValue }
}

struct DietaryRestriction: Codable, Identifiable, Equatable {
    var id = UUID()
    var food: String
    var kind: DietaryRestrictionKind
}

struct DietaryProfileView: View {
    @Environment(LocalUserService.self) private var userService
    @State private var entries: [DietaryRestriction] = []
    @State private var food = ""
    @State private var kind: DietaryRestrictionKind = .allergy
    @State private var loaded = false
    @State private var busy = false
    @State private var error: String?

    private let storageType = "dietaryProfile"
    private var profileID: String { userService.currentProfileId }

    var body: some View {
        Form {
            JournalWelcome(title: "Foods to keep in mind", detail: "Add known allergies, restrictions or preferences. Journal patterns can’t diagnose an allergy.", tint: .sage)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            Section("Your restrictions") {
                if !loaded {
                    if error == nil { ProgressView() }
                    else { Button("Retry loading") { Task { await load() } }.disabled(busy) }
                } else if entries.isEmpty {
                    Text("No restrictions recorded.")
                } else {
                    ForEach(entries) { entry in
                        VStack(alignment: .leading) {
                            Text(entry.food)
                            Text(entry.kind.rawValue).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        var updated = entries
                        updated.remove(atOffsets: offsets)
                        Task { await save(updated) }
                    }
                    .deleteDisabled(busy)
                }
            }
            Section("Add a restriction") {
                TextField("Food or ingredient", text: $food)
                Picker("Type", selection: $kind) {
                    ForEach(DietaryRestrictionKind.allCases) { value in
                        Text(value.rawValue).tag(value)
                    }
                }
                Button("Add") {
                    let name = food.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    let updated = entries + [DietaryRestriction(food: name, kind: kind)]
                    Task {
                        if await save(updated) { food = "" }
                    }
                }
                .disabled(!loaded || busy || food.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .disabled(!loaded || busy)
            if let error {
                Section { Text(error).foregroundStyle(.secondary) }
            }
            Section {
                Text("Stored in encrypted local storage. Historical meal suggestions exclude recorded text matches. This is not comprehensive allergen screening. Always verify ingredients and follow medical guidance.")
                    .font(.footnote)
            }
        }
        .scrollContentBackground(.hidden)
        .background(ColorTheme.background)
        .navigationTitle("My food profile")
        .task { await load() }
    }

    @MainActor
    private func load() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        error = nil
        do {
            entries = try await LocalStorageService.shared.retrievePrivateData(
                type: storageType, id: profileID, as: [DietaryRestriction].self
            ) ?? []
            loaded = true
        } catch {
            loaded = false
            self.error = "Could not read your dietary profile. Existing data has not been overwritten."
        }
    }

    @MainActor
    @discardableResult
    private func save(_ updated: [DietaryRestriction]) async -> Bool {
        guard loaded, !busy else { return false }
        busy = true
        defer { busy = false }
        do {
            try await LocalStorageService.shared.storePrivateData(updated, type: storageType, id: profileID)
            entries = updated
            error = nil
            return true
        } catch {
            self.error = "Could not save your changes. Please try again."
            return false
        }
    }
}
