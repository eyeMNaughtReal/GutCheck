import SwiftUI

struct GutCheckMethodologyView: View {
    var body: some View {
        List {
            Section("Medical decisions") {
                Text("GutCheck is a personal digestive health journal, not a diagnostic, treatment, allergy clearance or medication interaction tool. Consult a qualified healthcare professional before making medical decisions. Do not use the app to delay urgent care.")
            }
            Section("How observations are calculated") {
                Text("Food observations count distinct logged meals in completed 0–2, 2–8 or 8–24 hour windows, and whether timed symptoms were recorded. Overlapping meals may contribute to the same report. Missing reports are not evidence of tolerance.")
                Text("Compound candidates match recorded ingredient names. Concentration, cross-contact and individual immune response are not measured. Portion and preparation comparisons need at least three meals in each group; this does not make them clinical evidence.")
                Text("Medication observations use completed eight-hour dose windows and recorded doses in the prior 24 hours of meals. These are not pharmacological reaction windows or interaction estimates. Do not change medication without your prescriber.")
                Text("Nutrient averages describe days with usable values, not complete intake or absorption. Photo and voice recognition are suggestions; verify the food, ingredients and portion before recording.")
                Text("Historical journal entries may contain estimates or ingredient assumptions from older versions. Review those entries rather than assuming all historical ingredient lists were confirmed.")
            }
            Section("Data sources and attribution") {
                Link("USDA FoodData Central", destination: URL(string: "https://fdc.nal.usda.gov/")!)
                Text("Public-domain food data. Values may vary by serving and preparation.")
                    .font(.caption)
                Link("Open Food Facts", destination: URL(string: "https://world.openfoodfacts.org/")!)
                Link("Open Database License (ODbL 1.0)", destination: URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")!)
                Text("Community-contributed product data; always verify the actual product label. The sources do not endorse GutCheck.")
                    .font(.caption)
                Link("DailyMed — medication labeling", destination: URL(string: "https://dailymed.nlm.nih.gov/dailymed/")!)
                Link("NIDDK — digestive diseases", destination: URL(string: "https://www.niddk.nih.gov/health-information/digestive-diseases")!)
                Link("CDC — alpha-gal syndrome", destination: URL(string: "https://www.cdc.gov/alpha-gal-syndrome/about/index.html")!)
                Link("Monash University — FODMAP information", destination: URL(string: "https://www.monashfodmap.com/about-fodmap-and-ibs/")!)
            }
            Section("License and support") {
                Link("Apple standard terms of use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                Link("Email GutCheck support", destination: URL(string: "mailto:gutcheckapp@protonmail.com")!)
                Text("Do not send private health records, journal exports or credentials to support.")
                    .font(.caption)
            }
        }
        .navigationTitle("Methodology & sources")
    }
}
