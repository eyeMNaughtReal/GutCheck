import SwiftUI

/// Nonblocking guidance. Completion is stored per tip on this device.
struct GutCheckFirstUseTip: View {
    let title: String
    let message: String
    let icon: String
    @AppStorage private var dismissed: Bool

    static func resetAll() {
        for id in ["today", "journal", "log", "insights", "nutrition", "dose"] {
            UserDefaults.standard.removeObject(forKey: "gutcheck.tip." + id)
        }
    }

    init(id: String, title: String, message: String, icon: String = "lightbulb") {
        self.title = title
        self.message = message
        self.icon = icon
        _dismissed = AppStorage(wrappedValue: false, "gutcheck.tip." + id)
    }

    var body: some View {
        if !dismissed {
            GutCheckWellnessCard {
                HStack(alignment: .firstTextBaseline) {
                    Image(systemName: icon).accessibilityHidden(true)
                    Text(title).fixedSize(horizontal: false, vertical: true)
                }
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                Text(message).font(.subheadline)
                Button("Got it") { dismissed = true }
                    .buttonStyle(.plain)
                    .foregroundStyle(ColorTheme.primary)
                    .frame(minHeight: 44)
                    .accessibilityHint("Dismiss this tip")
            }
        }
    }
}
