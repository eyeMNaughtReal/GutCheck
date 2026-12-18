import SwiftUI

/// Journal events cannot be recorded in the future. Keep both native
/// controls reachable when the combined picker outgrows its row.
struct JournalDateTimePicker: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let title: LocalizedStringKey
    @Binding var selection: Date

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.headline)
                DatePicker("Date", selection: $selection, in: ...Date.now, displayedComponents: .date)
                    .labelsHidden()
                DatePicker("Time", selection: $selection, in: ...Date.now, displayedComponents: .hourAndMinute)
                    .labelsHidden()
            }
        } else {
            DatePicker(title, selection: $selection, in: ...Date.now)
                .datePickerStyle(.compact)
        }
    }
}
