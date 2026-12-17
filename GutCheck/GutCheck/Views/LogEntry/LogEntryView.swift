import SwiftUI

struct LogEntryView: View {
    @Environment(AppRouter.self) var router
    @Environment(\.colorScheme) private var scheme
    @State private var showingDose = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("What would you like to log?")
                    .font(.title2.bold())
                Text("Every entry helps you understand your body.")
                    .font(.body)
                GutCheckWellnessCard {
                    Button {
                        router.startMealLogging()
                    } label: {
                        Label("Food and drink", systemImage: "fork.knife")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Text("Record a meal, snack or beverage.")
                        .font(.subheadline)
                    Divider()
                    Button {
                        router.startSymptomLogging()
                    } label: {
                        Label("Symptoms and bowel movements", systemImage: "heart.text.square")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Text("Record digestive symptoms and stool details.")
                        .font(.subheadline)
                    Divider()
                    Button { showingDose = true } label: {
                        Label("Medication dose", systemImage: "pills.fill")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Text("Record a dose you actually took.")
                        .font(.subheadline)
                }
                Button("Cancel") { router.dismissSheet() }
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(GutCheckBrand.link(scheme))
            }
            .padding()
            .foregroundStyle(GutCheckBrand.text(scheme))
        }
        .background(GutCheckBrand.background(scheme))
        .sheet(isPresented: $showingDose) { LogMedicationDoseView() }
    }
}

struct LogOptionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 15) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundStyle(color)
                
                Text(title)
                    .typography(Typography.headline)
                    .foregroundStyle(.primary)
            }
            .frame(width: 120, height: 120)
            .background(color.opacity(0.1))
            .clipShape(.rect(cornerRadius: 20))
        }
    }
}

#Preview {
    LogEntryView()
        .environment(AppRouter.shared)
}
