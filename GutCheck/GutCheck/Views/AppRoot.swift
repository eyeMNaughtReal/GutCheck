import SwiftUI

struct AppRoot: View {
    @AppStorage(GutCheckWalkthrough.completionKey) private var walkthroughVersion = 0
    @State private var showWalkthrough = false
    @State private var router = AppRouter.shared
    @State private var refreshManager = RefreshManager.shared
    @Environment(LocalUserService.self) var userService
    
    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $router.selectedTab) {
                SwiftUI.Tab("Today", systemImage: "house.fill", value: GutCheck.Tab.dashboard) {
                    NavigationStack(path: $router.dashboardPath) {
                        DashboardView()
                            .withAppNavigationDestinations(router: router, refreshManager: refreshManager)
                    }
                }

                SwiftUI.Tab("Journal", systemImage: "book.closed", value: GutCheck.Tab.meals) {
                    NavigationStack(path: $router.mealsPath) {
                        CalendarView()
                            .withAppNavigationDestinations(router: router, refreshManager: refreshManager)
                    }
                }

                SwiftUI.Tab("Log", systemImage: "plus.circle.fill", value: GutCheck.Tab.symptoms) {
                    NavigationStack(path: $router.symptomsPath) {
                        GutCheckLogHub()
                            .withAppNavigationDestinations(router: router, refreshManager: refreshManager)
                    }
                }

                SwiftUI.Tab("Insights", systemImage: "chart.bar.fill", value: GutCheck.Tab.insights) {
                    NavigationStack(path: $router.insightsPath) {
                        InsightsView()
                            .withAppNavigationDestinations(router: router, refreshManager: refreshManager)
                    }
                }

                SwiftUI.Tab("Nutrition", systemImage: "leaf", value: GutCheck.Tab.medications) {
                    NavigationStack(path: $router.medicationsPath) {
                        GutCheckNutritionHub()
                            .withAppNavigationDestinations(router: router, refreshManager: refreshManager)
                    }
                }
            }

            // Handle the sheet presentations
            .sheet(item: $router.activeSheet) { sheetType in
                NavigationStack {
                    switch sheetType {
                    case .profile:
                        if let currentUser = userService.currentUser {
                            UserProfileView(user: currentUser)
                                .environment(userService)
                        } else {
                            Text("User information unavailable")
                                .environment(userService)
                        }
                    case .mealForm(let id):
                        MealBuilderView(mealId: id)
                            .environment(router)
                            .environment(refreshManager)
                    case .symptomForm(let id):
                        if id != nil {
                            // Edit existing symptom - need to create LogSymptomView_New with id support
                            LogSymptomView()
                                .environment(router)
                                .environment(refreshManager)
                        } else {
                            // Create new symptom
                            LogSymptomView()
                                .environment(router)
                                .environment(refreshManager)
                        }
                    case .logEntry:
                        LogEntryView()
                            .environment(router)
                    }
                }
            }
        }

        .environment(router)
        .environment(refreshManager)
        .task {
            if walkthroughVersion < GutCheckWalkthrough.version && router.activeSheet == nil {
                showWalkthrough = true
            }
        }
        .onChange(of: router.activeSheet == nil) { _, sheetClosed in
            if sheetClosed && walkthroughVersion < GutCheckWalkthrough.version {
                showWalkthrough = true
            }
        }
        .fullScreenCover(isPresented: $showWalkthrough) {
            GutCheckWalkthrough {
                walkthroughVersion = GutCheckWalkthrough.version
                showWalkthrough = false
            }
            .interactiveDismissDisabled()
        }
    }
}

private struct GutCheckLogHub: View {
    @State private var showingDose = false
    @State private var showingGeneralSymptom = false
    @State private var showingCheckIn = false
    @Environment(AppRouter.self) private var router
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Every entry helps you understand your body.")
                GutCheckFirstUseTip(id: "log", title: "Record what actually happened",
                    message: "Choose the type of entry, confirm amounts and timing, and add notes when helpful.")
                GutCheckWellnessCard {
                    Button {
                        router.startMealLogging()
                    } label: {
                        Label("Food and drink", systemImage: "fork.knife")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Button {
                        router.startSymptomLogging()
                    } label: {
                        Label("Log bowel movement", systemImage: "heart.text.square")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Button { showingGeneralSymptom = true } label: {
                        Label("Log digestive symptom", systemImage: "waveform.path")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Button { showingCheckIn = true } label: {
                        Label("Daily wellness check-in", systemImage: "heart.circle")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    Button {
                        showingDose = true
                    } label: {
                        Label("Log medication dose", systemImage: "pills.fill")
                    }
                    .buttonStyle(GutCheckPrimaryButtonStyle())
                    NavigationLink {
                        MedicationReferenceView()
                    } label: {
                        Label("Medication reference", systemImage: "text.book.closed")
                            .frame(minHeight: 44)
                    }
                    NavigationLink {
                        MedicationListView()
                    } label: {
                        Label("Manage medications", systemImage: "list.bullet")
                            .frame(minHeight: 44)
                    }
                    NavigationLink {
                        MedicationCalendarView()
                    } label: {
                        Label("Medication history", systemImage: "clock")
                            .frame(minHeight: 44)
                    }
                    NavigationLink {
                        CalendarView(selectedTab: .symptoms)
                    } label: {
                        Label("Symptom history", systemImage: "clock")
                            .frame(minHeight: 44)
                    }
                }
            }
            .padding()
            .foregroundStyle(GutCheckBrand.text(scheme))
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Log")
        .sheet(isPresented: $showingDose) { LogMedicationDoseView() }
        .sheet(isPresented: $showingGeneralSymptom) { WellnessEntryView(mode: .symptom) }
        .sheet(isPresented: $showingCheckIn) { WellnessEntryView(mode: .checkIn) }
    }
}

private struct GutCheckNutritionHub: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("gutcheck.mealObservationWindow") private var observationWindow: MealObservationWindow = .delayed
    @State private var viewModel = InsightsViewModel()
    @State private var wellnessStore = WellnessJournalStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GutCheckFirstUseTip(id: "nutrition", title: "Start with your known restrictions",
                    message: "Add allergies, intolerances and preferences to My food profile. Molecular observations are separate from confirmed restrictions.", icon: "leaf")
                GutCheckWellnessCard {
                    Text("Find what works for your body")
                        .font(.title2.weight(.semibold))
                    Text("Explore your food history and nutrition. Patterns are not proof of food safety.")
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        NutrientIntakeView()
                    } label: {
                        Label("Recorded nutrient intake", systemImage: "chart.bar.xaxis")
                            .frame(minHeight: 44)
                    }
                    Text("Review nutrient totals, trends and missing information in your food journal.")
                        .font(.subheadline)
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        DietaryProfileView()
                    } label: {
                        Label("My food profile", systemImage: "person.text.rectangle")
                            .frame(minHeight: 44)
                    }
                    Text("Manage allergies, intolerances, medical restrictions and preferences.")
                        .font(.subheadline)
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        DigestiveConditionProfileView()
                    } label: {
                        Label("My digestive conditions", systemImage: "heart.text.square")
                            .frame(minHeight: 44)
                    }
                    Text("Optional condition context, tracking prompts and educational references.")
                        .font(.subheadline)
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        IngredientAlternativesView()
                    } label: {
                        Label("Explore ingredient alternatives", systemImage: "arrow.triangle.swap")
                            .frame(minHeight: 44)
                    }
                    Text("Review cooking and nutrition options for your recorded restrictions.")
                        .font(.subheadline)
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        DietaryAdjustmentView()
                    } label: {
                        Label("My dietary adjustments", systemImage: "calendar.badge.checkmark")
                            .frame(minHeight: 44)
                    }
                    Text("Keep a voluntary baseline and follow-up journal for a change you have already chosen.")
                        .font(.subheadline)
                }
                GutCheckWellnessCard {
                    Text("Meal observation window").font(.headline)
                    Picker("Time after a meal", selection: $observationWindow) {
                        ForEach(MealObservationWindow.allCases) { window in
                            Text(window.title).tag(window)
                        }
                    }
                    .pickerStyle(.menu)
                    Text("Applies to food, compound, portion, preparation and medication meal comparisons below. Only completed windows count. These are exploratory time ranges, not medical reaction limits.")
                        .font(.footnote)
                    if viewModel.wellnessEvidenceUnavailable {
                        Text("Independent symptom records could not be read. Observations currently include bowel-associated pain and urgency only.")
                            .font(.subheadline)
                    }
                }
                GutCheckWellnessCard {
                    Text("Food associations").font(.headline)
                    Text("Last 30 days · Symptom reports \(viewModel.mealObservationWindow.title) after a meal")
                        .font(.subheadline)
                    if viewModel.isLoading {
                        ProgressView()
                    } else if viewModel.error != nil {
                        Text("Food observations could not be loaded. Pull down to retry.")
                    } else if viewModel.foodExposureEvidence.isEmpty {
                        Text("Not enough completed meal observation windows yet.")
                    } else {
                        ForEach(Array(viewModel.foodExposureEvidence.prefix(8)), id: \.foodName) { evidence in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(evidence.foodName).font(.headline)
                                Text("\(evidence.mealsWithReportedSymptoms) of \(evidence.observedMealCount) recorded meals followed by a report")
                                    .font(.subheadline)
                                ProgressView(value: Double(evidence.mealsWithReportedSymptoms),
                                             total: Double(evidence.observedMealCount))
                                    .tint(GutCheckBrand.plum)
                                Text("\(evidence.overlappingMealCount) overlapping meal windows")
                                    .font(.caption)
                            }
                            .accessibilityElement(children: .combine)
                            Divider()
                        }
                        Text("Other foods and overlapping meals may explain these observations. No report does not establish tolerance.")
                            .font(.caption)
                    }
                }
                GutCheckWellnessCard {
                    Text("Molecular and protein associations").font(.headline)
                    Text("Possible compounds inferred from recorded ingredient names · \(viewModel.mealObservationWindow.title) after a meal")
                        .font(.subheadline)
                    if viewModel.isLoading {
                        ProgressView()
                    } else if viewModel.error != nil {
                        Text("Compound observations could not be loaded.")
                    } else if viewModel.compoundExposureEvidence.isEmpty {
                        Text("No catalog matches in completed meal observation windows yet.")
                    } else {
                        ForEach(viewModel.compoundExposureEvidence, id: \.foodName) { evidence in
                            if let definition = CompoundExposureCatalog.definitions.first(where: { $0.name == evidence.foodName }) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .center, spacing: 12) {
                                        CompoundIcon(compoundID: definition.id)
                                            .frame(width: 48, height: 48)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(definition.name).font(.headline)
                                            Text(definition.classification).font(.caption)
                                        }
                                    }
                                    .accessibilityElement(children: .combine)
                                    Text("\(evidence.mealsWithReportedSymptoms) of \(evidence.observedMealCount) meals with possible exposure followed by a timed symptom report.")
                                        .font(.subheadline)
                                    Text("\(evidence.overlappingMealCount) overlapping meal windows")
                                        .font(.caption)
                                    Text(definition.explanation).font(.caption)
                                    if let context = viewModel.compoundContextEvidence[definition.id] {
                                        Text("Matched journal ingredients").font(.subheadline.weight(.semibold))
                                        Text(context.sourceIngredients.joined(separator: ", "))
                                            .font(.subheadline)
                                        if !context.otherCompounds.isEmpty {
                                            Text("Other compounds in the same meals").font(.subheadline.weight(.semibold))
                                            ForEach(context.otherCompounds) { other in
                                                HStack(alignment: .top, spacing: 8) {
                                                    CompoundIcon(compoundID: other.id)
                                                        .frame(width: 32, height: 32)
                                                    VStack(alignment: .leading, spacing: 4) {
                                                        Text(other.name).font(.subheadline.weight(.medium))
                                                        Text("Both matched: \(other.sharedMealsWithReports) of \(other.sharedMealCount) meals followed by a report.")
                                                        if other.independentlyMatchedMealCount > 0 {
                                                            Text("Only \(definition.name) matched in this pair: \(other.independentlyMatchedMealsWithReports) of \(other.independentlyMatchedMealCount) meals followed by a report.")
                                                        } else {
                                                            Text("No separately matched meals to compare these compounds.")
                                                        }
                                                    }
                                                    .font(.caption)
                                                }
                                                .accessibilityElement(children: .combine)
                                            }
                                            Text("A missing catalog match does not prove a compound was absent. These descriptive comparisons cannot isolate the cause.")
                                                .font(.caption)
                                        }
                                    }
                                    if let contexts = viewModel.compoundMedicationContext[definition.id], !contexts.isEmpty {
                                        Divider()
                                        Text("Medication timing in these meals").font(.subheadline.weight(.semibold))
                                        ForEach(contexts) { context in
                                            VStack(alignment: .leading, spacing: 4) {
                                                Label(context.medicationName, systemImage: "pills").font(.subheadline.weight(.medium))
                                                Text("Prior 24-hour dose recorded: \(context.mealsWithPriorDoseAndReport) of \(context.mealsWithPriorDose) matched meals followed by a report.")
                                                Text("No prior dose recorded: \(context.mealsWithoutRecordedPriorDoseAndReport) of \(context.mealsWithoutRecordedPriorDose) matched meals followed by a report.")
                                            }
                                            .font(.caption)
                                            .accessibilityElement(children: .combine)
                                        }
                                        Text("These are overlapping journal patterns, not proof of an interaction. A missing dose record does not establish non-use.")
                                            .font(.caption)
                                    }
                                    if let url = URL(string: definition.sourceURL) {
                                        Link("About this compound", destination: url)
                                            .frame(minHeight: 44)
                                    }
                                }
                                Divider()
                            }
                        }
                    }
                    Text("Icons are compact structural schematics, not atomic-coordinate models. Inferred ingredients are not laboratory measurements. Shared ingredients and incomplete reporting can obscure the cause. Do not use these observations to diagnose an allergy, start a restrictive diet, or challenge a known allergen.")
                        .font(.footnote)
                }
                GutCheckWellnessCard {
                    Text("Portion observations").font(.headline)
                    Text("Compare smaller and larger recorded amounts of the same food, not measured compound doses.")
                        .font(.subheadline)
                    if viewModel.isLoading {
                        ProgressView()
                    } else if viewModel.error != nil {
                        Text("Portion observations could not be loaded.")
                    } else if viewModel.portionEvidence.isEmpty {
                        Text("At least three meals in each portion group with recorded weights are needed.")
                    } else {
                        ForEach(Array(viewModel.portionEvidence.prefix(6))) { evidence in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(evidence.foodName.capitalized).font(.headline)
                                portionRow("Smaller recorded amounts", group: evidence.smaller)
                                portionRow("Larger recorded amounts", group: evidence.larger)
                                if evidence.excludedMissingWeightCount > 0 {
                                    Text("\(evidence.excludedMissingWeightCount) meals omitted because weight information was incomplete.")
                                        .font(.caption)
                                }
                            }
                            Divider()
                        }
                    }
                    Text("Portion groups are based on your own recorded amounts. Missing reports do not mean tolerance; other foods, preparation and medications can affect observations. This is not a safe portion recommendation.")
                        .font(.footnote)
                }
                GutCheckWellnessCard {
                    Text("Preparation observations").font(.headline)
                    Text("Compare explicitly recorded cooking methods for the same food.")
                        .font(.subheadline)
                    if viewModel.isLoading {
                        ProgressView()
                    } else if viewModel.error != nil {
                        Text("Preparation observations could not be loaded.")
                    } else if viewModel.preparationEvidence.isEmpty {
                        Text("At least three meals for each of two preparation methods are needed.")
                    } else {
                        ForEach(Array(viewModel.preparationEvidence.prefix(6))) { evidence in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(evidence.foodName.capitalized).font(.headline)
                                ForEach(evidence.methods) { method in
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(method.preparation.rawValue).font(.subheadline.weight(.medium))
                                        Text("\(method.mealsWithReports) of \(method.mealCount) meals followed by a timed symptom report")
                                        ProgressView(value: Double(method.mealsWithReports), total: Double(method.mealCount))
                                            .tint(GutCheckBrand.plum)
                                        Text("\(method.overlappingMealCount) overlapping meal windows")
                                    }
                                    .font(.caption)
                                    .accessibilityElement(children: .combine)
                                }
                            }
                            Divider()
                        }
                    }
                    Text("Cooking method, portion, added ingredients and other factors can differ. No report does not establish tolerance or a safe preparation method.")
                        .font(.footnote)
                }
                GutCheckWellnessCard {
                    Text("Meal history ideas").font(.headline)
                    if viewModel.dietaryScreeningUnavailable {
                        Text("Meal suggestions are unavailable because your dietary profile could not be read. Pull down to retry.")
                    } else if viewModel.mealSuggestions.isEmpty {
                        Text("No meal suggestions available yet.")
                    } else {
                        NavigationLink {
                            MealSuggestionsView(suggestions: viewModel.mealSuggestions)
                        } label: {
                            Label("Explore meal ideas", systemImage: "leaf")
                                .frame(minHeight: 44)
                        }
                    }
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        CalendarView(selectedTab: .meals)
                    } label: {
                        Label("Daily nutrition and meal history", systemImage: "chart.bar")
                            .frame(minHeight: 44)
                    }
                }
                GutCheckWellnessCard {
                    NavigationLink {
                        MedicationCalendarView()
                    } label: {
                        Label("Medication history", systemImage: "pills")
                            .frame(minHeight: 44)
                    }
                }
            }
            .padding()
            .foregroundStyle(GutCheckBrand.text(scheme))
        }
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Nutrition")
        .task {
            viewModel.setMealObservationWindow(observationWindow)
            await viewModel.loadInsights()
        }
        .onChange(of: observationWindow) { _, window in viewModel.setMealObservationWindow(window) }
        .task(id: wellnessStore.revision) {
            if wellnessStore.revision > 0 { await viewModel.loadInsights() }
        }
        .refreshable { await viewModel.loadInsights() }
    }

    private func portionRow(_ title: String, group: PortionObservationGroup) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.medium))
            Text("\(group.minGrams.formatted(.number.precision(.fractionLength(0...1))))–\(group.maxGrams.formatted(.number.precision(.fractionLength(0...1)))) g of food")
            Text("\(group.mealsWithReports) of \(group.mealCount) meals followed by a timed symptom report")
            ProgressView(value: Double(group.mealsWithReports), total: Double(group.mealCount))
                .tint(GutCheckBrand.plum)
            Text("\(group.overlappingMealCount) overlapping meal windows")
        }
        .font(.caption)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Shared Navigation Destinations

private struct AppNavigationDestinations: ViewModifier {
    var router: AppRouter
    var refreshManager: RefreshManager

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: AppDestination.self) { destination in
                switch destination {
                case .dashboard:
                    DashboardView()
                case .calendar(let date):
                    CalendarView(selectedDate: date)
                case .mealDetail(let id):
                    if let id = id {
                        MealDetailView(mealId: id)
                            .environment(router)
                            .environment(refreshManager)
                    } else {
                        Text("Invalid meal")
                    }
                case .symptomDetail(let id):
                    if let id = id {
                        SymptomDetailView(symptomId: id)
                            .environment(router)
                            .environment(refreshManager)
                    } else {
                        Text("Invalid symptom")
                    }
                case .settings:
                    SettingsView()
                case .analytics:
                    InsightsView()
                case .symptomHistory(let symptom):
                    SymptomDetailView(symptom: symptom)
                case .medicationList:
                    MedicationListView()
                }
            }
            .navigationDestination(for: SettingsRoute.self) { route in
                SettingsRoute.destinationView(for: route)
            }
    }
}

extension View {
    func withAppNavigationDestinations(router: AppRouter, refreshManager: RefreshManager) -> some View {
        modifier(AppNavigationDestinations(router: router, refreshManager: refreshManager))
    }
}

#Preview {
    AppRoot()
        .environment(LocalUserService.shared)
}
