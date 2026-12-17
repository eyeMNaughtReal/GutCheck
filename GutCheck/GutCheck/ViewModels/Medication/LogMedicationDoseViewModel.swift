//
//  LogMedicationDoseViewModel.swift
//  GutCheck
//
//  Handles the "Log a dose I just took" form.
//

import Foundation
import SwiftUI

@MainActor
@Observable class LogMedicationDoseViewModel: HasLoadingState {

    // MARK: - Published: Medication Picker

    /// Active medications the user can select from.
    var availableMedications: [MedicationRecord] = []
    var selectedMedication: MedicationRecord? {
        didSet {
            if oldValue?.id != selectedMedication?.id {
                actualAmountText = ""
                actualUnit = selectedMedication?.dosage.unit ?? ""
                amountUnknown = false
            }
        }
    }

    // MARK: - Published: Form Fields

    /// Date and time the dose was taken (defaults to now).
    var dateTaken: Date = Date.now
    var notes: String   = ""
    var actualAmountText = ""
    var actualUnit = ""
    var amountUnknown = false

    // MARK: - Published: UI State

    var showingSuccessAlert = false
    var showingErrorAlert   = false

    // MARK: - Loading State

    let loadingState = LoadingStateManager()

    // MARK: - Dependencies

    private let medicationRepository:     any MedicationRepositoryProtocol
    private let medicationDoseRepository: any MedicationDoseRepositoryProtocol

    init(
        medicationRepository:     any MedicationRepositoryProtocol     = MedicationRepository.shared,
        medicationDoseRepository: any MedicationDoseRepositoryProtocol = MedicationDoseRepository.shared
    ) {
        self.medicationRepository     = medicationRepository
        self.medicationDoseRepository = medicationDoseRepository
    }

    // MARK: - Load Medications

    func loadActiveMedications() async {
        let userId = LocalUserService.currentProfileId
        loadingState.startLoading()
        do {
            availableMedications = try await medicationRepository.fetchActiveMedications(userId: userId)
            // Pre-select the first medication if none chosen yet
            if let selected = selectedMedication,
               let refreshed = availableMedications.first(where: { $0.id == selected.id }) {
                selectedMedication = refreshed
            } else {
                selectedMedication = availableMedications.first
            }
            loadingState.stopLoading()
        } catch {
            loadingState.setError(error.localizedDescription)
            showingErrorAlert = true
        }
    }

    // MARK: - Validation

    private var actualAmount: Double? {
        let separator = Locale.current.decimalSeparator ?? "."
        let value = actualAmountText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: separator, with: ".")
        guard let amount = Double(value), amount.isFinite, amount > 0 else { return nil }
        return amount
    }

    var isFormValid: Bool {
        selectedMedication != nil && dateTaken <= Date.now &&
        (amountUnknown || (actualAmount != nil && !actualUnit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
    }

    // MARK: - Save Dose

    func saveDose() {
        guard !isSaving, !showingSuccessAlert else { return }
        guard let medication = selectedMedication, isFormValid else {
            loadingState.setError("Select a medication and record the actual amount and unit, or mark the amount unknown.")
            showingErrorAlert = true
            return
        }
        let userId = LocalUserService.currentProfileId

        loadingState.startSaving()

        let log = MedicationDoseLog(
            createdBy:      userId,
            medicationId:   medication.id,
            medicationName: medication.name,
            dosageAmount:   amountUnknown ? 0 : (actualAmount ?? 0),
            dosageUnit:     amountUnknown ? "" : actualUnit.trimmingCharacters(in: .whitespacesAndNewlines),
            dateTaken:      dateTaken,
            notes:          notes.isEmpty ? nil : notes,
            privacyLevel:   .private
        )

        Task {
            do {
                try await medicationDoseRepository.save(log)
                await MainActor.run {
                    self.loadingState.stopSaving()
                    self.showingSuccessAlert = true
                    DataSyncManager.shared.triggerRefreshAfterSave(
                        operation: "Medication dose log",
                        dataType: .dashboard
                    )
                }
            } catch {
                await MainActor.run {
                    self.loadingState.setError(error.localizedDescription)
                    self.showingErrorAlert = true
                }
            }
        }
    }

    // MARK: - Reset

    func resetForm() {
        selectedMedication = availableMedications.first
        dateTaken          = Date.now
        notes              = ""
        actualAmountText = ""
        actualUnit = selectedMedication?.dosage.unit ?? ""
        amountUnknown = false
        loadingState.reset()
    }
}
