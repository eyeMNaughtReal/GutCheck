
//  InsightsView.swift
//  GutCheck
//
//  Fixed to use correct navigation and User model
//

import SwiftUI

struct InsightsView: View {
    @Environment(LocalUserService.self) var userService
    @Environment(AppRouter.self) var router
    @State private var viewModel = InsightsViewModel()
    @State private var wellnessStore = WellnessJournalStore.shared
    
    var body: some View {
        ScrollView {
            // Leading alignment so any section narrower than the screen lines up
            // with the rest rather than being centred.
            VStack(alignment: .leading, spacing: 24) {
                GutCheckFirstUseTip(id: "insights", title: "Look for patterns, not diagnoses",
                    message: "Compare recorded observations and review possible explanations. A missing symptom report is not proof of tolerance.")
                GutCheckWellnessCard {
                    Text("Your digestive observations").font(.title2.weight(.semibold))
                    Text("Last 30 days · Completed 2–8 hour meal windows")
                        .font(.subheadline)
                    if viewModel.isLoading {
                        ProgressView()
                    } else if viewModel.error != nil {
                        Text("Could not load journal observations. Pull down to retry.")
                    } else if viewModel.foodExposureEvidence.isEmpty {
                        Text("No completed meal observation windows yet.")
                    } else {
                        ForEach(Array(viewModel.foodExposureEvidence.prefix(8)), id: \.foodName) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(row.foodName).font(.headline)
                                Text("\(row.mealsWithReportedSymptoms) of \(row.observedMealCount) logged meals followed by a timed report.")
                                Text("\(row.overlappingMealCount) overlapping meal windows").font(.caption)
                            }
                            Divider()
                        }
                    }
                    Text("Other foods and medications may contribute. Missing reports do not establish tolerance. Review alternate windows and compound observations in Nutrition.")
                        .font(.footnote)
                }
                if viewModel.wellnessEvidenceUnavailable {
                    GutCheckWellnessCard {
                        Text("Independent symptom records unavailable. Food and medication observations currently include bowel-associated pain and urgency only.")
                            .font(.subheadline)
                    }
                }
                DigestiveTrendsCard()
                MedicationEvidenceCard(evidence: viewModel.medicationEvidence,
                    mealContext: viewModel.medicationMealContext, isLoading: viewModel.isLoading,
                    unavailable: viewModel.error != nil || viewModel.medicationEvidenceUnavailable)
                symptomExplorerCard
                symptomChartsCard

            }
            .padding()
        }
        // Without this the view falls through to the system background and renders
        // black, while every other tab renders navy.
        .background(ColorTheme.background)
        .navigationTitle("Insights")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: InsightsRoute.self) { route in
            switch route {
            case .insightDetail(let insight):
                InsightDetailView(insight: insight)
            case .categoryInsights(let category):
                CategoryInsightsView(category: category)
            case .weeklyTriggerReport(let report):
                WeeklyTriggerReportView(report: report)
            case .triggerPatternDetail(let pattern):
                TriggerPatternDetailView(pattern: pattern)
            case .symptomExplorer:
                SymptomExplorerView()
            case .symptomCharts:
                SymptomChartsView()
            case .mealSuggestions(let suggestions):
                MealSuggestionsView(suggestions: suggestions)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ProfileAvatarButton(user: userService.currentUser) {
                    router.presentSheet(.profile)
                }
            }
        }
        .refreshable {
            await viewModel.loadInsights()
        }
        .task(id: wellnessStore.revision) {
            await viewModel.loadInsights()
        }
    }
    
    // MARK: - View Components
    
    
    
    

    // MARK: - Summary Cards


    private func weeklyTriggerReportCard(report: WeeklyTriggerReport) -> some View {
        NavigationLink(value: InsightsRoute.weeklyTriggerReport(report)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "doc.text.magnifyingglass")
                        .typography(Typography.title2)
                        .foregroundStyle(ColorTheme.accent)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Weekly Trigger Report")
                            .typography(Typography.headline)
                            .foregroundStyle(ColorTheme.primaryText)
                        Text(reportDateRange(report))
                            .typography(Typography.caption)
                            .foregroundStyle(ColorTheme.secondaryText)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .foregroundStyle(ColorTheme.secondaryText)
                }

                HStack(spacing: 12) {
                    TriggerCountPill(count: report.newTriggers.count, label: "New", color: .red)
                    TriggerCountPill(count: report.recurringTriggers.count, label: "Recurring", color: .orange)
                    TriggerCountPill(count: report.resolvedTriggers.count, label: "Resolved", color: ColorTheme.success)
                }
            }
            .padding()
            .background(ColorTheme.surface)
            .clipShape(.rect(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.Insights.weeklyTriggerReportCard)
    }

    private func reportDateRange(_ report: WeeklyTriggerReport) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        let start = formatter.string(from: report.weekStart)
        let endFormatter = DateFormatter()
        endFormatter.dateFormat = "MMM d, yyyy"
        let end = endFormatter.string(from: report.weekEnd)
        return "\(start) – \(end)"
    }

    // MARK: - Trigger Pattern Summary

    private var triggerPatternSummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Top Trigger Patterns", systemImage: "exclamationmark.triangle.fill")
                .typography(Typography.headline)
                .foregroundStyle(ColorTheme.primaryText)

            ForEach(Array(viewModel.topTriggerPatterns.enumerated()), id: \.element.id) { index, pattern in
                NavigationLink(value: InsightsRoute.triggerPatternDetail(pattern)) {
                    HStack(spacing: 12) {
                        // Score badge
                        ZStack {
                            Circle()
                                .fill(triggerScoreColor(pattern.triggerScore.overall).opacity(0.15))
                                .frame(width: 44, height: 44)
                            Text("\(pattern.triggerScore.overall)")
                                .font(.subheadline.bold().monospacedDigit())
                                .foregroundStyle(triggerScoreColor(pattern.triggerScore.overall))
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(pattern.foodName)
                                .font(.subheadline.bold())
                                .foregroundStyle(ColorTheme.primaryText)

                            if let topInsight = pattern.summaryInsights.first {
                                Text(topInsight.headline)
                                    .typography(Typography.caption)
                                    .foregroundStyle(ColorTheme.secondaryText)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .typography(Typography.caption)
                            .foregroundStyle(ColorTheme.secondaryText)
                    }
                    .padding(12)
                    .background(ColorTheme.surface)
                    .clipShape(.rect(cornerRadius: 12))
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.Insights.triggerPatternCard(index))
            }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.Insights.triggerPatternSummarySection)
    }

    private func triggerScoreColor(_ score: Int) -> Color {
        if score >= 70 { return .red }
        if score >= 40 { return .orange }
        return .yellow
    }

    // MARK: - Meal Suggestions

    private var mealSuggestionsCard: some View {
        NavigationLink(value: InsightsRoute.mealSuggestions(viewModel.mealSuggestions)) {
            HStack(spacing: 12) {
                Image(systemName: "leaf.circle.fill")
                    .typography(Typography.title2)
                    .foregroundStyle(ColorTheme.success)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Meal History Ideas")
                        .typography(Typography.headline)
                        .foregroundStyle(ColorTheme.primaryText)
                    Text("\(viewModel.mealSuggestions.count) suggestions based on your history")
                        .typography(Typography.caption)
                        .foregroundStyle(ColorTheme.secondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(ColorTheme.secondaryText)
            }
            .padding()
            .background(ColorTheme.surface)
            .clipShape(.rect(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.Insights.mealSuggestionsCard)
    }

    // MARK: - Symptom Charts

    private var symptomChartsCard: some View {
        NavigationLink(value: InsightsRoute.symptomCharts) {
            HStack(spacing: 12) {
                Image(systemName: "chart.xyaxis.line")
                    .typography(Typography.title2)
                    .foregroundStyle(ColorTheme.accent)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Symptom Charts")
                        .typography(Typography.headline)
                        .foregroundStyle(ColorTheme.primaryText)
                    Text("Interactive graphs and trends")
                        .typography(Typography.caption)
                        .foregroundStyle(ColorTheme.secondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(ColorTheme.secondaryText)
            }
            .padding()
            .background(ColorTheme.surface)
            .clipShape(.rect(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.Insights.symptomChartsCard)
    }

    // MARK: - Symptom Explorer

    private var symptomExplorerCard: some View {
        NavigationLink(value: InsightsRoute.symptomExplorer) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass.circle.fill")
                    .typography(Typography.title2)
                    .foregroundStyle(ColorTheme.accent)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Symptom Explorer")
                        .typography(Typography.headline)
                        .foregroundStyle(ColorTheme.primaryText)
                    Text("Investigate meals before symptoms")
                        .typography(Typography.caption)
                        .foregroundStyle(ColorTheme.secondaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .foregroundStyle(ColorTheme.secondaryText)
            }
            .padding()
            .background(ColorTheme.surface)
            .clipShape(.rect(cornerRadius: 12))
            .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 2)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.Insights.symptomExplorerCard)
    }




}

// MARK: - Supporting Views




private struct PatternRow: View {
    let pattern: HealthPattern
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: pattern.iconName)
                .typography(Typography.title2)
                .foregroundStyle(ColorTheme.accent)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(pattern.title)
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.primaryText)
                
                Text(pattern.description)
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
                    .lineLimit(2)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundStyle(ColorTheme.secondaryText)
        }
        .padding()
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
    }
}


// MARK: - Preview

#Preview {
    InsightsView()
        .environment(LocalUserService.shared)
        .environment(AppRouter.shared)
}

#Preview {
    InsightsView()
        .environment(LocalUserService.shared)
}
