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

    var body: some View {
        VStack(spacing: 0) {
            // Week Selector
            WeekSelector(selectedDate: $viewModel.selectedDate) { date in
                viewModel.selectedDate = date
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(ColorTheme.background)
            
            if selectedTab == nil {
                Picker("Journal filter", selection: $journalFilter) {
                    ForEach(JournalFilter.allCases, id: \.self) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.bottom, 8)
            }

            // Content List
            // Each meal/symptom card is its own List row so .swipeActions aligns correctly.
            List {
                if selectedTab == nil {
                    GutCheckFirstUseTip(id: "journal", title: "Your day in one place",
                        message: "Choose a date or filter to see meals, bowel and symptom entries, and recorded medication doses.", icon: "book.closed")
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
                                .tint(.blue)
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
                            description: "Tap Log Symptom below to get started."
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
                                .tint(.blue)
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
            .sheet(isPresented: $showNutritionDetail) {
                DailyNutritionDetailView(
                    nutrition: viewModel.dailyNutrition,
                    details: viewModel.dailyNutritionDetails,
                    date: viewModel.selectedDate,
                    meals: viewModel.meals
                )
            }
        }
        .background(ColorTheme.background)
        // Primary action pinned full-width at the bottom, in the thumb zone.
        // Stacks above the tab bar, which is itself a safeAreaInset in ContentView.
        .safeAreaInset(edge: .bottom) {
            if selectedTab == nil {
                BottomLogButton(title: "Add Journal Entry", systemImage: "plus.circle.fill", accessibilityHint: "Choose an entry type") {
                    router.presentLogEntryView()
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.Calendar.floatingActionButton)
            } else if selectedTab == .symptoms {
                BottomLogButton(
                    title: "Log Symptom",
                    systemImage: "plus.circle.fill",
                    accessibilityHint: "Tap to log a new symptom"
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
        // The tab bar already names this screen, and each section carries its own
        // header — a large title here just duplicates both and costs ~100pt above the fold.
        .navigationTitle("")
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
            Text("No journal entries available for this date.")
                .foregroundStyle(ColorTheme.secondaryText)
        } else {
            ForEach(journalEntries) { entry in
                switch entry {
                case .meal(let meal):
                    MealCalendarRow(meal: meal) {
                        router.viewMealDetails(id: meal.id)
                    }
                case .dose(let dose):
                    DoseCalendarRow(dose: dose)
                case .general, .checkIn:
                    wellnessRow(entry)
                case .symptom(let symptom):
                    SymptomCalendarRow(symptom: symptom) {
                        router.viewSymptomDetails(id: symptom.id)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func wellnessRow(_ entry: JournalEntry) -> some View {
        switch entry {
        case .general(let symptom):
            Button { symptomToEdit = symptom } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Label(symptom.kind.rawValue, systemImage: "waveform.path").font(.headline)
                    Text("Severity \(symptom.severity)/10 · \(symptom.date.formatted(date: .omitted, time: .shortened))").font(.subheadline)
                    if !symptom.notes.isEmpty { Text(symptom.notes).font(.caption) }
                }
            }
            .buttonStyle(.plain)
        case .checkIn(let checkIn):
            Button { checkInToEdit = checkIn } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Label("Daily wellness check-in", systemImage: "heart.circle").font(.headline)
                    Text("Digestive discomfort \(checkIn.discomfort)/10").font(.subheadline)
                    if !checkIn.notes.isEmpty { Text(checkIn.notes).font(.caption) }
                }
            }
            .buttonStyle(.plain)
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
        var cal = 0
        var protein = 0.0; var carbs = 0.0; var fat = 0.0
        var fiber = 0.0;   var sugar = 0.0; var sodium = 0.0
        for meal in meals {
            for item in meal.foodItems {
                cal     += item.nutrition.calories ?? 0
                protein += item.nutrition.protein  ?? 0
                carbs   += item.nutrition.carbs    ?? 0
                fat     += item.nutrition.fat      ?? 0
                fiber   += item.nutrition.fiber    ?? 0
                sugar   += item.nutrition.sugar    ?? 0
                sodium  += item.nutrition.sodium   ?? 0
            }
        }
        return NutritionInfo(
            calories: cal     > 0 ? cal     : nil,
            protein:  protein > 0 ? protein : nil,
            carbs:    carbs   > 0 ? carbs   : nil,
            fat:      fat     > 0 ? fat     : nil,
            fiber:    fiber   > 0 ? fiber   : nil,
            sugar:    sugar   > 0 ? sugar   : nil,
            sodium:   sodium  > 0 ? sodium  : nil
        )
    }

    // Additional micronutrients from FoodItem.nutritionDetails (Vitamins, Minerals, etc.)
    var dailyNutritionDetails: [String: Double] {
        var details: [String: Double] = [:]
        for meal in meals {
            for item in meal.foodItems {
                for (key, value) in item.nutritionDetails {
                    let numStr = value.filter { $0.isNumber || $0 == "." }
                    if let num = Double(numStr), num > 0 {
                        details[key] = (details[key] ?? 0) + num
                    }
                }
            }
        }
        return details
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
    
    /// Compute lightweight meal-to-symptom correlations for each calendar day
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
            
            // Find meals on this day that were followed by symptoms within 2-8 hours
            guard !dayMeals.isEmpty else { continue }
            
            // Collect all symptoms that could be correlated (same day + next day for late meals)
            let nextDayStart = calendar.date(byAdding: .day, value: 1, to: dayStart)!
            let candidateSymptoms = daySymptoms + (symptomsByDay[nextDayStart] ?? [])
            guard !candidateSymptoms.isEmpty else { continue }
            
            var triggerFoods: Set<String> = []
            var correlatedSymptoms: [Symptom] = []
            
            for meal in dayMeals {
                let related = candidateSymptoms.filter { symptom in
                    let hours = symptom.date.timeIntervalSince(meal.date) / 3600
                    return hours >= 2 && hours <= 8
                }
                
                if !related.isEmpty {
                    for foodItem in meal.foodItems {
                        triggerFoods.insert(foodItem.name)
                    }
                    correlatedSymptoms.append(contentsOf: related)
                }
            }
            
            guard !triggerFoods.isEmpty else { continue }
            
            // Deduplicate symptoms by id
            let uniqueSymptoms = Dictionary(grouping: correlatedSymptoms, by: \.id)
                .compactMap { $0.value.first }
            
            // Compute max severity
            let maxSeverity = uniqueSymptoms.reduce(CorrelationSeverity.low) { current, symptom in
                let severity = CorrelationSeverity.from(
                    painLevel: symptom.painLevel,
                    urgencyLevel: symptom.urgencyLevel
                )
                return max(current, severity)
            }
            
            calendarDays[index].correlation = DayCorrelation(
                triggerFoodNames: Array(triggerFoods).sorted(),
                symptomCount: uniqueSymptoms.count,
                severity: maxSeverity
            )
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
        .fixedSize()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(name) \(grams.map { "\(Int($0)) grams" } ?? "not recorded")")
    }
}

// MARK: - Meal Row
struct MealCalendarRow: View {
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
                    HStack(alignment: .firstTextBaseline) {
                        Text(displayTitle)
                            .typography(Typography.headline)
                            .foregroundStyle(ColorTheme.primaryText)

                        if let calories = meal.nutrition.calories {
                            Text("\(calories) kcal")
                                .typography(Typography.subheadline)
                                .foregroundStyle(ColorTheme.success)
                        }

                        Spacer()

                        Text(formattedTime)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                    }

                    if !meal.foodItems.isEmpty {
                        Text(foodItemsPreview)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    // Risk level as it stood when the meal was logged, so the
                    // history is scannable without opening each entry. Absent —
                    // not shown as "low" — for meals with no assessment on
                    // file, which is not the same as one that found nothing.
                    if let riskLevel = meal.riskSnapshot?.overallRiskLevel {
                        riskBadge(riskLevel)
                    }

                    // Per-meal macro breakdown, shown only when there's data.
                    if meal.nutrition.protein != nil || meal.nutrition.carbs != nil || meal.nutrition.fat != nil {
                        HStack(spacing: 14) {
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
                    .foregroundStyle(ColorTheme.secondaryText.opacity(0.3))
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
        let names = meal.foodItems.prefix(3).map { $0.name }
        let preview = names.joined(separator: ", ")
        if meal.foodItems.count > 3 {
            return preview + ", ..."
        }
        return preview
    }
}

// MARK: - Symptom Row
struct SymptomCalendarRow: View {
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
                    HStack(alignment: .firstTextBaseline) {
                        // "Type 7" alone is meaningless — always pair it with the
                        // plain-language summary the Bristol picker already shows.
                        Text("Type \(symptom.stoolType.rawValue)")
                            .typography(Typography.headline)
                            .foregroundStyle(ColorTheme.primaryText)

                        Text(symptom.stoolType.summary)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                            .lineLimit(1)

                        Spacer()

                        Text(formattedTime)
                            .typography(Typography.subheadline)
                            .foregroundStyle(ColorTheme.secondaryText)
                    }

                    HStack(spacing: 16) {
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
                            .font(.system(size: 15))
                            .foregroundStyle(ColorTheme.secondaryText)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ColorTheme.secondaryText.opacity(0.3))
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
                HStack(spacing: 8) {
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
        HStack(spacing: 3) {
            Text(label)
                .typography(Typography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(color)
            Text(value.map { "\($0.formatted(.number.precision(.fractionLength(1))))g" } ?? "--")
                .typography(Typography.caption)
                .foregroundStyle(ColorTheme.primaryText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.12))
        .clipShape(.rect(cornerRadius: 8))
    }
}

// MARK: - Daily Symptom Card

struct DailySymptomCard: View {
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

                // Stat pills
                HStack(spacing: 8) {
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
        HStack(spacing: 3) {
            Text(label)
                .typography(Typography.caption)
                .fontWeight(.semibold)
                .foregroundStyle(color)
            Text(value)
                .typography(Typography.caption)
                .foregroundStyle(ColorTheme.primaryText)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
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
    private let mineralKeys = ["Sodium", "Potassium", "Calcium", "Iron",
                               "Magnesium", "Phosphorus", "Zinc", "Copper", "Manganese", "Selenium"]
    private let vitaminKeys = ["Vitamin A", "Vitamin C", "Vitamin D", "Vitamin E", "Vitamin K",
                               "Thiamin", "Riboflavin", "Niacin", "Vitamin B6", "Folate",
                               "Vitamin B12", "Biotin", "Pantothenic Acid"]
    private let fatKeys = ["Saturated Fat", "Trans Fat", "Polyunsaturated Fat", "Monounsaturated Fat",
                           "Cholesterol"]

    // Snake_case / alternate-casing aliases from external food data sources (OpenFoodFacts, USDA, etc.)
    // These duplicate data already shown in Macronutrients or the sections above, so we suppress them
    // from the catch-all "Other Nutrients" section.
    private let suppressedAliases: Set<String> = [
        // Macronutrient duplicates
        "calories", "energy", "energy_kcal",
        "protein",
        "carbohydrates", "carbs", "total_carbohydrate", "total_carbohydrates",
        "fat", "total_fat",
        "fiber", "dietary_fiber", "total_dietary_fiber",
        "sugar", "sugars", "total_sugars",
        "sodium",
        // Fat duplicates
        "saturated_fat", "saturated_fatty_acids",
        "trans_fat", "trans_fatty_acids",
        "polyunsaturated_fat", "polyunsaturated_fatty_acids",
        "monounsaturated_fat", "monounsaturated_fatty_acids",
        "cholesterol",
        // Mineral duplicates
        "potassium", "calcium", "iron", "magnesium",
        "phosphorus", "zinc", "copper", "manganese", "selenium",
        // Vitamin duplicates
        "vitamin_a", "vitamin_c", "vitamin_d", "vitamin_e", "vitamin_k",
        "thiamin", "riboflavin", "niacin", "vitamin_b6", "folate",
        "vitamin_b12", "biotin", "pantothenic_acid"
    ]

    private var dateTitle: String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today's Nutrition" }
        if cal.isDateInYesterday(date) { return "Yesterday's Nutrition" }
        let f = DateFormatter()
        f.dateFormat = "MMMM d"
        return f.string(from: date)
    }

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

                // MARK: Macronutrients
                Section(header: Text("Macronutrients")) {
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
                    Section(header: Text("Fats")) {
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
                    Section(header: Text("Minerals")) {
                        ForEach(mineralData, id: \.0) { key, value in
                            NutritionDetailRow(label: key, value: value, unit: "mg", color: .teal)
                        }
                    }
                }

                // MARK: Vitamins
                let vitaminData = vitaminKeys.compactMap { key -> (String, Double)? in
                    guard let v = details[key] else { return nil }
                    return (key, v)
                }
                if !vitaminData.isEmpty {
                    Section(header: Text("Vitamins")) {
                        ForEach(vitaminData, id: \.0) { key, value in
                            NutritionDetailRow(label: key, value: value, unit: "mg", color: .purple)
                        }
                    }
                }

                // MARK: Other tracked nutrients (anything not in above lists)
                let knownKeys = Set(mineralKeys + vitaminKeys + fatKeys).union(suppressedAliases)
                let otherData = details.filter { !knownKeys.contains($0.key) }.sorted { $0.key < $1.key }
                if !otherData.isEmpty {
                    Section(header: Text("Other Nutrients")) {
                        ForEach(otherData, id: \.key) { key, value in
                            NutritionDetailRow(label: key, value: value, unit: "", color: .gray)
                        }
                    }
                }

                // MARK: Per-meal breakdown
                if !meals.isEmpty {
                    ForEach(meals.sorted { $0.date < $1.date }) { meal in
                        let mealCalories = meal.foodItems.reduce(0) { $0 + ($1.nutrition.calories ?? 0) }
                        Section(header:
                            HStack {
                                Text(meal.type.rawValue.capitalized)
                                    .textCase(nil)
                                Spacer()
                                Text("\(mealCalories) kcal")
                                    .typography(Typography.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                                    .textCase(nil)
                            }
                        ) {
                            if meal.foodItems.isEmpty {
                                Text("No food items logged")
                                    .foregroundStyle(.secondary)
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
                            .foregroundStyle(.secondary)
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
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct NutritionDetailRow: View {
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
        HStack {
            Circle()
                .fill(color.opacity(0.2))
                .frame(width: 8, height: 8)
            Text(label)
                .foregroundStyle(.primary)
            Spacer()
            Text(formattedValue)
                .foregroundStyle(value != nil ? .primary : .secondary)
                .monospacedDigit()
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
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(nutrition.calories ?? 0)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(ColorTheme.primaryText)
                Text("kcal")
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.secondaryText)

                Spacer()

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
                                .frame(width: max(2, geo.size.width * (macro.calories / macroCalorieTotal)))
                        }
                    }
                }
                .frame(height: 10)

                // Legend: grams plus share of energy, so the bar is readable
                // without having to interpret color alone.
                HStack(spacing: 16) {
                    ForEach(macros) { macro in
                        HStack(spacing: 6) {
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
                    Spacer(minLength: 0)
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
