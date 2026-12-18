//
//  MedicationListView.swift
//  GutCheck
//
//  Displays the user's active and past medications, with the ability
//  to add new entries manually and delete existing ones.
//

import SwiftUI

struct MedicationListView: View {
    @State private var viewModel = MedicationViewModel()

    /// Record currently open in the edit sheet.
    @State private var medicationToEdit: MedicationRecord?

    // MARK: - Body

    var body: some View {
        Group {
            if viewModel.isLoading {
                loadingView
            } else if viewModel.allMedications.isEmpty {
                ScrollView { emptyStateView }
            } else {
                medicationList
            }
        }
        .scrollContentBackground(.hidden)
        .background(ColorTheme.background)
        .navigationTitle("My Medications")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.showingAddMedication = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add medication")
            }
        }
        .sheet(isPresented: $viewModel.showingAddMedication) {
            AddMedicationView {
                Task { await viewModel.loadMedications() }
            }
        }
        .sheet(item: $medicationToEdit) { medication in
            AddMedicationView(medication: medication) {
                Task { await viewModel.loadMedications() }
            }
        }
        .confirmationDialog(
            "Delete \"\(viewModel.medicationToDelete?.name ?? "this medication")\"?",
            isPresented: $viewModel.showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                guard let med = viewModel.medicationToDelete else { return }
                Task { await viewModel.deleteMedication(med) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove the medication from your records.")
        }
        .alert("Error", isPresented: $viewModel.showingErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.loadingState.errorMessage ?? "An error occurred.")
        }
        .refreshable { await viewModel.loadMedications() }
        .task { await viewModel.loadMedications() }
    }

    // MARK: - Subviews

    private var loadingView: some View {
        ProgressView("Loading medications…")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var medicationList: some View {
        List {
            // ── Active ────────────────────────────────────────────────
            if !viewModel.activeMedications.isEmpty {
                Section(header: Text("Current")) {
                    ForEach(viewModel.activeMedications) { med in
                        Button { beginEditing(med) } label: {
                            HStack {
                                MedicationRowView(medication: med)
                                Spacer()
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens medication details")
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                deleteButton(for: med)
                                editButton(for: med)
                            }
                    }
                }
            }

            // ── Past ──────────────────────────────────────────────────
            if !viewModel.inactiveMedications.isEmpty {
                Section(header: Text("Past Medications")) {
                    ForEach(viewModel.inactiveMedications) { med in
                        Button { beginEditing(med) } label: {
                            HStack {
                                MedicationRowView(medication: med)
                                Spacer()
                                Image(systemName: "chevron.right").accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens medication details")
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                deleteButton(for: med)
                                editButton(for: med)
                            }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private var emptyStateView: some View {
        VStack(spacing: 18) {
            JournalWelcome(title: "Your medications", detail: "Add a medication once, then choose it from your list each time you log a dose.", tint: .lilac)
            Button {
                viewModel.showingAddMedication = true
            } label: {
                Label("Add Medication", systemImage: "plus.circle.fill")
                    .typography(Typography.headline)
                    .padding(.horizontal, 8)
            }
            .buttonStyle(GutCheckPrimaryButtonStyle())
            .accessibilityLabel("Add your first medication")
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    /// HealthKit records are owned by Apple Health — editing them here would be
    /// silently overwritten on the next sync, so the affordance is hidden.
    private func beginEditing(_ medication: MedicationRecord) {
        guard medication.source != .healthKit else { return }
        medicationToEdit = medication
    }

    @ViewBuilder
    private func editButton(for medication: MedicationRecord) -> some View {
        if medication.source != .healthKit {
            Button {
                beginEditing(medication)
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(ColorTheme.accent)
        }
    }

    @ViewBuilder
    private func deleteButton(for medication: MedicationRecord) -> some View {
        Button(role: .destructive) {
            viewModel.confirmDelete(medication)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }
}

// MARK: - Medication Row

private struct MedicationRowView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    private var layout: AnyLayout {
        textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
    }
    let medication: MedicationRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Name + active badge
            layout {
                Text(medication.name)
                    .typography(Typography.headline)
                if !textSize.isAccessibilitySize { Spacer() }
                if medication.isActive {
                    Text("Active")
                        .typography(Typography.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(ColorTheme.primaryText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.12), in: Capsule())
                }
            }

            // Dosage + frequency
            layout {
                if medication.dosage.amount > 0 {
                    Text(formattedDosage)
                        .typography(Typography.subheadline)
                        .foregroundStyle(ColorTheme.secondaryText)
                    if !textSize.isAccessibilitySize { Text("·") }
                }
                Text(medication.dosage.frequency.displayName)
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
            }

            // Source + start date
            HStack(spacing: 4) {
                Image(systemName: sourceIcon)
                    .typography(Typography.caption)
                    .foregroundStyle(ColorTheme.secondaryText)
                Text(dateLabel)
                    .typography(Typography.caption)
                    .foregroundStyle(ColorTheme.secondaryText)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }

    // MARK: - Helpers

    private var formattedDosage: String {
        medication.dosage.formatted
    }

    private var sourceIcon: String {
        switch medication.source {
        case .healthKit: return "heart.fill"
        case .pharmacy:  return "cross.case.fill"
        case .doctor:    return "stethoscope"
        case .manual:    return "pencil"
        }
    }

    private var dateLabel: String {
        let started = medication.startDate.formatted(date: .abbreviated, time: .omitted)
        if let end = medication.endDate {
            return "Started \(started) · ended \(end.formatted(date: .abbreviated, time: .omitted))"
        }
        return "Started \(started)"
    }

    private var accessibilityDescription: String {
        var parts = [medication.name, medication.dosage.frequency.displayName]
        if medication.dosage.amount > 0 { parts.insert(formattedDosage, at: 1) }
        if medication.isActive { parts.append("Active") }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Preview

#if DEBUG
#Preview {
    NavigationStack {
        MedicationListView()
    }
}
#endif
