//
//  LocalStorageSettingsView.swift
//  GutCheck
//
//  View for inspecting the on-device store.
//
//  Created by Mark Conley on 8/18/25.
//

import SwiftUI
import SwiftData

struct LocalStorageSettingsView: View {
    @Environment(SwiftDataStack.self) private var stack

    @State private var showingClearDataAlert = false
    @State private var showingEraseError = false
    @State private var isErasing = false
    @State private var countsUnavailable = false
    @State private var storeSize: String = "Calculating…"
    @State private var recordCounts: RecordCounts?

    private struct RecordCounts {
        var meals = 0
        var symptoms = 0
        var medications = 0
        var doses = 0
    }

    var body: some View {
        List {
            Section("Storage Status") {
                HStack {
                    Image(systemName: "internaldrive")
                        .foregroundStyle(ColorTheme.primary)
                    Text("SwiftData Store")
                    Spacer()
                    Text("Active")
                        .foregroundStyle(ColorTheme.primary)
                        .typography(Typography.caption)
                }

                HStack {
                    Image(systemName: "lock.shield")
                        .foregroundStyle(ColorTheme.primary)
                    Text("Data Protection")
                    Spacer()
                    Text("Configured")
                        .foregroundStyle(ColorTheme.primary)
                        .typography(Typography.caption)
                }

                HStack {
                    Image(systemName: "iphone")
                        .foregroundStyle(ColorTheme.primary)
                    Text("Location")
                    Spacer()
                    Text("This device only")
                        .foregroundStyle(.secondary)
                        .typography(Typography.caption)
                }
            }

            if let counts = recordCounts {
                Section("Stored Records") {
                    LabeledContent("Meals", value: "\(counts.meals)")
                    LabeledContent("Symptoms", value: "\(counts.symptoms)")
                    LabeledContent("Medications", value: "\(counts.medications)")
                    LabeledContent("Doses", value: "\(counts.doses)")
                }
            }

            if countsUnavailable {
                Section { Text("Record counts could not be read. This does not mean your journal is empty.").font(.footnote) }
            }

            Section("Storage Information") {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundStyle(ColorTheme.primary)
                    Text("Database Size")
                    Spacer()
                    Text(storeSize)
                        .foregroundStyle(.secondary)
                        .typography(Typography.caption)
                }
            }

            Section("Data Management") {
                Button(role: .destructive) {
                    showingClearDataAlert = true
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text("Erase All Data")
                    }
                }
                .disabled(isErasing)
            }
        }
        .scrollContentBackground(.hidden)
        .background(ColorTheme.background)
        .navigationTitle("Local Storage")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await refreshStats()
        }
        .alert("Erase All Data", isPresented: $showingClearDataAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Erase", role: .destructive) {
                guard !isErasing else { return }
                isErasing = true
                Task {
                    defer { isErasing = false }
                    do {
                        try await LocalUserService.shared.deleteAllLocalData()
                    } catch {
                        showingEraseError = true
                    }
                    await refreshStats()
                }
            }
        } message: {
            // The old copy promised the data was still in the cloud. It isn't —
            // this is the only copy, so the warning has to say so.
            Text("This removes GutCheck’s local journal and profile. It cannot be undone. Export selected information first if needed. Copies already shared, older backups and records held by Apple Health or other services are not erased here.")
        }
        .alert("Could not complete deletion", isPresented: $showingEraseError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Some data may already have been removed. Retry erasing local data or contact support.")
        }
    }

    private func refreshStats() async {
        do {
            recordCounts = try RecordCounts(
                meals: stack.context.fetchCount(FetchDescriptor<StoredMeal>()),
                symptoms: stack.context.fetchCount(FetchDescriptor<StoredSymptom>()),
                medications: stack.context.fetchCount(FetchDescriptor<StoredMedication>()),
                doses: stack.context.fetchCount(FetchDescriptor<StoredMedicationDose>())
            )
            countsUnavailable = false
        } catch {
            recordCounts = nil
            countsUnavailable = true
        }
        storeSize = Self.formattedStoreSize()
    }

    /// Sums the store and its SQLite journal files — the write-ahead log can be
    /// a meaningful share of the total, so reporting the store alone understates it.
    private static func formattedStoreSize() -> String {
        let bytes = SwiftDataStack.storeFileURLs.reduce(into: Int64(0)) { total, url in
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            total += (attributes?[.size] as? Int64) ?? 0
        }

        guard bytes > 0 else { return "Empty" }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

#Preview {
    NavigationStack {
        LocalStorageSettingsView()
            .environment(SwiftDataStack.shared)
    }
}
