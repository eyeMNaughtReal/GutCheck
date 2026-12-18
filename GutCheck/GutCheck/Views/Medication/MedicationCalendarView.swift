//
//  MedicationCalendarView.swift
//  GutCheck
//
//  Calendar-style view for the Meds tab — mirrors CalendarView for Meals and Symptoms.
//  Shows a week selector, daily medication summary card, a Log Dose CTA, and per-dose rows.
//

import SwiftUI

// MARK: - Main View

struct MedicationCalendarView: View {
    @Environment(LocalUserService.self) var userService
    @Environment(AppRouter.self) var router
    @Environment(RefreshManager.self) var refreshManager
    @State private var viewModel = MedicationCalendarViewModel()
    @State private var showingLogDose        = false
    @State private var showingAddMedication  = false

    @Environment(\.dynamicTypeSize) private var typeSize
    private var week: some View {
        // Week Selector
        WeekSelector(selectedDate: $viewModel.selectedDate) { date in
            viewModel.selectedDate = date
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(ColorTheme.background)
    }

    var body: some View {
        VStack(spacing: 0) {
            if !typeSize.isAccessibilitySize { week }

            // Content List
            List {
                if typeSize.isAccessibilitySize {
                    week.buttonStyle(.plain)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                // ── Medications static header ──
                CalendarMedicationsSectionHeader(viewModel: viewModel)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

                // ── Individual dose rows ──
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 100)
                        .accessibilityLabel("Loading medications")
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)

                } else if viewModel.doses.isEmpty {
                    EmptyStateView(
                        title: "No Doses Logged",
                        systemImage: "pills.fill",
                        description: "Tap Log Dose below to record a medication."
                    )
                    .padding(.bottom, 16)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                } else {
                    ForEach(Array(viewModel.doses.enumerated()), id: \.element.id) { _, dose in
                        DoseCalendarRow(dose: dose)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(ColorTheme.cardBackground)
                            )
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    HapticManager.shared.warning()
                                    Task { await viewModel.deleteDose(dose.id) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }

                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .clipped()

            // Reserve space for the action outside the scrolling list.
            BottomLogButton(
                title: "Log Dose",
                systemImage: "plus.circle.fill",
                accessibilityHint: "Tap to log a medication dose"
            ) {
                showingLogDose = true
            }
        }
        .background(ColorTheme.background)
        .navigationTitle("Medication history")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ProfileAvatarButton(user: userService.currentUser) {
                    router.showProfile()
                }
            }
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: AppDestination.medicationList) {
                    Image(systemName: "list.bullet")
                        .accessibilityLabel("Manage medications")
                }
            }
        }
        .task {
            await viewModel.loadDoses()
        }
        .onChange(of: viewModel.selectedDate) { _, _ in
            Task { await viewModel.loadDoses() }
        }
        .onChange(of: refreshManager.refreshToken) { _, _ in
            Task { await viewModel.loadDoses() }
        }
        .refreshable {
            await viewModel.loadDoses()
        }
        .sheet(isPresented: $showingLogDose) {
            LogMedicationDoseView {
                Task { await viewModel.loadDoses() }
            }
        }
        .sheet(isPresented: $showingAddMedication) {
            AddMedicationView { }
        }
    }
}

// MARK: - Medications Section Header

struct CalendarMedicationsSectionHeader: View {
    var viewModel: MedicationCalendarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Daily summary card
            DailyMedicationCard(doses: viewModel.doses)
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)

            // Section title. The Log Dose action now lives in a pinned
            // full-width button at the bottom of the screen.
            Text("Medications")
                .font(.title3)
                .accessibilityAddTraits(.isHeader)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
        }
    }
}

// MARK: - Daily Medication Card

struct DailyMedicationCard: View {
    let doses: [MedicationDoseLog]

    private var uniqueMedNames: [String] {
        Array(Set(doses.map(\.medicationName))).sorted()
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Recorded doses")
                    .font(.headline)
                    .foregroundStyle(ColorTheme.primaryText)
                Spacer()
            }

            if doses.isEmpty {
                Text("Log a dose to see your daily medication summary.")
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                // Dose count — prominent
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(doses.count)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(ColorTheme.primaryText)
                    Text("dose\(doses.count == 1 ? "" : "s") taken")
                        .font(.subheadline)
                        .foregroundStyle(ColorTheme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                }

                // Medication name pills
                if !uniqueMedNames.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(uniqueMedNames, id: \.self) { name in
                            MedNamePill(name: name)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(ColorTheme.cardBackground)
                .shadow(color: ColorTheme.shadowColor, radius: 3, x: 0, y: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(doses.isEmpty
            ? "Daily medication summary — no doses logged"
            : "Daily medication summary: \(doses.count) dose\(doses.count == 1 ? "" : "s") taken. \(uniqueMedNames.formatted(.list(type: .and)))"
        )
    }
}

private struct MedNamePill: View {
    let name: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "pills.fill")
                .typography(Typography.caption)
                .foregroundStyle(.purple)
            Text(name)
                .typography(Typography.caption)
                .foregroundStyle(ColorTheme.primaryText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.purple.opacity(0.12))
        .clipShape(.rect(cornerRadius: 8))
    }
}

// MARK: - Dose Row

struct DoseCalendarRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let dose: MedicationDoseLog

    private var formattedTime: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return f.string(from: dose.dateTaken)
    }

    private var dosageText: String {
        if dose.dosageAmount > 0 {
            // Do not round fractional medication doses to one decimal place.
            let amtStr = MedicationAmount.format(dose.dosageAmount)
            return "\(amtStr) \(dose.dosageUnit)"
        }
        return "Amount not recorded"
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(ColorTheme.primary.opacity(0.12))
                    .frame(width: 38, height: 38)
                Image(systemName: "pills.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(ColorTheme.primary)
            }

            // Content
            VStack(alignment: .leading, spacing: 6) {
                let row = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                row {
                    Text(dose.medicationName)
                        .font(.headline)
                        .foregroundStyle(ColorTheme.primaryText)
                    if !textSize.isAccessibilitySize { Spacer() }
                    Text(formattedTime)
                        .font(.subheadline)
                        .foregroundStyle(ColorTheme.secondaryText)
                }

                Text(dosageText)
                    .font(.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)

                if let notes = dose.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundStyle(ColorTheme.secondaryText)
                        .lineLimit(2)
                }
            }

            // Checkmark
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 20))
                .foregroundStyle(ColorTheme.primary)
        }
        .padding(12)
        .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(dose.medicationName), \(dosageText), taken at \(formattedTime)")
    }
}

// MARK: - ViewModel

@MainActor
@Observable class MedicationCalendarViewModel {
    var selectedDate = Date.now
    var doses: [MedicationDoseLog] = []
    var isLoading = false

    private let doseRepo: MedicationDoseRepository

    init(doseRepo: MedicationDoseRepository = .shared) {
        self.doseRepo = doseRepo
    }

    func loadDoses() async {
        let userId = LocalUserService.currentProfileId
        isLoading = true
        do {
            let loaded = try await doseRepo.fetchDosesForDate(selectedDate, userId: userId)
            doses = loaded.sorted { $0.dateTaken < $1.dateTaken }
        } catch {
            doses = []
        }
        isLoading = false
    }

    func deleteDose(_ doseId: String) async {
        do {
            try await doseRepo.delete(id: doseId)
            doses.removeAll { $0.id == doseId }
            DataSyncManager.shared.triggerRefreshAfterSave(operation: "Dose delete", dataType: .dashboard)
            AccessibilityAnnouncement.announce("Dose deleted")
        } catch {
            AccessibilityAnnouncement.announce("Failed to delete dose")
        }
    }
}

// MARK: - Preview
#Preview {
    MedicationCalendarView()
        .environment(LocalUserService.shared)
        .environment(AppRouter.shared)
        .environment(RefreshManager.shared)
}
