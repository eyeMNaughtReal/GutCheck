import SwiftUI

struct ExternalLookupSettingsView: View {
    @AppStorage(ExternalLookupProvider.usda.preferenceKey) private var usda = false
    @AppStorage(ExternalLookupProvider.openFoodFacts.preferenceKey) private var off = false
    @AppStorage(ExternalLookupProvider.dailyMed.preferenceKey) private var dailyMed = false

    var body: some View {
        Form {
            JournalWelcome(title: "You choose what to share", detail: "Lookups are optional and off by default. Manual entry and local analysis work without them.", tint: .sage)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            Section("Food information") {
                Toggle("USDA FoodData Central", isOn: $usda)
                    .disabled(!ExternalLookupProvider.usda.isAvailableInBuild)
                if !ExternalLookupProvider.usda.isAvailableInBuild { Text("Not available in this build.").font(.caption) }
                Text("Sends food search terms, including food names recognized from photos or speech, and request metadata to USDA.")
                    .font(.footnote)
                Toggle("Open Food Facts", isOn: $off)
                    .disabled(!ExternalLookupProvider.openFoodFacts.isAvailableInBuild)
                if !ExternalLookupProvider.openFoodFacts.isAvailableInBuild { Text("Not available in this build.").font(.caption) }
                Text("Sends food search terms or scanned barcodes and request metadata to Open Food Facts.")
                    .font(.footnote)
            }
            Section("Medication information") {
                Toggle("DailyMed", isOn: $dailyMed)
                    .disabled(!ExternalLookupProvider.dailyMed.isAvailableInBuild)
                if !ExternalLookupProvider.dailyMed.isAvailableInBuild { Text("Not available in this build.").font(.caption) }
                Text("Sends medication names you submit and public label identifiers to the National Library of Medicine. A medication name can reveal health information.")
                    .font(.footnote)
            }
            Section {
                Text("These providers may retain request information, including IP addresses. Do not enter identifying details. You can turn any service off at any time. Turning it off prevents new app lookup requests; it cannot recall a request already sent or delete provider records. Opening external website links is a separate action.")
                    .font(.footnote)
                Button("Disable all online lookups", role: .destructive) {
                    usda = false
                    off = false
                    dailyMed = false
                    ExternalLookupProvider.revokeAll()
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(ColorTheme.background)
        .navigationTitle("Online lookups")
    }
}
