//
//  CalendarView.swift
//  GutCheck
//
//  Created by Mark Conley on 7/12/25.
//  Updated with Phase 2 Accessibility - February 23, 2026
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif



// Using shared Tab enum from Core models
import Foundation // Required for Tab enum

struct CalendarView: View {
    @Environment(AppRouter.self) var router
    @Environment(LocalUserService.self) var userService
    @Environment(RefreshManager.self) var refreshManager
    @State private var viewModel = CalendarViewModel()
    @State private var isShowingActionMenu = false
    @State private var showNutritionDetail = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSize
    // Keep the date controls within the scrolling list when a pinned header
    // would consume most of the screen.
    private var scrollFilters: Bool { selectedTab == nil || verticalSize == .compact || typeSize.isAccessibilitySize }

    @State private var showDailyCheckIn = false
    @Environment(\.colorScheme) private var journalScheme
    @AppStorage("gutcheck.journal.timeline") private var chronological = false
    @State private var journalFilter: JournalFilter = .all
    @State private var journalDoses: [MedicationDoseLog] = []
    @State private var wellnessStore = WellnessJournalStore.shared
    @State private var wellness = WellnessJournal()
    @State private var wellnessUnavailable = false
    @State private var symptomToEdit: GeneralSymptomEntry?
    @State private var checkInToEdit: DailyWellnessEntry?
    @State private var doseLoadFailed = false
    @State private var dosesLoading = true

    private enum JournalFilter: String, CaseIterable {
        case all = "All", meals = "Meals", symptoms = "Bowel", wellness = "Wellness", medications = "Meds"
    }

    let selectedTab: Tab?
    let selectedDate: Date?

    init(selectedTab: Tab? = nil, selectedDate: Date? = nil) {
        self.selectedTab = selectedTab
        self.selectedDate = selectedDate
    }

    private var filters: some View {
        VStack(spacing: 8) {
            if selectedTab == nil {
                JournalWeek(date: $viewModel.selectedDate, wellness: wellness)
            } else {
                WeekSelector(selectedDate: $viewModel.selectedDate)
            }
        }
        .padding(.vertical, 3)
    }

    private var dateHeaderLayout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout())
    }

    private var filterPicker: some View {
        Picker("Journal filter", selection: $journalFilter) {
            ForEach(JournalFilter.allCases, id: \.self) { filter in
                Text(filter.rawValue).tag(filter)
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if selectedTab == nil && !typeSize.isAccessibilitySize {
                filterPicker.pickerStyle(.segmented).padding(.horizontal).frame(minHeight: 44)
            }
            if !scrollFilters { filters }

            // Content List
            // Each meal/symptom card is its own List row so .swipeActions aligns correctly.
            List {
                if selectedTab == .meals {
                    NavigationLink { NutrientIntakeView() } label: {
                        Label("Recorded nutrient intake", systemImage: "chart.bar")
                            .frame(minHeight: 44)
                    }
                }
                if scrollFilters {
                    filters
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .contain)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                if selectedTab == nil {
                    if typeSize.isAccessibilitySize {
                        filterPicker.pickerStyle(.menu)
                            .frame(minHeight: 44)
                            .tint(ColorTheme.primaryText)
                            .listRowBackground(ColorTheme.cardBackground)
                            .listRowSeparator(.hidden)
                    }
                    dateHeaderLayout {
                        Text(viewModel.selectedDate.formatted(.dateTime.month(.wide).day()))
                            .font(.headline).accessibilityAddTraits(.isHeader)
                        if !typeSize.isAccessibilitySize { Spacer() }
                        if journalFilter == .all {
                            Picker("Journal layout", selection: $chronological) {
                                Text("Grouped").tag(false)
                                Text("Timeline").tag(true)
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                            .tint(ColorTheme.primaryText)
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("journal.layout")
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                }
                if selectedTab == nil && journalFilter == .wellness {
                    if wellnessUnavailable { Text("Wellness history could not be loaded.") }
                    else if wellnessEntries.isEmpty { Text("No digestive symptoms or daily check-ins recorded for this date.") }
                    else { ForEach(wellnessEntries) { entry in wellnessRow(entry) } }
                }
                if selectedTab == nil && journalFilter == .medications {
                    if dosesLoading { ProgressView() }
                    else if doseLoadFailed { Text("Medication doses could not be loaded.") }
                    else if journalDoses.isEmpty { Text("No doses logged for this date.") }
                    else { ForEach(journalDoses, id: \.id) { dose in DoseCalendarRow(dose: dose) } }
                }
                if selectedTab == nil && journalFilter == .all {
                    journalTimeline
                }
                if selectedTab == .meals || (selectedTab == nil && journalFilter == .meals) {
                    // ── Meals static header (nutrition card + log button + title) ──
                    CalendarMealsSectionHeader(viewModel: viewModel) {
                        showNutritionDetail = true
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                    // ── Individual meal rows (one List row each → swipeActions align) ──
                    if viewModel.isLoadingMeals {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 100)
                            .accessibilityLabel("Loading meals")
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    } else if viewModel.meals.isEmpty {
                        EmptyStateView(
                            title: "No Meals Logged",
                            systemImage: "fork.knife",
                            description: "Tap Log Meal below to get started."
                        )
                        .padding(.bottom, 16)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(Array(viewModel.meals.enumerated()), id: \.element.id) { index, meal in
                            MealCalendarRow(meal: meal) {
                                HapticManager.shared.light()
                                router.viewMealDetails(id: meal.id)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(ColorTheme.cardBackground)
                            )
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                            .accessibilityIdentifier(AccessibilityIdentifiers.Calendar.mealItem(index))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    HapticManager.shared.warning()
                                    Task { await viewModel.deleteMeal(meal.id) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    HapticManager.shared.light()
                                    // Defer sheet presentation so the swipe interaction
                                    // fully closes before UIContextMenuInteraction is torn down.
                                    Task { router.editMeal(id: meal.id) }
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(GutCheckBrand.plum)
                            }
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }
                        // Bottom breathing room after last meal card
                        Color.clear.frame(height: 16)
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }

                if selectedTab == .symptoms || (selectedTab == nil && journalFilter == .symptoms) {
                    // ── Symptoms static header ──
                    CalendarSymptomsSectionHeader(viewModel: viewModel)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)

                    // ── Individual symptom rows ──
                    if viewModel.isLoadingSymptoms {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 100)
                            .accessibilityLabel("Loading symptoms")
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    } else if viewModel.symptoms.isEmpty {
                        EmptyStateView(
                            title: "No Symptoms Logged",
                            systemImage: "heart.text.square",
                            description: "Record a bowel movement to get started."
                        )
                        .padding(.bottom, 16)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(Array(viewModel.symptoms.enumerated()), id: \.element.id) { index, symptom in
                            SymptomCalendarRow(symptom: symptom) {
                                HapticManager.shared.light()
                                router.viewSymptomDetails(id: symptom.id)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(ColorTheme.cardBackground)
                            )
                            .padding(.horizontal, 16)
                            .padding(.vertical, 4)
                            .accessibilityIdentifier(AccessibilityIdentifiers.Calendar.symptomItem(index))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    HapticManager.shared.warning()
                                    Task { await viewModel.deleteSymptom(symptom.id) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    HapticManager.shared.light()
                                    router.editSymptom(id: symptom.id)
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(GutCheckBrand.plum)
                            }
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }
                        Color.clear.frame(height: 16)
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .clipped()
            .sheet(isPresented: $showNutritionDetail) {
                DailyNutritionDetailView(
                    nutrition: viewModel.dailyNutrition,
                    details: viewModel.dailyNutritionDetails,
                    date: viewModel.selectedDate,
                    meals: viewModel.meals
                )
            }

            // Reserve space for the action outside the scrolling list.
            if selectedTab == nil {
                BottomLogButton(title: typeSize.isAccessibilitySize ? "Add entry" : "Add Journal Entry", systemImage: "plus.circle.fill", accessibilityHint: "Choose an entry type") {
                    router.presentLogEntryView()
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.Calendar.floatingActionButton)
            } else if selectedTab == .symptoms {
                BottomLogButton(
                    title: typeSize.isAccessibilitySize ? "Log stool" : "Log bowel movement",
                    systemImage: "plus.circle.fill",
                    accessibilityHint: "Record a bowel movement"
                ) {
                    router.startSymptomLogging()
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.Calendar.floatingActionButton)
            } else {
                BottomLogButton(
                    title: "Log Meal",
                    systemImage: "plus.circle.fill",
                    accessibilityHint: "Tap to log a new meal"
                ) {
                    router.startMealLogging()
                }
            }
        }
        .background(ColorTheme.background)
        .navigationTitle(selectedTab == nil ? "Journal" : selectedTab == .symptoms ? "Symptom history" : "Meal history")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ProfileAvatarButton(user: userService.currentUser) {
                    router.showProfile()
                }
            }
            
        }
        .onAppear {
            if let date = selectedDate {
                viewModel.setDate(date)
            }
            viewModel.loadMeals()
            viewModel.loadSymptoms()
        }
        .onChange(of: viewModel.selectedDate) { _, _ in
            viewModel.loadMeals()
            viewModel.loadSymptoms()
        }
        .onChange(of: refreshManager.refreshToken) { _, _ in
            viewModel.loadMeals()
            viewModel.loadSymptoms()
        }
        .task(id: viewModel.selectedDate) {
            loadWellness()
            await loadJournalDoses()
        }
        .task(id: refreshManager.refreshToken) {
            loadWellness()
            await loadJournalDoses()
        }
        .onChange(of: wellnessStore.revision) { _, _ in loadWellness() }
        .sheet(isPresented: $showDailyCheckIn) { WellnessEntryView(mode: .checkIn) }
        .sheet(item: $symptomToEdit) { WellnessEntryView(mode: .symptom, symptom: $0) }
        .sheet(item: $checkInToEdit) { WellnessEntryView(mode: .checkIn, checkIn: $0) }
        .refreshable {
            loadWellness()
            await loadJournalDoses()
            viewModel.loadMeals()
            viewModel.loadSymptoms()
        }
    }
    
    @MainActor
    private func loadJournalDoses() async {
        guard selectedTab == nil else { return }
        let date = viewModel.selectedDate
        let profile = LocalUserService.currentProfileId
        dosesLoading = true
        doseLoadFailed = false
        journalDoses = []
        do {
            let doses = try await MedicationDoseRepository.shared.fetchDosesForDate(date, userId: profile)
            guard !Task.isCancelled, date == viewModel.selectedDate, profile == LocalUserService.currentProfileId else { return }
            journalDoses = doses.sorted { $0.dateTaken > $1.dateTaken }
        } catch {
            guard !Task.isCancelled, date == viewModel.selectedDate, profile == LocalUserService.currentProfileId else { return }
            doseLoadFailed = true
        }
        dosesLoading = false
    }

    private func loadWellness() {
        guard selectedTab == nil else { return }
        do {
            wellness = try wellnessStore.load()
            wellnessUnavailable = false
        } catch {
            wellness = WellnessJournal()
            wellnessUnavailable = true
        }
    }

    private enum JournalEntry: Identifiable {
        case meal(Meal)
        case symptom(Symptom)
        case dose(MedicationDoseLog)
        case general(GeneralSymptomEntry)
        case checkIn(DailyWellnessEntry)

        var id: String {
            switch self {
            case .meal(let meal): return "meal-\(meal.id)"
            case .symptom(let symptom): return "symptom-\(symptom.id)"
            case .dose(let dose): return "dose-\(dose.id)"
            case .general(let entry): return "general-\(entry.id)"
            case .checkIn(let entry): return "checkin-\(entry.id)"
            }
        }

        var date: Date {
            switch self {
            case .meal(let meal): return meal.date
            case .symptom(let symptom): return symptom.date
            case .dose(let dose): return dose.dateTaken
            case .general(let entry): return entry.date
            case .checkIn(let entry): return entry.date
            }
        }
    }

    private var wellnessEntries: [JournalEntry] {
        let day = viewModel.selectedDate
        let calendar = Calendar.current
        return (wellness.symptoms.filter { calendar.isDate($0.date, inSameDayAs: day) }.map(JournalEntry.general) +
                wellness.checkIns.filter { calendar.isDate($0.date, inSameDayAs: day) }.map(JournalEntry.checkIn))
            .sorted { $0.date == $1.date ? $0.id < $1.id : $0.date > $1.date }
    }

    private var journalEntries: [JournalEntry] {
        (viewModel.meals.map(JournalEntry.meal) + viewModel.symptoms.map(JournalEntry.symptom) + journalDoses.map(JournalEntry.dose) + wellnessEntries)
            .sorted { $0.date == $1.date ? $0.id < $1.id : $0.date > $1.date }
    }

    @ViewBuilder
    private var journalTimeline: some View {
        if doseLoadFailed { Text("Medication history unavailable; other entries may still be shown.") }
        if wellnessUnavailable { Text("Wellness history unavailable; other entries may still be shown.") }
        if viewModel.isLoadingMeals || viewModel.isLoadingSymptoms || dosesLoading {
            ProgressView().accessibilityLabel("Loading journal")
        } else if journalEntries.isEmpty {
            if wellnessUnavailable || doseLoadFailed {
                Text("No entries available for this date.")
            } else {
                VStack(spacing: 14) {
                    let welcome = JournalWelcome(title: "A little space for you",
                                   detail: "No entries for this day. Start with whatever you remember.",
                                   tint: .sky)
                    if !typeSize.isAccessibilitySize { welcome }
                    if Calendar.current.isDateInToday(viewModel.selectedDate) {
                        Button { showDailyCheckIn = true } label: {
                            JournalChoice(title: typeSize.isAccessibilitySize ? "Daily check-in" : "How did you feel today?", detail: "Take a quick daily check-in", icon: "heart.fill", tint: .sage)
                        }
                        .buttonStyle(.plain)
                    }
                    if typeSize.isAccessibilitySize { welcome }
                }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
        } else if chronological {
            ForEach(journalEntries) { entry in
                switch entry {
                case .meal(let meal):
                    MealCalendarRow(meal: meal) { router.viewMealDetails(id: meal.id) }
                case .symptom(let symptom):
                    SymptomCalendarRow(symptom: symptom) { router.viewSymptomDetails(id: symptom.id) }
                case .general, .checkIn:
                    wellnessRow(entry)
                case .dose(let dose):
                    DoseCalendarRow(dose: dose)
                }
            }
        } else {
            if !viewModel.meals.isEmpty {
                Button { showNutritionDetail = true } label: {
                    JournalMacros(nutrition: viewModel.dailyNutrition)
                }
                .accessibilityLabel("Daily nutrition")
                .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 16))
                .accessibilityValue(macroSummary)
                .accessibilityHint("Rings show share by weight. Opens the full nutrient breakdown.")
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                groupTitle("Meals")
                ForEach(viewModel.meals.sorted { $0.date < $1.date }) { meal in
                    compactRow(title: meal.type.rawValue.capitalized, detail: meal.name,
                               date: meal.date, icon: meal.type == .breakfast ? "cup.and.saucer" : "fork.knife", tint: JournalTint.sage.symbol(journalScheme)) {
                        router.viewMealDetails(id: meal.id)
                    }
                }
            }
            if !viewModel.symptoms.isEmpty || !wellnessEntries.isEmpty {
                groupTitle("Symptoms & bowel movements")
                ForEach(viewModel.symptoms.sorted { $0.date < $1.date }) { symptom in
                    let rating = symptom.discomfortScore.map { "\($0)/10 discomfort" } ?? symptom.painLevel.displayName
                    compactRow(title: "Bowel movement", detail: "Bristol type \(symptom.stoolType.rawValue) · \(rating)",
                               date: symptom.date, icon: "list.clipboard", tint: ColorTheme.primary) {
                        router.viewSymptomDetails(id: symptom.id)
                    }
                }
                ForEach(wellnessEntries) { entry in wellnessRow(entry) }
            }
            if !journalDoses.isEmpty {
                groupTitle("Medications")
                ForEach(journalDoses, id: \.id) { dose in DoseCalendarRow(dose: dose) }
            }
        }
    }

    private var macroSummary: String {
        let totals = viewModel.dailyNutrition
        func amount(_ grams: Double?) -> String {
            grams.map { $0.formatted(.number.precision(.fractionLength(0...1))) + " grams" } ?? "not recorded"
        }
        return "Protein \(amount(totals.protein)), carbs \(amount(totals.carbs)), fat \(amount(totals.fat))"
    }

    private func groupTitle(_ title: String) -> some View {
        Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            .listRowBackground(Color.clear).listRowSeparator(.hidden)
    }

    private func compactRow(title: String, detail: String, date: Date, icon: String,
                            tint: Color, notes: String = "", action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 4) {
                    dateHeaderLayout {
                        Text(title).font(.headline)
                        if !typeSize.isAccessibilitySize { Spacer() }
                        Text(date, style: .time).font(.subheadline).foregroundStyle(ColorTheme.secondaryText)
                    }
                    if !detail.isEmpty { Text(detail).font(.subheadline) }
                    if !notes.isEmpty { Text(notes).font(.caption) }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(ColorTheme.primary)
            }
            .padding(12)
            .foregroundStyle(ColorTheme.primaryText)
            .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .accessibilityValue([detail, notes, date.formatted(date: .omitted, time: .shortened)].filter { !$0.isEmpty }.joined(separator: ", "))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    @ViewBuilder
    private func wellnessRow(_ entry: JournalEntry) -> some View {
        switch entry {
        case .general(let symptom):
            compactRow(title: symptom.kind.rawValue,
                       detail: "Severity \(symptom.severity)/10", date: symptom.date,
                       icon: "waveform.path", tint: ColorTheme.primary, notes: symptom.notes) {
                symptomToEdit = symptom
            }
        case .checkIn(let checkIn):
            compactRow(title: "Daily wellness check-in",
                       detail: "Digestive discomfort \(checkIn.discomfort)/10", date: checkIn.date,
                       icon: "heart", tint: ColorTheme.primary, notes: checkIn.notes) {
                checkInToEdit = checkIn
            }
        default: EmptyView()
        }
    }

    private var title: String {
        switch selectedTab {
        case .meals: return "Meals"
        case .symptoms: return "Symptoms"
        default: return "Journal"
        }
    }
}

// MARK: - Meals Section Header
// Static header for the meals section: DailyNutritionCard + Log Meal button + section title.
// Kept as a separate view to reduce compiler complexity in CalendarView.
struct CalendarMealsSectionHeader: View {
    var viewModel: CalendarViewModel
    @Environment(AppRouter.self) var router
    let onNutritionTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Daily Nutrition Summary Card
            DailyNutritionCard(
                nutrition: viewModel.dailyNutrition,
                mealCount: viewModel.meals.count,
                onTap: onNutritionTap
            )
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)

            // Section title. The Log Meal action now lives in a pinned
            // full-width button at the bottom of the screen.
            Text("Meals")
                .typography(Typography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
        }
    }
}

// MARK: - Symptoms Section Header
// Static header for the symptoms section: DailySymptomCard + Log Symptom button + section title.
// Kept as a separate view to reduce compiler complexity in CalendarView.
struct CalendarSymptomsSectionHeader: View {
    var viewModel: CalendarViewModel
    @Environment(AppRouter.self) var router

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Daily Symptom Summary Card
            DailySymptomCard(symptoms: viewModel.symptoms)
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)

            // Section title. The Log Symptom action now lives in a pinned
            // full-width button at the bottom of the screen.
            Text("Symptoms")
                .typography(Typography.title3)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
        }
    }
}

// MARK: - ViewModel
@MainActor
@Observable class CalendarViewModel {
    var selectedDate = Date.now
    var meals: [Meal] = []
    var symptoms: [Symptom] = []
    var isLoadingMeals = false
    var isLoadingSymptoms = false
    var calendarDays: [CalendarDay] = []
    
    // Month-wide data for pattern overlay correlations
    private var monthMeals: [Meal] = []
    private var monthSymptoms: [Symptom] = []
    
    // Computed property for formatted date string
    var formattedDate: String {
        selectedDate.formattedDate
    }

    // Daily nutrition totals — aggregated across every food item in every meal
    var dailyNutrition: NutritionInfo {
        NutrientIntakeCalculator.summary(items: meals.deduplicatedKeepingNewest().flatMap(\.foodItems))
    }

    // Canonical units for supported nutrient labels; exclude arbitrary metadata.
    var dailyNutritionDetails: [String: Double] {
        Dictionary(uniqueKeysWithValues: NutrientIntakeCalculator.totals(meals: meals).compactMap { row in
            row.total.map { (row.nutrient.rawValue, $0) }
        })
    }

    // In-flight load tasks. loadMeals/loadSymptoms are driven by onAppear, two
    // onChange handlers and refreshable, so without cancellation a burst of date
    // taps leaves several fetches racing — and a slow earlier one can resolve
    // after a newer one, leaving the list showing another day's data.
    private var mealsLoadTask: Task<Void, Never>?
    private var symptomsLoadTask: Task<Void, Never>?

    // Public method to load meals for the selected date
    func loadMeals() {
        mealsLoadTask?.cancel()
        isLoadingMeals = true
        mealsLoadTask = Task {
            do {
                let userId = LocalUserService.currentProfileId
                let loadedMeals = try await MealRepository.shared.fetchMealsForDate(selectedDate, userId: userId)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.meals = loadedMeals
                    self.isLoadingMeals = false
                }
            } catch {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.meals = []
                    self.isLoadingMeals = false
                }
            }
        }
    }

    // Public method to load symptoms for the selected date
    func loadSymptoms() {
        symptomsLoadTask?.cancel()
        isLoadingSymptoms = true
        symptomsLoadTask = Task {
            do {
                let loadedSymptoms = try await SymptomRepository.shared.getSymptoms(for: selectedDate)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.symptoms = loadedSymptoms
                    self.isLoadingSymptoms = false
                }
            } catch {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    self.symptoms = []
                    self.isLoadingSymptoms = false
                }
            }
        }
    }
    
    // Method expected by UnifiedCalendarView
    func loadCalendarData(for date: Date) async {
        await MainActor.run {
            self.selectedDate = date
            self.loadMeals()
            self.loadSymptoms()
            self.generateCalendarDays(for: date)
        }
        await loadMonthData(for: date)
    }
    
    // MARK: - Month-Wide Pattern Overlay
    
    /// Fetch all meals and symptoms for the visible month, then compute correlations
    private func loadMonthData(for date: Date) async {
        let calendar = Calendar.current
        let userId = LocalUserService.currentProfileId
        guard let monthInterval = calendar.dateInterval(of: .month, for: date) else {
            return
        }
        
        let startDate = monthInterval.start
        let endDate = monthInterval.end
        
        do {
            async let mealsTask = MealRepository.shared.fetchMealsForDateRange(
                startDate: startDate, endDate: endDate, userId: userId
            )
            async let symptomsTask = SymptomRepository.shared.fetchSymptomsForDateRange(
                startDate: startDate, endDate: endDate, userId: userId
            )
            
            let (loadedMeals, loadedSymptoms) = try await (mealsTask, symptomsTask)
            
            self.monthMeals = loadedMeals
            self.monthSymptoms = loadedSymptoms
            
            computeCorrelations()
        } catch {
            // Correlation overlay is non-critical; fail silently
        }
    }
    
    /// Populate calendar entry indicators without unvalidated trigger coloring.
    private func computeCorrelations() {
        let calendar = Calendar.current
        
        // Group meals and symptoms by day
        let mealsByDay = Dictionary(grouping: monthMeals) { meal in
            calendar.startOfDay(for: meal.date)
        }
        let symptomsByDay = Dictionary(grouping: monthSymptoms) { symptom in
            calendar.startOfDay(for: symptom.date)
        }
        
        for index in calendarDays.indices {
            let dayStart = calendar.startOfDay(for: calendarDays[index].date)
            
            // Update entry type indicators from month-wide data
            let dayMeals = mealsByDay[dayStart] ?? []
            let daySymptoms = symptomsByDay[dayStart] ?? []
            
            if !dayMeals.isEmpty || !daySymptoms.isEmpty {
                var entryTypes: Set<CalendarDay.EntryType> = []
                if !dayMeals.isEmpty { entryTypes.insert(.meals) }
                if !daySymptoms.isEmpty { entryTypes.insert(.symptom) }
                if !dayMeals.isEmpty && !daySymptoms.isEmpty { entryTypes.insert(.both) }
                
                calendarDays[index] = CalendarDay(
                    date: calendarDays[index].date,
                    isCurrentMonth: calendarDays[index].isCurrentMonth,
                    hasEntries: true,
                    entryTypes: entryTypes,
                    meals: calendarDays[index].meals,
                    symptoms: calendarDays[index].symptoms,
                    correlation: nil
                )
            }
            
            // The legacy calendar overlay inferred triggers from any bowel
            // record, including normal bowel movements and incomplete windows.
            // Keep the date indicators; use Insights for descriptive meal associations.
            calendarDays[index].correlation = nil

        }
    }
    
    // Delete a meal
    func deleteMeal(_ mealId: String) async {
        do {
            try await MealRepository.shared.delete(id: mealId)
            await MainActor.run {
                self.meals.removeAll { $0.id == mealId }
                AccessibilityAnnouncement.announce("Meal deleted")
            }
        } catch {
            await MainActor.run {
                AccessibilityAnnouncement.announce("Failed to delete meal")
            }
        }
    }
    
    // Delete a symptom
    func deleteSymptom(_ symptomId: String) async {
        do {
            try await SymptomRepository.shared.delete(id: symptomId)
            await MainActor.run {
                self.symptoms.removeAll { $0.id == symptomId }
                AccessibilityAnnouncement.announce("Symptom deleted")
            }
        } catch {
            await MainActor.run {
                AccessibilityAnnouncement.announce("Failed to delete symptom")
            }
        }
    }
    
    // Set the selected date
    func setDate(_ date: Date) {
        selectedDate = date
    }
    
    // Generate calendar days for the month view
    private func generateCalendarDays(for date: Date) {
        let calendar = Calendar.current
        guard let monthRange = calendar.range(of: .day, in: .month, for: date) else { return }
        
        var days: [CalendarDay] = []
        for day in 1...monthRange.count {
            var components = calendar.dateComponents([.year, .month], from: date)
            components.day = day
            
            guard let dayDate = calendar.date(from: components) else { continue }
            
            // Check if we have meal or symptom data for this day
            let hasMealsData = calendar.isDate(dayDate, inSameDayAs: selectedDate) && !meals.isEmpty
            let hasSymptomsData = calendar.isDate(dayDate, inSameDayAs: selectedDate) && !symptoms.isEmpty
            
            var entryTypes: Set<CalendarDay.EntryType> = []
            if hasMealsData {
                entryTypes.insert(.meals)
            }
            if hasSymptomsData {
                entryTypes.insert(.symptom)
            }
            if hasMealsData && hasSymptomsData {
                entryTypes.insert(.both)
            }
            
            let calendarDay = CalendarDay(
                date: dayDate,
                isCurrentMonth: true,
                hasEntries: hasMealsData || hasSymptomsData,
                entryTypes: entryTypes
            )
            
            days.append(calendarDay)
        }
        
        calendarDays = days
    }
    

}

// MARK: - Meal Macro Label
/// One macro on a meal row: name, grams, and a colored underline keying it to
/// the same colors the Daily Nutrition card uses.
private struct MealMacroLabel: View {
    let name: String
    let grams: Double?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(name)
                    .typography(Typography.caption)
                    .foregroundStyle(ColorTheme.secondaryText)
                Text(grams.map { "\($0.formatted(.number.precision(.fractionLength(0))))g" } ?? "--")
                    .typography(Typography.caption)
                    .foregroundStyle(ColorTheme.primaryText)
            }
            Capsule()
                .fill(color)
                .frame(height: 2)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(name) \(grams.map { "\(Int($0)) grams" } ?? "not recorded")")
    }
}

// MARK: - Meal Row
struct MealCalendarRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    private var details: AnyLayout {
        textSize >= .xLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout(spacing: 8))
    }
    let meal: Meal
    let onTap: () -> Void
    @State private var isNavigating = false
    
    var body: some View {
        Button(action: {
            guard !isNavigating else { return }
            isNavigating = true
            
            // Debounce the navigation
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                isNavigating = false
            }
            
            onTap()
        }) {
            HStack(spacing: 16) {
                // Icon Circle
                ZStack {
                    Circle()
                        .fill(mealIconColor.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: mealIcon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(mealIconColor)
                }
                
                // Content
                VStack(alignment: .leading, spacing: 6) {
                    details {
                        Text(displayTitle)
                            .typography(Typography.headline)
                            .foregroundStyle(ColorTheme.primaryText)

                        if let calories = meal.nutrition.calories {
                            Text("\(calories) kcal")
                                .typography(Typography.subheadline)
                                .foregroundStyle(ColorTheme.primary)
                        }

                        if textSize < .xLarge { Spacer() }

                        Text(formattedTime)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                    }

                    if !foodItemsPreview.isEmpty {
                        Text(foodItemsPreview)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                            .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                            .multilineTextAlignment(.leading)
                    }

                    // Per-meal macro breakdown, shown only when there's data.
                    if meal.nutrition.protein != nil || meal.nutrition.carbs != nil || meal.nutrition.fat != nil {
                        details {
                            MealMacroLabel(name: "Protein", grams: meal.nutrition.protein, color: .blue)
                            MealMacroLabel(name: "Carbs",   grams: meal.nutrition.carbs,   color: .green)
                            MealMacroLabel(name: "Fat",     grams: meal.nutrition.fat,     color: .red)
                        }
                        .padding(.top, 2)
                    }
                }
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ColorTheme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isNavigating)
    }
    
    private func riskBadge(_ level: MealRiskLevel) -> some View {
        HStack(spacing: 5) {
            // Same typography as the text beside it, so Dynamic Type scales
            // the pair together instead of growing the label around a frozen
            // 11 pt icon.
            Image(systemName: level.icon)
                .typography(Typography.caption)
                .fontWeight(.semibold)
            Text("\(level.displayName) risk")
                .typography(Typography.caption)
        }
        .foregroundStyle(level.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(level.color.opacity(0.12), in: Capsule())
        .padding(.top, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(level.displayName) risk")
    }

    // The name is what distinguishes two lunches on the same day. Fall back
    // to the meal type when there isn't one, or it's only whitespace.
    private var displayTitle: String {
        let trimmed = meal.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? meal.type.rawValue.capitalized : trimmed
    }

    private var mealIcon: String {
        switch meal.type {
        case .breakfast:
            return "sunrise.fill"
        case .lunch:
            return "fork.knife"
        case .dinner:
            return "moon.stars.fill"
        case .snack:
            return "leaf.fill"
        case .drink:
            return "cup.and.saucer.fill"
        }
    }
    
    private var mealIconColor: Color {
        switch meal.type {
        case .breakfast:
            return .orange
        case .lunch:
            return .blue
        case .dinner:
            return .purple
        case .snack:
            return .green
        case .drink:
            return .cyan
        }
    }
    
    private var formattedTime: String {
        meal.date.formattedTime
    }
    
    private var foodItemsPreview: String {
        func words(_ text: String) -> [String] {
            text.lowercased().split { !$0.isLetter && !$0.isNumber }.filter { $0 != "and" }.map(String.init)
        }
        let title = words(displayTitle)
        let names = meal.foodItems.map(\.name)
        // Generated titles often name only the first few items. Keep the rest visible.
        var prefix: [String] = []
        var start = 0
        for (index, name) in names.enumerated() where !title.isEmpty {
            prefix += words(name)
            guard title.starts(with: prefix) else { break }
            if prefix == title {
                start = index + 1
                break
            }
        }
        let remaining = names.dropFirst(start)
        guard !remaining.isEmpty else { return "" }
        let preview = remaining.prefix(3).joined(separator: ", ")
        return (start > 0 ? "Also: " : "") + preview + (remaining.count > 3 ? ", …" : "")
    }
}

// MARK: - Symptom Row
struct SymptomCalendarRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    private var details: AnyLayout {
        textSize >= .xLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout(spacing: 8))
    }
    let symptom: Symptom
    let onTap: () -> Void
    @State private var isNavigating = false
    
    var body: some View {
        Button(action: {
            guard !isNavigating else { return }
            isNavigating = true
            
            // Debounce the navigation
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                isNavigating = false
            }
            
            onTap()
        }) {
            HStack(spacing: 16) {
                // Icon Circle
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.red)
                }
                
                // Content
                VStack(alignment: .leading, spacing: 8) {
                    details {
                        // "Type 7" alone is meaningless — always pair it with the
                        // plain-language summary the Bristol picker already shows.
                        Text("Type \(symptom.stoolType.rawValue)")
                            .typography(Typography.headline)
                            .foregroundStyle(ColorTheme.primaryText)

                        Text(symptom.stoolType.summary)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        if textSize < .xLarge { Spacer() }

                        Text(formattedTime)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                    }

                    details {
                        HStack(spacing: 6) {
                            Image(systemName: "bolt.fill")
                                .typography(Typography.caption)
                                .foregroundStyle(symptom.painLevel.severityColor)
                            Text(painLevelText)
                                .typography(Typography.footnote)
                                .foregroundStyle(ColorTheme.secondaryText)
                        }

                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .typography(Typography.caption)
                                .foregroundStyle(symptom.urgencyLevel.severityColor)
                            Text(urgencyLevelText)
                                .typography(Typography.footnote)
                                .foregroundStyle(ColorTheme.secondaryText)
                        }
                    }
                    
                    if let notes = symptom.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                            .lineLimit(textSize.isAccessibilitySize ? nil : 2)
                            .multilineTextAlignment(.leading)
                    }
                }
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ColorTheme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isNavigating)
    }
    
    private var formattedTime: String {
        symptom.date.formattedTime
    }
    
    private var painLevelText: String { symptom.painLevel.displayName }

    private var urgencyLevelText: String { symptom.urgencyLevel.displayName }
}

// MARK: - Daily Nutrition Card

struct DailyNutritionCard: View {
    let nutrition: NutritionInfo
    let mealCount: Int
    let onTap: () -> Void

    private var cardContent: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Daily Nutrition")
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.primaryText)
                Spacer()
                if mealCount > 0 {
                    Text("See details")
                        .typography(Typography.caption)
                        .foregroundStyle(Color.accentColor)
                    Image(systemName: "chevron.right")
                        .typography(Typography.caption)
                        .foregroundStyle(Color.accentColor)
                }
            }

            if mealCount == 0 {
                Text("Log a meal to see your daily nutrition totals.")
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                // Calorie count — prominent
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(nutrition.calories ?? 0)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(ColorTheme.primaryText)
                    Text("kcal")
                        .typography(Typography.subheadline)
                        .foregroundStyle(ColorTheme.secondaryText)
                    Spacer()
                    Text("\(mealCount) meal\(mealCount == 1 ? "" : "s")")
                        .typography(Typography.caption)
                        .foregroundStyle(ColorTheme.secondaryText)
                }

                // Macro pills — spelled out rather than P/C/F, which forces the
                // user to decode single letters (and "F" reads as fat or fiber).
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 126))], spacing: 8) {
                    MacroPill(label: "Protein", value: nutrition.protein, color: .blue)
                    MacroPill(label: "Carbs",   value: nutrition.carbs,   color: .green)
                    MacroPill(label: "Fat",     value: nutrition.fat,     color: .red)
                    if let fiber = nutrition.fiber, fiber > 0 {
                        MacroPill(label: "Fiber", value: fiber, color: .orange)
                    }
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(ColorTheme.tintedCard(ColorTheme.accent))
                .shadow(color: ColorTheme.shadowColor, radius: 3, x: 0, y: 1)
        )
    }

    var body: some View {
        Group {
            if mealCount > 0 {
                Button(action: onTap) {
                    cardContent
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                cardContent
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(mealCount == 0
            ? "Daily nutrition — no meals logged"
            : "Daily nutrition: \(nutrition.calories ?? 0) calories. Tap to see full breakdown."
        )
    }
}

private struct MacroPill: View {
    let label: String
    let value: Double?
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(label)
                .typography(Typography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
            Text(value.map { "\($0.formatted(.number.precision(.fractionLength(1))))g" } ?? "--")
                .typography(Typography.caption)
                .foregroundStyle(ColorTheme.primaryText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.12))
        .clipShape(.rect(cornerRadius: 8))
    }
}

// MARK: - Daily Symptom Card

struct DailySymptomCard: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let symptoms: [Symptom]

    private var maxPain: PainLevel {
        symptoms.map(\.painLevel).max(by: { $0.rawValue < $1.rawValue }) ?? .none
    }
    private var maxUrgency: UrgencyLevel {
        symptoms.map(\.urgencyLevel).max(by: { $0.rawValue < $1.rawValue }) ?? .none
    }
    private var mostCommonStoolType: StoolType? {
        guard !symptoms.isEmpty else { return nil }
        let counts = Dictionary(grouping: symptoms, by: \.stoolType).mapValues(\.count)
        return counts.max(by: { $0.value < $1.value })?.key
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Daily Summary")
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.primaryText)
                Spacer()
            }

            if symptoms.isEmpty {
                Text("Log a symptom to see your daily summary.")
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                // Symptom count — prominent
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(symptoms.count)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(ColorTheme.primaryText)
                    Text("symptom\(symptoms.count == 1 ? "" : "s")")
                        .typography(Typography.subheadline)
                        .foregroundStyle(ColorTheme.secondaryText)
                    Spacer()
                }

                let stats = textSize >= .xLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 8))
                stats {
                    SymptomStatPill(label: "Pain",    value: maxPain.displayName,    color: maxPain.pillColor)
                    SymptomStatPill(label: "Urgency", value: maxUrgency.displayName, color: maxUrgency.pillColor)
                    if let stoolType = mostCommonStoolType {
                        SymptomStatPill(label: "Type", value: "\(stoolType.rawValue)", color: .accentColor)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(ColorTheme.tintedCard(ColorTheme.secondary))
                .shadow(color: ColorTheme.shadowColor, radius: 3, x: 0, y: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(symptoms.isEmpty
            ? "Daily symptom summary — no symptoms logged"
            : "Daily symptom summary: \(symptoms.count) symptom\(symptoms.count == 1 ? "" : "s"). Highest pain: \(maxPain.displayName). Highest urgency: \(maxUrgency.displayName)."
        )
    }
}

private struct SymptomStatPill: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(label)
                .typography(Typography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(ColorTheme.primaryText)
            Text(value)
                .typography(Typography.caption)
                .foregroundStyle(ColorTheme.primaryText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.12))
        .clipShape(.rect(cornerRadius: 8))
    }
}

// Both delegate to the shared severity ramp so a given level renders the same
// color here as it does in the symptom rows and history list.
private extension PainLevel {
    var pillColor: Color { severityColor }
}

private extension UrgencyLevel {
    var pillColor: Color { severityColor }
}

// MARK: - Daily Nutrition Detail View

struct DailyNutritionDetailView: View {
    let nutrition: NutritionInfo
    let details: [String: Double]
    let date: Date
    let meals: [Meal]
    @Environment(\.dismiss) private var dismiss

    // Known mineral keys stored in nutritionDetails
    private let mineralKeys = ["Potassium", "Calcium", "Iron",
                               "Magnesium", "Phosphorus", "Zinc", "Copper", "Manganese", "Selenium"]
    private let vitaminKeys = ["Vitamin A", "Vitamin C", "Vitamin D", "Vitamin E", "Vitamin K",
                               "Thiamin", "Riboflavin", "Niacin", "Vitamin B6", "Folate",
                               "Vitamin B12", "Biotin", "Pantothenic Acid"]
    private let fatKeys = ["Saturated Fat", "Trans Fat", "Polyunsaturated Fat", "Monounsaturated Fat",
                           "Cholesterol"]

    private var dateTitle: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today's Nutrition" }
        if calendar.isDateInYesterday(date) { return "Yesterday's Nutrition" }
        return date.formatted(.dateTime.month(.wide).day())
    }

    // Daily totals are keyed by RecordedNutrient. The summary already displays these.
    private let summaryKeys: Set<RecordedNutrient> = [
        .calories, .protein, .carbs, .fat, .fiber, .sugar, .sodium
    ]

    var body: some View {
        NavigationStack {
            List {
                // MARK: Hero — calories and macro split
                if nutrition.calories != nil || nutrition.protein != nil
                    || nutrition.carbs != nil || nutrition.fat != nil {
                    Section {
                        NutritionSummaryHeader(nutrition: nutrition, mealCount: meals.count)
                            .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                            .listRowBackground(Color.clear)
                    }
                }

                Section {
                    Text("Totals include only available nutrient values for logged food. Missing data and unlogged food are not zero. These are not complete daily intake estimates.")
                        .font(.footnote)
                }
                // MARK: Macronutrients
                Section(header: Text("Macronutrients").foregroundStyle(ColorTheme.primaryText)) {
                    // Calories are shown in the header above, so they're not repeated here.
                    NutritionDetailRow(label: "Protein",      value: nutrition.protein,   unit: "g",    color: .blue)
                    NutritionDetailRow(label: "Carbohydrates",value: nutrition.carbs,     unit: "g",    color: .green)
                    NutritionDetailRow(label: "Total Fat",    value: nutrition.fat,       unit: "g",    color: .red)
                    NutritionDetailRow(label: "Fiber",        value: nutrition.fiber,     unit: "g",    color: .orange)
                    NutritionDetailRow(label: "Sugar",        value: nutrition.sugar,     unit: "g",    color: .pink)
                    NutritionDetailRow(label: "Sodium",       value: nutrition.sodium,    unit: "mg",   color: .yellow)
                }

                // MARK: Fats (if any detail data present)
                let fatData = fatKeys.compactMap { key -> (String, Double)? in
                    guard let v = details[key] else { return nil }
                    return (key, v)
                }
                if !fatData.isEmpty {
                    Section(header: Text("Fats").foregroundStyle(ColorTheme.primaryText)) {
                        ForEach(fatData, id: \.0) { key, value in
                            NutritionDetailRow(label: key, value: value,
                                               unit: key == "Cholesterol" ? "mg" : "g",
                                               color: .red)
                        }
                    }
                }

                // MARK: Minerals
                let mineralData = mineralKeys.compactMap { key -> (String, Double)? in
                    guard let v = details[key] else { return nil }
                    return (key, v)
                }
                if !mineralData.isEmpty {
                    Section(header: Text("Minerals").foregroundStyle(ColorTheme.primaryText)) {
                        ForEach(mineralData, id: \.0) { key, value in
                            NutritionDetailRow(label: key, value: value, unit: RecordedNutrient(rawValue: key)?.unit ?? "", color: .teal)
                        }
                    }
                }

                // MARK: Vitamins
                let vitaminData = vitaminKeys.compactMap { key -> (String, Double)? in
                    guard let v = details[key] else { return nil }
                    return (key, v)
                }
                if !vitaminData.isEmpty {
                    Section(header: Text("Vitamins").foregroundStyle(ColorTheme.primaryText)) {
                        ForEach(vitaminData, id: \.0) { key, value in
                            NutritionDetailRow(label: key, value: value, unit: RecordedNutrient(rawValue: key)?.unit ?? "", color: .purple)
                        }
                    }
                }

                // MARK: Other tracked nutrients (anything not in above lists)
                let knownKeys = Set(mineralKeys + vitaminKeys + fatKeys)
                let otherData = RecordedNutrient.allCases.filter {
                    !summaryKeys.contains($0) && !knownKeys.contains($0.rawValue) && details[$0.rawValue] != nil
                }
                if !otherData.isEmpty {
                    Section(header: Text("Other Nutrients").foregroundStyle(ColorTheme.primaryText)) {
                        ForEach(otherData) { nutrient in
                            NutritionDetailRow(label: nutrient.rawValue, value: details[nutrient.rawValue],
                                               unit: nutrient.unit, color: .gray)
                        }
                    }
                }

                // MARK: Per-meal breakdown
                if !meals.isEmpty {
                    ForEach(meals.sorted { $0.date < $1.date }) { meal in
                        let mealCalories = meal.nutrition.calories
                        Section(header:
                            HStack {
                                Text(meal.type.rawValue.capitalized)
                                    .foregroundStyle(ColorTheme.primaryText)
                                    .textCase(nil)
                                Spacer()
                                Text(mealCalories.map { "\($0) kcal" } ?? "Calories unavailable")
                                    .typography(Typography.caption)
                                    .foregroundStyle(ColorTheme.secondaryText)
                                    .monospacedDigit()
                                    .textCase(nil)
                            }
                        ) {
                            if meal.foodItems.isEmpty {
                                Text("No food items logged")
                                    .foregroundStyle(ColorTheme.secondaryText)
                                    .typography(Typography.subheadline)
                            } else {
                                ForEach(meal.foodItems) { item in
                                    NutritionDetailFoodRow(item: item)
                                }
                            }
                        }
                    }
                }

                if nutrition.calories == nil && details.isEmpty {
                    Section {
                        Text("No nutrition data for this day. Log a meal to see your breakdown.")
                            .foregroundStyle(ColorTheme.secondaryText)
                            .typography(Typography.subheadline)
                    }
                }
            }
            // Without this the sheet falls through to the system background and
            // renders black instead of the app's navy — same gap that affected
            // InsightsView.
            .scrollContentBackground(.hidden)
            .background(ColorTheme.background)
            .navigationTitle(dateTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                        .labelStyle(.iconOnly)
                        .tint(ColorTheme.primaryText)
                }
            }
        }
    }
}

struct NutritionDetailRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let label: String
    let value: Double?
    let unit: String
    let color: Color

    private var formattedValue: String {
        guard let v = value else { return "—" }
        if unit == "kcal" || unit == "mg" {
            return "\(Int(v)) \(unit)"
        }
        return "\(v.formatted(.number.precision(.fractionLength(1)))) \(unit)"
    }

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout())
        layout {
            HStack {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(label).foregroundStyle(ColorTheme.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !textSize.isAccessibilitySize { Spacer() }
            Text(formattedValue)
                .foregroundStyle(value != nil ? ColorTheme.primaryText : ColorTheme.secondaryText)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(formattedValue)")
    }
}

// MARK: - Nutrition Detail Food Row (expandable row used inside DailyNutritionDetailView)

private struct NutritionDetailFoodRow: View {
    let item: FoodItem
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(spacing: 0) {
                // Core nutrition
                NutritionDetailRow(label: "Calories",       value: item.nutrition.calories.map { Double($0) }, unit: "kcal", color: .orange)
                NutritionDetailRow(label: "Protein",        value: item.nutrition.protein,  unit: "g",    color: .blue)
                NutritionDetailRow(label: "Carbohydrates",  value: item.nutrition.carbs,    unit: "g",    color: .green)
                NutritionDetailRow(label: "Total Fat",      value: item.nutrition.fat,      unit: "g",    color: .red)
                NutritionDetailRow(label: "Fiber",          value: item.nutrition.fiber,    unit: "g",    color: .orange)
                NutritionDetailRow(label: "Sugar",          value: item.nutrition.sugar,    unit: "g",    color: .pink)
                NutritionDetailRow(label: "Sodium",         value: item.nutrition.sodium,   unit: "mg",   color: .yellow)

                // Allergens
                if !item.allergens.isEmpty {
                    HStack(alignment: .top, spacing: 8) {
                        Text("Allergens")
                            .typography(Typography.subheadline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(item.allergens.joined(separator: ", "))
                            .typography(Typography.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                    }
                    .padding(.top, 6)
                }

                // Ingredients
                if !item.ingredients.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ingredients")
                            .typography(Typography.subheadline)
                            .foregroundStyle(.primary)
                        Text(item.ingredients.joined(separator: ", "))
                            .typography(Typography.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
                }
            }
            .padding(.top, 4)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .typography(Typography.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(.primary)
                    Text(item.quantity)
                        .typography(Typography.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let cal = item.nutrition.calories {
                    Text("\(cal) kcal")
                        .typography(Typography.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .accessibilityLabel("\(item.name), \(item.quantity), \(item.nutrition.calories.map { "\($0) calories" } ?? "")")
    }
}

// MARK: - Preview
#Preview {
    CalendarView(selectedTab: Tab.meals)
        .environment(AppRouter())
        .environment(LocalUserService.shared)
}

// MARK: - Nutrition Summary Header

/// Hero for the nutrition detail sheet: total calories, and a bar showing how
/// the day's energy splits across protein, carbs and fat.
///
/// Grams alone don't convey balance — 9g protein next to 17g fat reads as
/// "less fat" when by energy it's the opposite. The bar is weighted by calories
/// (4/4/9 per gram) so proportion reflects what actually drove the total.
private struct NutritionSummaryHeader: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let nutrition: NutritionInfo
    let mealCount: Int

    private struct Macro: Identifiable {
        let id = UUID()
        let name: String
        let grams: Double
        let calories: Double
        let color: Color
    }

    private var macros: [Macro] {
        [
            Macro(name: "Protein", grams: nutrition.protein ?? 0,
                  calories: (nutrition.protein ?? 0) * 4, color: .blue),
            Macro(name: "Carbs", grams: nutrition.carbs ?? 0,
                  calories: (nutrition.carbs ?? 0) * 4, color: .green),
            Macro(name: "Fat", grams: nutrition.fat ?? 0,
                  calories: (nutrition.fat ?? 0) * 9, color: .red)
        ].filter { $0.grams > 0 }
    }

    private var macroCalorieTotal: Double {
        macros.reduce(0) { $0 + $1.calories }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Calories — the headline figure, not just another row.
            let layout = textSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 6))
            layout {
                Text("\(nutrition.calories ?? 0)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(ColorTheme.primaryText)
                Text("kcal")
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.secondaryText)

                if textSize < .xxLarge { Spacer() }

                Text("\(mealCount) meal\(mealCount == 1 ? "" : "s")")
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
            }

            if macroCalorieTotal > 0 {
                // Proportional split bar
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        ForEach(macros) { macro in
                            Capsule()
                                .fill(macro.color)
                                .frame(width: max(0, geo.size.width - 2 * CGFloat(macros.count - 1)) * (macro.calories / macroCalorieTotal))
                        }
                    }
                }
                .frame(height: 10)

                // Legend: grams plus share of energy, so the bar is readable
                // without having to interpret color alone.
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(macros) { macro in
                        layout {
                            Circle()
                                .fill(macro.color)
                                .frame(width: 8, height: 8)
                            Text(macro.name)
                                .typography(Typography.caption)
                                .foregroundStyle(ColorTheme.secondaryText)
                            Text("\(Int(macro.grams.rounded()))g")
                                .typography(Typography.caption)
                                .foregroundStyle(ColorTheme.primaryText)
                            Text("\(Int((macro.calories / macroCalorieTotal * 100).rounded()))%")
                                .typography(Typography.caption)
                                .foregroundStyle(ColorTheme.secondaryText)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        var parts = ["\(nutrition.calories ?? 0) calories from \(mealCount) meal\(mealCount == 1 ? "" : "s")"]
        for macro in macros {
            let share = Int((macro.calories / max(macroCalorieTotal, 1) * 100).rounded())
            parts.append("\(macro.name) \(Int(macro.grams.rounded())) grams, \(share) percent of energy")
        }
        return parts.joined(separator: ". ")
    }
}

private struct JournalWeek: View {
    @Binding var date: Date
    let wellness: WellnessJournal
    @Environment(LocalUserService.self) private var user
    @Environment(RefreshManager.self) private var refresh
    @State private var summaries: [Date: DayLogSummary] = [:]
    @State private var showCalendar = false
    private let calendar = Calendar.current
    @Environment(\.dynamicTypeSize) private var weekTypeSize

    private var dates: [Date] {
        let day = calendar.startOfDay(for: date)
        let offset = (calendar.component(.weekday, from: day) + 5) % 7
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0 - offset, to: day) }
    }

    private func hasEntry(_ day: Date) -> Bool {
        summaries[day]?.isEmpty == false || wellness.checkIn(on: day) != nil ||
            wellness.symptoms.contains { calendar.isDate($0.date, inSameDayAs: day) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(spacing: 4) {
                let header = weekTypeSize >= .xxxLarge ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
                header {
                    HStack(spacing: 4) {
                        Group {
                            if weekTypeSize.isAccessibilitySize {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(date.formatted(.dateTime.month(.wide)))
                                    Text(date.formatted(.dateTime.year())).font(.subheadline)
                                }
                                .accessibilityElement(children: .combine)
                            } else {
                                Text(date.formatted(.dateTime.month(.wide).year()))
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(ColorTheme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .layoutPriority(1)
                        .accessibilityAddTraits(.isHeader)
                        Button { showCalendar = true } label: {
                            Image(systemName: "calendar")
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                                .fixedSize()
                        }
                        .accessibilityLabel("Choose journal date")
                    }
                    HStack {
                        Spacer()
                        if !calendar.isDateInToday(date) {
                            Button("Today") { date = .now }.frame(minHeight: 44)
                        }
                        weekButton(-1)
                        weekButton(1)
                    }
                }
                if weekTypeSize.isAccessibilitySize {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 88))], spacing: 10) { dayButtons }
                } else {
                    ViewThatFits(in: .horizontal) {
                        days
                        ScrollViewReader { reader in
                            ScrollView(.horizontal) { days.fixedSize(horizontal: true, vertical: false) }
                                .onAppear { reader.scrollTo(calendar.startOfDay(for: date), anchor: .center) }
                                .onChange(of: date) { reader.scrollTo(calendar.startOfDay(for: date), anchor: .center) }
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 18))
        }
        .padding(.horizontal, 14)
        .buttonStyle(.plain)
        .sheet(isPresented: $showCalendar) {
            NavigationStack {
                DatePicker("Journal date", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding()
                    .toolbar { Button("Done") { showCalendar = false } }
            }.presentationDetents([.medium, .large])
        }
        .task(id: "\(dates.first?.timeIntervalSince1970 ?? 0)-\(refresh.refreshToken)-\(user.currentUser?.id ?? "")") {
            summaries = [:]
            guard let id = user.currentUser?.id else { return }
            let values = await WeekLogSummaryService.shared.summaries(for: dates, userId: id)
            if !Task.isCancelled { summaries = values }
        }
    }

    private func weekButton(_ step: Int) -> some View {
        Button { date = calendar.date(byAdding: .weekOfYear, value: step, to: date) ?? date } label: {
            Image(systemName: step < 0 ? "chevron.left" : "chevron.right").frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }.accessibilityLabel(step < 0 ? "Previous week" : "Next week")
    }

    private var days: some View {
        HStack(spacing: 0) { dayButtons }
    }

    private var dayButtons: some View {
        ForEach(dates, id: \.self) { day in
            let selected = calendar.isDate(date, inSameDayAs: day)
            let recorded = hasEntry(day)
            Button { date = day } label: {
                VStack(spacing: 5) {
                    Text(day.formatted(.dateTime.weekday(.narrow))).font(.subheadline)
                    Text(day.formatted(.dateTime.day()))
                        .font(.body.weight(.medium)).fixedSize().padding(4)
                        .frame(minWidth: 34, minHeight: 34)
                        .foregroundStyle(selected ? .white : ColorTheme.primaryText)
                        .background(selected ? GutCheckBrand.plum : ColorTheme.background, in: Capsule())
                    Circle().fill(recorded ? ColorTheme.primary : Color.clear).frame(width: 6, height: 6)
                }
                .frame(minWidth: weekTypeSize.isAccessibilitySize ? 88 : 44, maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
            .accessibilityValue(recorded ? "Entries recorded" : "")
            .accessibilityAddTraits(selected ? .isSelected : [])
            .id(day)
        }
    }
}

private struct JournalMacros: View {
    let nutrition: NutritionInfo
    @ScaledMetric private var width: CGFloat = 60

    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Daily nutrition").font(.headline).foregroundStyle(ColorTheme.primaryText)
                Spacer()
                Image(systemName: "chevron.right").accessibilityHidden(true)
            }
            if typeSize.isAccessibilitySize {
                metric("Protein", nutrition.protein)
                metric("Carbs", nutrition.carbs)
                metric("Fat", nutrition.fat)
            } else {
                rings
            }
        }
        .padding(10)
        .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    private func metric(_ label: String, _ grams: Double?) -> some View {
        VStack(alignment: .leading) {
            Text(label).font(.headline).foregroundStyle(ColorTheme.primaryText)
            Text(grams.map { $0.formatted(.number.precision(.fractionLength(0...1))) + " g" } ?? "Not recorded")
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private var rings: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: max(width, 96)))]) {
            ring("Protein", nutrition.protein, JournalTint.lilac.symbol(scheme))
            ring("Carbs", nutrition.carbs, JournalTint.sage.symbol(scheme))
            ring("Fat", nutrition.fat, GutCheckBrand.plum)
        }
    }

    private func ring(_ name: String, _ grams: Double?, _ tint: Color) -> some View {
        let total = (nutrition.protein ?? 0) + (nutrition.carbs ?? 0) + (nutrition.fat ?? 0)
        let value = grams.map { $0.formatted(.number.precision(.fractionLength(0...1))) + " g" } ?? "—"
        return VStack {
            Text(value).font(.caption.bold()).padding(7)
                .frame(minWidth: width * 0.8, minHeight: width * 0.8)
                .background {
                    Circle().stroke(Color.secondary.opacity(0.15), lineWidth: 5)
                    Circle().trim(from: 0, to: total > 0 ? (grams ?? 0) / total : 0)
                        .stroke(tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
            Text(name).font(.subheadline)
        }.accessibilityElement(children: .combine)
    }
}
