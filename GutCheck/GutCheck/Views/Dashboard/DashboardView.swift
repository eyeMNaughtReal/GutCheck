//
//  DashboardView.swift
//  GutCheck
//
//  Main dashboard view that provides users with a comprehensive overview of their health status.
//  Features include:
//  - Today's activity summary
//  - Health insights (score, focus, avoidance tips)
//  - Week selector for historical data browsing
//  - Real-time data updates via RefreshManager
//
//  Created by Mark Conley on 7/12/25.
//  Updated with Phase 2 Accessibility - February 23, 2026
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

#if DEBUG
#endif

struct DashboardView: View {
    @Environment(\.colorScheme) private var colorScheme
    // MARK: - Environment Objects
    
    /// Authentication service for user management and data access
    @Environment(LocalUserService.self) var userService
    
    /// Navigation router for programmatic navigation
    @Environment(AppRouter.self) var router
    
    /// Data store containing dashboard-specific data and insights
    @State private var dashboardStore = DashboardDataStore(preview: false)
    
    /// View model for recent activity display
    @State private var recentActivityViewModel = RecentActivityViewModel()

    /// Manager for coordinating data refresh across the app
    @Environment(RefreshManager.self) private var refreshManager

    @State private var showSymptom = false
    @State private var showDose = false

    private var previewEntries: [ActivityEntry] {
        let entries = recentActivityViewModel.recentEntries
        guard let latest = entries.first else { return [] }
        func kind(_ entry: ActivityEntry) -> Int {
            switch entry.type {
            case .meal: return 0
            case .symptom: return 1
            case .medication: return 2
            }
        }
        if let other = entries.first(where: { kind($0) != kind(latest) }) {
            return [latest, other]
        }
        return Array(entries.prefix(2))
    }

    private var guidance: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("YOUR DAILY GUIDANCE", systemImage: "sparkles").font(.subheadline)
            if let entry = previewEntries.first(where: { if case .meal = $0.type { return true }; return false }),
               case .meal(let meal) = entry.type {
                Text("How did you feel after \(meal.type.rawValue.lowercased())?").font(.headline)
                Text("You logged \(meal.name). Compare your meals and symptom reports over the last week.")
                    .font(.subheadline)
            } else {
                Text("Get to know your patterns").font(.headline)
                Text("Log a meal and how you felt afterwards to start comparing entries.").font(.subheadline)
            }
            Button {
                router.selectedTab = .insights
            } label: {
                Text("Explore my insights").font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(.white, in: RoundedRectangle(cornerRadius: 11))
                    .foregroundStyle(GutCheckBrand.plum)
            }
        }
        .padding()
        .foregroundStyle(.white)
        .background(GutCheckBrand.plum, in: RoundedRectangle(cornerRadius: 18))
    }

    private var journalPreview: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Calendar.current.isDateInToday(dashboardStore.selectedDate) ? "Today's journal" : dashboardStore.selectedDate.formatted(date: .abbreviated, time: .omitted))
                    .font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                if Calendar.current.isDateInToday(dashboardStore.selectedDate) {
                    Button { router.startMealLogging() } label: {
                        Image(systemName: "fork.knife.circle.fill")
                            .font(.title2)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Log a meal")
                }
            }
            if recentActivityViewModel.isLoading {
                ProgressView()
            } else if recentActivityViewModel.errorMessage != nil {
                Text("Couldn’t load recent entries.")
            } else if recentActivityViewModel.recentEntries.isEmpty {
                Button { router.presentLogEntryView() } label: {
                    Label("Add a journal entry", systemImage: "plus.circle")
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14))
                }
            } else {
                ForEach(previewEntries) { entry in
                    HStack {
                        Image(systemName: entry.icon).foregroundStyle(ColorTheme.primary)
                            .frame(width: 38, height: 38)
                            .background(Color.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading) {
                            switch entry.type {
                            case .meal(let meal):
                                Text(entry.title)
                                Text(meal.name).font(.subheadline)
                            case .symptom(let symptom):
                                Text("Bowel movement")
                                Text("Bristol type \(symptom.stoolType.rawValue)").font(.subheadline)
                            case .medication:
                                Text(entry.title)
                            }
                        }
                        Spacer()
                        Text(entry.timestamp, style: .time).font(.subheadline)
                    }
                    .padding(12)
                    .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 14))
                    .accessibilityElement(children: .combine)
                }
            }
            Button("View full journal") { router.selectedTab = .meals }
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 14) {
                    // User greeting and welcome message
                    GreetingHeaderView()
                        .padding(.top, 8)

                    TodayWellnessCard()
                    guidance
                    journalPreview

                    GutCheckWellnessCard {
                        Text("Quick log")
                            .font(.title3.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        Button {
                            router.startMealLogging()
                        } label: {
                            Label("Log food and drink", systemImage: "fork.knife")
                                .frame(minHeight: 44)
                        }
                        .foregroundStyle(GutCheckBrand.link(colorScheme))
                        Button {
                            router.startSymptomLogging()
                        } label: {
                            Label("Log bowel movement", systemImage: "heart.text.square")
                                .frame(minHeight: 44)
                        }
                        .foregroundStyle(GutCheckBrand.link(colorScheme))
                        Button { showSymptom = true } label: {
                            Label("Log digestive symptom", systemImage: "waveform.path")
                                .frame(minHeight: 44)
                        }
                        Button { showDose = true } label: {
                            Label("Log medication dose", systemImage: "pills")
                                .frame(minHeight: 44)
                        }
                    }
                    .foregroundStyle(GutCheckBrand.link(colorScheme))
                    .sheet(isPresented: $showSymptom) { WellnessEntryView(mode: .symptom) }
                    .sheet(isPresented: $showDose) { LogMedicationDoseView() }

                    GutCheckTodayHero()

                    // Week selector with refined design
                    // Arguments are labelled rather than using a trailing
                    // closure: with two closure parameters a trailing closure
                    // binds to the last one, which would silently wire the
                    // date-selection handler to the wrong callback.
                    WeekSelector(
                        selectedDate: $dashboardStore.selectedDate,
                        onDateSelected: { selectedDate in
                            dashboardStore.selectedDate = selectedDate
                            dashboardStore.loadDataForSelectedDate()
                            recentActivityViewModel.loadRecentActivity(for: selectedDate, userService: userService)
                        },
                        daySummaries: dashboardStore.weekSummaries,
                        onVisibleDatesChanged: { dates in
                            dashboardStore.loadWeekSummaries(for: dates)
                        }
                    )
                    .padding(.horizontal, -4)
                    
                    // Combined Today's Summary and Activity with enhanced card
                    TodaysActivitySummaryView(
                        viewModel: recentActivityViewModel,
                        selectedDate: dashboardStore.selectedDate
                    )

                    // Dashboard Insights - Redesigned for visual hierarchy
                    VStack(spacing: 16) {
                        // Insights Grid - Side by side for better use of space
                        VStack(spacing: 16) {
                            // Today's Focus Card
                            DashboardInsightCard(
                                icon: "target",
                                iconColor: .blue,
                                title: "Today's Focus",
                                content: dashboardStore.todaysFocus
                            )
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("Today's Focus: \(dashboardStore.todaysFocus)")
                            .accessibilityIdentifier(AccessibilityIdentifiers.Dashboard.todaysFocusCard)
                            
                            // Avoidance Tip Card
                            DashboardInsightCard(
                                icon: "exclamationmark.shield",
                                iconColor: .orange,
                                title: "Watch Out",
                                content: dashboardStore.avoidanceTip
                            )
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("Watch Out: \(dashboardStore.avoidanceTip)")
                            .accessibilityIdentifier(AccessibilityIdentifiers.Dashboard.avoidanceTipCard)
                        }
                    }
                    
                    // AI Insights Card
                    AIInsightsCard(
                        summary: dashboardStore.aiInsightSummary,
                        severity: dashboardStore.aiInsightSeverity
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("AI Insights: \(dashboardStore.aiInsightSummary)")
                    .accessibilityIdentifier(AccessibilityIdentifiers.Dashboard.aiInsightsCard)
                    
                    // Trigger alerts with better styling
                    if !dashboardStore.triggerAlerts.isEmpty {
                        VStack(spacing: 12) {
                            ForEach(dashboardStore.triggerAlerts, id: \.self) { alert in
                                TriggerAlertCard(alert: alert)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
            }
            .clipped()
            .background(GutCheckBrand.background(colorScheme))
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        // The avatar and settings button live in GreetingHeaderView now, so the
        // toolbar is intentionally empty here — a second avatar would duplicate it.
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            loadData()
        }
        .onChange(of: userService.currentUser) { _, _ in
            loadData()
        }
        .onChange(of: dashboardStore.selectedDate) { _, _ in
            dashboardStore.loadDataForSelectedDate()
        }
        .onChange(of: refreshManager.refreshToken) { _, _ in
            loadData()
            // The strip covers days other than the selected one, so it needs
            // its own reload — otherwise a meal logged today leaves the dot
            // unfilled until the week is navigated away and back.
            dashboardStore.reloadWeekSummaries()
        }
    }
    
    // MARK: - Private Methods
    
    /// Loads dashboard data for the currently selected date.
    private func loadData() {
        // Also refresh the insight store here. It was previously only reachable
        // via onChange(of: selectedDate), so on a cold launch — where the date
        // never changes — Today's Focus, Watch Out and AI Insights stayed empty
        // until the user tapped a date.
        dashboardStore.loadDataForSelectedDate()
        recentActivityViewModel.loadRecentActivity(for: dashboardStore.selectedDate, userService: userService)
    }
}

#Preview {
    DashboardView()
        .environment(LocalUserService.shared)
        .environment(AppRouter.shared)
        .environment(RefreshManager.shared)

}
