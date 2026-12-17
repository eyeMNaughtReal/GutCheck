import SwiftUI

/// Nonblocking guidance. Completion is stored per tip on this device.
struct GutCheckFirstUseTip: View {
    let title: String
    let message: String
    let icon: String
    @AppStorage private var dismissed: Bool

    init(id: String, title: String, message: String, icon: String = "lightbulb") {
        self.title = title
        self.message = message
        self.icon = icon
        _dismissed = AppStorage(wrappedValue: false, "gutcheck.tip." + id)
    }

    var body: some View {
        if !dismissed {
            GutCheckWellnessCard {
                Label(title, systemImage: icon).font(.headline)
                Text(message).font(.subheadline)
                Button("Got it") { dismissed = true }
                    .frame(minHeight: 44)
                    .accessibilityHint("Dismiss this tip")
            }
        }
    }
}
