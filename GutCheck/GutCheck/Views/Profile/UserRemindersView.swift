import SwiftUI
import UserNotifications
import EventKit

/// Compatibility route for the retired reminders screen.
/// An actionable notification preference will be added only when the new
/// evidence-review pipeline is connected and tested.
struct UserRemindersView: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            GutCheckWellnessCard {
                Label("Insight notifications", systemImage: "bell.badge")
                    .font(.headline)
                Text("Scheduled logging and medication reminders have been retired.")
                Text("Notifications about newly available journal observations are planned, but not enabled in this build. You can still review your observations in Insights.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("If you previously synced reminders to Apple Reminders, existing copies remain there. Review them separately, especially medication reminders.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(GutCheckBrand.inset)
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Insight notifications")
    }
}

struct ReminderSection<Content: View>: View {
    let title: String
    let color: Color
    @ViewBuilder let content: () -> Content  // ✅ ViewBuilder added
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .typography(Typography.headline)
                .foregroundStyle(color)
            VStack(spacing: 12) {
                content()
            }
            .padding()
            .background(ColorTheme.cardBackground)
            .clipShape(.rect(cornerRadius: 12))
            .shadow(color: ColorTheme.shadowColor.opacity(0.06), radius: 2, x: 0, y: 1)
        }
    }
}

#Preview {
    NavigationStack {
        UserRemindersView()
    }
}
