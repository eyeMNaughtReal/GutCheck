//
//  LogMedicationDoseView.swift
//  GutCheck
//
//  Quick-log screen: pick a medication from your active list,
//  confirm the time taken, and save the dose record.
//

import SwiftUI

struct LogMedicationDoseView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var viewModel = LogMedicationDoseViewModel()
    @Environment(\.dismiss) private var dismiss

    /// Presents medication entry straight from the empty state.
    @State private var showingAddMedication = false

    var onSave: (() -> Void)?

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    loadingView
                } else if viewModel.availableMedications.isEmpty {
                    emptyStateView
                } else {
                    logForm
                }
            }
            .scrollContentBackground(.hidden)
            .background(ColorTheme.background)
            .navigationTitle(textSize >= .xxxLarge ? "Dose" : "Medication dose")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarItems }
            .alert("Dose Logged!", isPresented: $viewModel.showingSuccessAlert) {
                Button("Done") {
                    onSave?()
                    dismiss()
                }
            } message: {
                if let med = viewModel.selectedMedication {
                    Text("\(med.name) logged at \(viewModel.dateTaken.formatted(date: .omitted, time: .shortened)).")
                }
            }
            .alert("Error", isPresented: $viewModel.showingErrorAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.loadingState.errorMessage ?? "An error occurred. Please try again.")
            }
            // Reloads on save, so adding a medication replaces the empty state
            // with the form in place rather than making someone dismiss this
            // screen and open it again.
            .sheet(isPresented: $showingAddMedication) {
                AddMedicationView {
                    Task { await viewModel.loadActiveMedications() }
                }
            }
        }
        .task { await viewModel.loadActiveMedications() }
    }

    // MARK: - Form

    private var logForm: some View {
        Form {
            // ── Medication picker ─────────────────────────────────────
            Section(header: Text("Which medication?")) {
                Picker("Medication", selection: $viewModel.selectedMedication) {
                    ForEach(viewModel.availableMedications) { med in
                        MedicationPickerRow(medication: med).tag(Optional(med))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }

            Section("What did you take?") {
                Toggle("Amount unknown", isOn: $viewModel.amountUnknown)
                if !viewModel.amountUnknown {
                    TextField("Amount actually taken", text: $viewModel.actualAmountText)
                        .keyboardType(.decimalPad)
                    TextField("Unit (e.g. mg, mL, tablets)", text: $viewModel.actualUnit)
                }
                JournalDateTimePicker(title: "Date & time", selection: $viewModel.dateTaken)
                Text("Enter the amount you took or mark it unknown. Logging won’t change your listed instructions.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            // ── Dosage summary (read-only, derived from selected med) ─
            if let med = viewModel.selectedMedication, med.dosage.amount > 0 {
                DisclosureGroup("Listed medication instructions") {
                    HStack {
                        Label("Amount", systemImage: "pills")
                        Spacer()
                        Text("\(formattedAmount(med.dosage.amount)) \(med.dosage.unit)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Label("Schedule", systemImage: "repeat")
                        Spacer()
                        Text(med.dosage.frequency.displayName)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // ── Notes ─────────────────────────────────────────────────
            Section(header: Text("Notes (Optional)")) {
                ZStack(alignment: .topLeading) {
                    if viewModel.notes.isEmpty {
                        Text("e.g. Took with food, felt nauseous after…")
                            .foregroundStyle(.tertiary)
                            .typography(Typography.body)
                            .padding(.top, 8)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 72)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .tint(ColorTheme.primary)
    }

    // MARK: - Subviews

    private var loadingView: some View {
        ProgressView("Loading medications…")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyStateView: some View {
        ScrollView {
            VStack(spacing: 16) {
                JournalWelcome(title: "What did you take?", detail: "First, add the medication to your list. Then you can record a dose.", tint: .lilac)
                Button { showingAddMedication = true } label: {
                    Label("Add Medication", systemImage: "plus.circle.fill")
                }
                .buttonStyle(GutCheckPrimaryButtonStyle())
            }
            .padding()
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Group {
                if viewModel.isSaving {
                    ProgressView()
                } else {
                    Button("Log Dose") { viewModel.saveDose() }
                        .fontWeight(.semibold)
                        .disabled(!viewModel.isFormValid)
                }
            }
        }
    }

    // MARK: - Helpers

    private func formattedAmount(_ amount: Double) -> String {
        MedicationAmount.format(amount)
    }
}

// MARK: - Medication Picker Row

private struct MedicationPickerRow: View {
    let medication: MedicationRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(medication.name)
                .typography(Typography.body)
            if medication.dosage.amount > 0 {
                Text("\(formattedAmount(medication.dosage.amount)) \(medication.dosage.unit) · \(medication.dosage.frequency.displayName)")
                    .typography(Typography.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(medication.dosage.frequency.displayName)
                    .typography(Typography.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func formattedAmount(_ amount: Double) -> String {
        MedicationAmount.format(amount)
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    LogMedicationDoseView()
}
#endif
