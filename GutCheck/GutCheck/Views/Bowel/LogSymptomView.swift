//
//  LogSymptomView.swift
//  GutCheck
//
//  Refactored symptom logging view using modular ViewModels and components
//  Updated for professional medical application design
//  Updated with Phase 2 Accessibility - February 23, 2026
//

import SwiftUI

private struct BristolIllustration: View {
    let type: StoolType

    var body: some View {
        Canvas { context, _ in
            let ink = GraphicsContext.Shading.color(Color(red: 0.62, green: 0.47, blue: 0.36))
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)), with: ink)
            }
            var path = Path()
            switch type {
            case .type1:
                for i in 0..<4 { oval(CGFloat(i * 12 + 2), i < 2 ? 8 : 10, 9, 9) }
            case .type2:
                for i in 0..<5 { oval(CGFloat(i * 9), CGFloat(5 + i % 3 * 2), 14, 14) }
            case .type3:
                context.fill(Path(roundedRect: CGRect(x: 1, y: 7, width: 48, height: 14), cornerRadius: 7), with: ink)
                path.move(to: CGPoint(x: 13, y: 7))
                path.addLines([CGPoint(x: 16, y: 12), CGPoint(x: 13, y: 16)])
                path.move(to: CGPoint(x: 29, y: 10))
                path.addLines([CGPoint(x: 25, y: 15), CGPoint(x: 30, y: 21)])
                path.move(to: CGPoint(x: 39, y: 7))
                path.addLine(to: CGPoint(x: 36, y: 13))
                context.stroke(path, with: .color(.black.opacity(0.35)), lineWidth: 2)
            case .type4:
                path.move(to: CGPoint(x: 6, y: 19))
                path.addCurve(to: CGPoint(x: 44, y: 10), control1: CGPoint(x: 25, y: -6), control2: CGPoint(x: 32, y: 31))
                context.stroke(path, with: ink, style: StrokeStyle(lineWidth: 11, lineCap: .round))
            case .type5:
                oval(1, 8, 16, 12)
                oval(19, 5, 14, 11)
                oval(34, 13, 15, 11)
            case .type6:
                path.move(to: CGPoint(x: 1, y: 18))
                path.addCurve(to: CGPoint(x: 21, y: 9), control1: CGPoint(x: -1, y: 9), control2: CGPoint(x: 12, y: 2))
                path.addQuadCurve(to: CGPoint(x: 34, y: 10), control: CGPoint(x: 30, y: 2))
                path.addQuadCurve(to: CGPoint(x: 49, y: 18), control: CGPoint(x: 49, y: 5))
                path.addQuadCurve(to: CGPoint(x: 29, y: 19), control: CGPoint(x: 41, y: 26))
                path.addQuadCurve(to: CGPoint(x: 1, y: 18), control: CGPoint(x: 18, y: 26))
                context.fill(path, with: ink)
            case .type7:
                path.move(to: CGPoint(x: 1, y: 16))
                path.addCurve(to: CGPoint(x: 30, y: 10), control1: CGPoint(x: 8, y: 2), control2: CGPoint(x: 18, y: 19))
                path.addCurve(to: CGPoint(x: 49, y: 16), control1: CGPoint(x: 36, y: 4), control2: CGPoint(x: 42, y: 10))
                path.addCurve(to: CGPoint(x: 1, y: 16), control1: CGPoint(x: 54, y: 25), control2: CGPoint(x: -3, y: 24))
                context.opacity = 0.8
                context.fill(path, with: ink)
            }
        }
        .frame(width: 50, height: 28)
        .accessibilityHidden(true)
    }
}

struct BristolScaleSelectionView: View {
    @Binding var selectedStoolType: StoolType?

    var body: some View {
        VStack(spacing: 9) {
            ForEach(StoolType.allCases, id: \.self) { type in
                let selected = selectedStoolType == type
                Button {
                    HapticManager.shared.bristolScaleSelected()
                    selectedStoolType = type
                } label: {
                    HStack(spacing: 10) {
                        BristolIllustration(type: type)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Type \(type.rawValue)").font(.body.weight(.medium))
                            Text(type.consistency).font(.subheadline).foregroundStyle(ColorTheme.secondaryText)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(ColorTheme.primary)
                    }
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(selected ? ColorTheme.primary.opacity(0.15) : Color(uiColor: .secondarySystemFill),
                                in: RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(selected ? ColorTheme.primary : Color.secondary.opacity(0.2)))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibleSelectable(label: "Type \(type.rawValue), \(type.consistency)", isSelected: selected)
                .accessibilityIdentifier(AccessibilityIdentifiers.SymptomLogger.bristolType(type.rawValue))
            }
        }
    }
}

struct DiscomfortSlider: View {
    @Binding var score: Int

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Discomfort")
                Spacer()
                Text("\(score)/10").monospacedDigit()
            }
            .font(.headline)
            .accessibilityHidden(true)
            Slider(value: Binding(get: { Double(score) }, set: { score = Int($0.rounded()) }), in: 0...10, step: 1)
                .tint(ColorTheme.primary)
                .frame(minHeight: 44)
                .accessibilityLabel("Discomfort")
                .accessibilityValue("\(score) out of 10")
            HStack {
                Text("None")
                Spacer()
                Text("Severe")
            }
            .font(.subheadline)
            .foregroundStyle(ColorTheme.secondaryText)
        }
    }
}

struct AdditionalSymptoms: View {
    @Binding var tags: Set<String>
    @Binding var urgency: UrgencyLevel
    @State private var expanded = false
    @ScaledMetric private var minimumWidth: CGFloat = 150

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Additional symptoms").font(.headline)
            choices(["urgency", "cramping", "bloating", "straining", "incomplete evacuation", "mucus"])
            if urgency != .none {
                Picker("Urgency", selection: $urgency) {
                    Text("Mild").tag(UrgencyLevel.mild)
                    Text("Moderate").tag(UrgencyLevel.moderate)
                    Text("Urgent").tag(UrgencyLevel.urgent)
                }
                .pickerStyle(.menu)
            }
            DisclosureGroup("More tags", isExpanded: $expanded) {
                choices(["pain", "blood", "constipation", "diarrhea", "normal"])
            }
        }
    }

    private func choices(_ names: [String]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimumWidth), alignment: .leading)], spacing: 2) {
            ForEach(names, id: \.self) { name in
                let active = tags.contains(name) || (name == "urgency" && urgency != .none)
                Button {
                    if name == "urgency" { urgency = active ? .none : .mild }
                    if active { tags.remove(name) } else { tags.insert(name) }
                } label: {
                    HStack {
                        Image(systemName: active ? "checkmark.circle.fill" : "circle").foregroundStyle(ColorTheme.primary)
                        Text(name.prefix(1).uppercased() + name.dropFirst())
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(active ? .isSelected : [])
                .accessibilityIdentifier(AccessibilityIdentifiers.SymptomLogger.tag(name))
            }
        }
    }
}

struct LogSymptomView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(LocalUserService.self) var userService
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSize
    private var inlineSave: Bool { typeSize.isAccessibilitySize || verticalSize == .compact }
    @State private var coordinator = LogSymptomViewModel()
    @State private var showProfileSheet = false
    @State private var infoTypeToShow: SymptomInfoType? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    symptomTimeSection

                    // Bristol Stool Scale
                    SectionHeader(title: "Bristol Stool Scale") {
                        infoTypeToShow = .bristol
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.SymptomLogger.bristolScaleSection)
                    BristolScaleSelectionView(selectedStoolType: $coordinator.selectedStoolType)

                    DiscomfortSlider(score: $coordinator.discomfortScore)
                    AdditionalSymptoms(tags: $coordinator.selectedTags, urgency: $coordinator.selectedUrgencyLevel)
                    DisclosureGroup("Notes") { notesSection }

                    if inlineSave { saveButton }
                    actionButtonsSection
                }
                .padding()
            }
            .background(ColorTheme.background)
            .safeAreaInset(edge: .bottom) {
                if !inlineSave {
                    saveButton.padding(.horizontal).padding(.vertical, 8)
                        .background(ColorTheme.cardBackground)
                }
            }
            .navigationTitle("Bowel movement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.disabled(coordinator.isSaving)
                }
            }
            .sheet(item: $infoTypeToShow) { infoType in
                SymptomInfoViews(infoType: infoType)
            }
            .alert("Bowel movement saved", isPresented: $coordinator.showingSuccessAlert) {
                Button("OK") { 
                    dismiss()
                }
            } message: {
                Text("Your bowel movement has been logged.")
            }
            .alert("Error", isPresented: $coordinator.showingErrorAlert) {
                Button("OK") { }
            } message: {
                Text(coordinator.errorMessage ?? "An unknown error occurred.")
            }
        }
    }
// Section header with info button
struct SectionHeader: View {
    let title: String
    let onInfo: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .typography(Typography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
                .accessibleHeader(title)
            Button(action: {
                HapticManager.shared.light()
                onInfo()
            }) {
                Image(systemName: "info.circle")
                    .typography(Typography.title3)
                    .foregroundStyle(ColorTheme.primary)
            }
            .accessibleButton(
                label: "Information about \(title)",
                hint: "Tap to learn more about \(title)"
            )
            Spacer()
        }
        .padding(.bottom, 2)
    }
}
// ...existing code...
    
    // MARK: - View Components
    
    private var symptomTimeSection: some View {
        JournalDateTimePicker(title: "Date & time", selection: $coordinator.symptomDate)
            .accessibilityIdentifier(AccessibilityIdentifiers.SymptomLogger.dateTimeButton)
    }
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Notes")
                .typography(Typography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
            
            TextEditor(text: $coordinator.notes)
                .typography(Typography.body)
                .frame(minHeight: 100)
                .padding(12)
                .background(ColorTheme.cardBackground)
                .clipShape(.rect(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(ColorTheme.border.opacity(0.3), lineWidth: 1)
                )
                .accessibleFormField(label: "Notes")
                .accessibilityHint("Add any additional details about your symptoms")
                .accessibilityIdentifier(AccessibilityIdentifiers.SymptomLogger.notesField)
        }
        .padding()
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
    }
    
    private var saveButton: some View {
        // Save button
        Button(action: {
            HapticManager.shared.dataSaved()
            coordinator.saveSymptom()
        }) {
            HStack(spacing: 8) {
                if coordinator.isSaving {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.9)
                        .accessibleDecorative()
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .typography(Typography.title3)
                        .accessibleDecorative()
                }

                Text(coordinator.isSaving ? "Saving..." : "Save bowel movement · \(coordinator.discomfortScore)/10")
                    .typography(Typography.button)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(coordinator.isFormValid ? GutCheckBrand.plum : ColorTheme.disabled)
            )
        }
        .disabled(!coordinator.isFormValid || coordinator.isSaving)
        .accessibleButton(
            label: coordinator.isSaving ? "Saving bowel movement" : "Save bowel movement, discomfort \(coordinator.discomfortScore) out of 10",
            hint: coordinator.isFormValid
                ? "Save this bowel movement"
                : "Complete Bristol Scale selection to enable saving"
        )
        .accessibilityIdentifier(AccessibilityIdentifiers.SymptomLogger.saveButton)
    }

    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // Clear button
                Button(action: {
                    HapticManager.shared.light()
                    coordinator.resetForm()
                    AccessibilityAnnouncement.announce("Form cleared")
                }) {
                    Text("Clear")
                        .typography(Typography.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(ColorTheme.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(ColorTheme.cardBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(ColorTheme.border.opacity(0.3), lineWidth: 1)
                        )
                }
                .disabled(!coordinator.hasChanges)
                .accessibleButton(
                    label: "Clear",
                    hint: coordinator.hasChanges 
                        ? "Clear all entered symptom information"
                        : "No changes to clear"
                )
                
            }
        }
        .padding()
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
    }

}

// MARK: - Component Stubs

#if DEBUG
#Preview {
    LogSymptomView()
        .environment(LocalUserService.shared)
}
#endif
