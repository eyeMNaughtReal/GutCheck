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
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                JournalEntryChoices()
                Text("Medications & history").font(.title3.bold()).padding(.top, 10)
                GutCheckWellnessCard {
                    NavigationLink { MedicationCalendarView() } label: {
                        Label("Medication history", systemImage: "clock").frame(minHeight: 44)
                    }
                    Divider()
                    NavigationLink { MedicationReferenceView() } label: {
                        Label("Medication reference", systemImage: "text.book.closed").frame(minHeight: 44)
                    }
                    Divider()
                    NavigationLink { MedicationListView() } label: {
                        Label("Manage medications", systemImage: "list.bullet").frame(minHeight: 44)
                    }
                    Divider()
                    NavigationLink { CalendarView(selectedTab: .symptoms) } label: {
                        Label("Symptom history", systemImage: "clock").frame(minHeight: 44)
                    }
                }
            }
            .padding()
        }
        .clipped()
        .background(ColorTheme.background)
        .navigationTitle("Log")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct GutCheckNutritionHub: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                NavigationLink { CalendarView(selectedTab: .meals) } label: {
                    JournalChoice(title: "Daily nutrition", detail: "Meal history and daily totals", icon: "chart.bar.fill", tint: .sky)
                }
                NavigationLink { CompoundGuide() } label: {
                    HStack(spacing: 12) {
                        CompoundIcon(compoundID: "lactose").frame(width: 46, height: 46)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Food compounds").font(.headline)
                            Text("Explore proteins, sugars and more").font(.subheadline)
                                .foregroundStyle(ColorTheme.secondaryText)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(ColorTheme.primary)
                    }
                    .padding(15)
                    .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 20))
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Food compounds")
                }
                NavigationLink { DietaryProfileView() } label: {
                    JournalChoice(title: "My food profile", detail: "Allergies, restrictions and preferences", icon: "leaf.fill", tint: .sage)
                }
                NavigationLink { DigestiveConditionProfileView() } label: {
                    JournalChoice(title: "Digestive health", detail: "Choose what you’d like to track", icon: "heart.fill", tint: .rose)
                }
                NavigationLink { IngredientAlternativesView() } label: {
                    JournalChoice(title: "Ingredient alternatives", detail: "Ideas based on your restrictions", icon: "arrow.triangle.swap", tint: .apricot)
                }
                NavigationLink { DietaryAdjustmentView() } label: {
                    JournalChoice(title: "My dietary adjustments", detail: "Compare how you feel before and after a change", icon: "calendar", tint: .lilac)
                }
                DisclosureGroup("Related insights") {
                    ObservationLink(topic: .food)
                    ObservationLink(topic: .compounds)
                }
                .padding(.horizontal)
            }
            .padding()
            .foregroundStyle(GutCheckBrand.text(scheme))
        }
        .clipped()
        .background(GutCheckBrand.background(scheme))
        .navigationTitle("Nutrition")
        .navigationBarTitleDisplayMode(.inline)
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
