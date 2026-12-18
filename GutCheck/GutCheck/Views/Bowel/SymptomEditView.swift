import SwiftUI

struct SymptomEditView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var editedSymptom: Symptom
    var onSave: (Symptom) -> Void
    var onComplete: (() -> Void)? = nil
    
    // State for UI components to match LogSymptomView
    @State private var selectedStoolType: StoolType?
    @State private var selectedPainLevel: Int = 0
    @State private var selectedUrgencyLevel: UrgencyLevel = .none
    @State private var tags: Set<String>
    @State private var notes: String = ""
    @State private var symptomDate: Date = Date.now
    @State private var isSaving = false
    @State private var showingSuccessAlert = false

    init(symptom: Symptom, onSave: @escaping (Symptom) -> Void, onComplete: (() -> Void)? = nil) {
        _editedSymptom = State(initialValue: symptom)
        self.onSave = onSave
        self.onComplete = onComplete
        // Initialize UI state from symptom
        _selectedStoolType = State(initialValue: symptom.stoolType)
        _selectedPainLevel = State(initialValue: symptom.painLevel.intValue)
        _selectedUrgencyLevel = State(initialValue: symptom.urgencyLevel)
        _tags = State(initialValue: Set(symptom.tags))
        _notes = State(initialValue: symptom.notes ?? "")
        _symptomDate = State(initialValue: symptom.date)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Symptom Time
                    SymptomEditTimeSection(symptomDate: $symptomDate)

                    // Bristol Stool Scale
                    Text("Bristol Stool Scale")
                        .typography(Typography.title3)
                        .fontWeight(.semibold)
                        .foregroundStyle(ColorTheme.primaryText)
                        .padding(.bottom, 2)
                    BristolScaleSelectionView(selectedStoolType: $selectedStoolType)

                    if let score = Binding($editedSymptom.discomfortScore) {
                        DiscomfortSlider(score: score)
                    } else {
                        Picker("Pain level", selection: $selectedPainLevel) {
                            ForEach(PainLevel.allCases, id: \.self) { level in
                                Text(level.displayName).tag(level.rawValue)
                            }
                        }
                    }
                    AdditionalSymptoms(tags: $tags, urgency: $selectedUrgencyLevel)

                    // Notes
                    SymptomEditNotesSection(notes: $notes)

                    // Action buttons
                    SymptomEditActionButtons(
                        isSaving: isSaving,
                        isFormValid: isFormValid,
                        onSave: { saveChanges() },
                        onCancel: { dismiss() }
                    )
                }
                .padding()
            }
            .background(ColorTheme.background)
            .navigationTitle("Edit Symptom")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Symptom Updated", isPresented: $showingSuccessAlert) {
                Button("OK") { 
                    onComplete?()
                }
            } message: {
                Text("Your symptom has been successfully updated.")
            }
        }
    }
    
    private var isFormValid: Bool {
        selectedStoolType != nil
    }
    
    private func saveChanges() {
        guard let stoolType = selectedStoolType else { return }
        
        isSaving = true
        
        // Update the symptom with new values
        var updatedSymptom = editedSymptom
        updatedSymptom.date = symptomDate
        updatedSymptom.stoolType = stoolType
        updatedSymptom.tags = tags.sorted()
        updatedSymptom.painLevel = editedSymptom.discomfortScore.map { LogSymptomViewModel.category(forDiscomfort: $0) } ?? LogSymptomViewModel.painLevel(forPickerIndex: selectedPainLevel)
        updatedSymptom.urgencyLevel = selectedUrgencyLevel
        updatedSymptom.notes = notes.isEmpty ? nil : notes
        
        // Call the onSave closure which will handle the backend save
        onSave(updatedSymptom)
        
        // Show success feedback and reset state
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            isSaving = false
            showingSuccessAlert = true
        }
    }
}

// MARK: - Extracted Subviews

struct SymptomEditTimeSection: View {
    @Binding var symptomDate: Date
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Symptom Time")
                .typography(Typography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
            DatePicker(
                "",
                selection: $symptomDate,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.compact)
            .tint(ColorTheme.primary)
        }
        .padding()
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
    }
}

struct SymptomEditNotesSection: View {
    @Binding var notes: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Notes")
                .typography(Typography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
            
            TextEditor(text: $notes)
                .frame(minHeight: 100)
                .padding(12)
                .background(ColorTheme.cardBackground)
                .clipShape(.rect(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(ColorTheme.border.opacity(0.3), lineWidth: 1)
                )
        }
        .padding()
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
    }
}

struct SymptomEditActionButtons: View {
    let isSaving: Bool
    let isFormValid: Bool
    let onSave: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            // Save button
            Button(action: onSave) {
                HStack(spacing: 8) {
                    if isSaving {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.9)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .typography(Typography.title3)
                    }
                    
                    Text(isSaving ? "Saving..." : "Save Changes")
                        .typography(Typography.headline)
                        .fontWeight(.semibold)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(isFormValid ? ColorTheme.primary : ColorTheme.disabled)
                )
            }
            .disabled(!isFormValid || isSaving)
            
            // Cancel button
            Button(action: onCancel) {
                Text("Cancel")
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
        }
        .padding()
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
    }
}

// Preview with mock data
#Preview {
    SymptomEditView(
        symptom: Symptom(
            date: Date.now,
            stoolType: .type4,
            painLevel: .moderate,
            urgencyLevel: .mild,
            notes: "Edit notes here",
            createdBy: "testUser"
        ),
        onSave: { _ in }
    )
}
