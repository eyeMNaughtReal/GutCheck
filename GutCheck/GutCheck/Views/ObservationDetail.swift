import SwiftUI

enum ObservationTopic: String {
    case weekly = "Weekly report"
    case food = "Food associations"
    case compounds = "Molecular and protein associations"
    case portions = "Portion observations"
    case preparation = "Preparation observations"
    case history = "Meal history ideas"
    case medication = "Medication observations"

    var presentation: (String, String, JournalTint) {
        switch self {
        case .weekly: ("Review the last seven days", "calendar", .lilac)
        case .food: ("Foods and later symptom reports", "fork.knife", .sage)
        case .compounds: ("Explore possible exposures", "atom", .lilac)
        case .portions: ("Compare smaller and larger servings", "chart.bar", .sky)
        case .preparation: ("Compare different cooking methods", "frying.pan", .apricot)
        case .history: ("Revisit meals you’ve logged", "book", .sage)
        case .medication: ("Review dose timing and symptom reports", "pills", .rose)
        }
    }
}

struct ObservationLink: View {
    let topic: ObservationTopic
    var body: some View {
        let (detail, icon, tint) = topic.presentation
        NavigationLink {
            ObservationDetail(topic: topic)
        } label: {
            JournalChoice(title: topic.rawValue, detail: detail, icon: icon, tint: tint)
        }
        .buttonStyle(.plain)
    }
}

private struct ObservationDetail: View {
    let topic: ObservationTopic
    @Environment(AppRouter.self) private var router
    @Environment(RefreshManager.self) private var refresh
    @AppStorage("gutcheck.mealObservationWindow") private var observationWindow: MealObservationWindow = .delayed
    @State private var viewModel = InsightsViewModel()
    @State private var wellnessStore = WellnessJournalStore.shared


    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if topic != .history { windowPicker }
                switch topic {
                case .weekly: weekly
                case .food: food
                case .compounds:
                    NavigationLink("Guide to food compounds") { CompoundGuide() }
                    compounds
                case .portions: portions
                case .preparation: preparation
                case .history: history
                case .medication:
                    MedicationEvidenceCard(evidence: viewModel.medicationEvidence,
                        mealWindow: viewModel.mealObservationWindow,
                        mealContext: viewModel.medicationMealContext, isLoading: viewModel.isLoading,
                        unavailable: viewModel.error != nil || viewModel.medicationEvidenceUnavailable)
                }
            }
            .padding()
        }
        .clipped()
        .background(ColorTheme.background)
        .navigationTitle(topic == .compounds ? "Compound associations" : topic.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: "\(wellnessStore.revision)-\(refresh.refreshToken)") {
            viewModel.setMealObservationWindow(observationWindow)
            await viewModel.loadInsights()
        }
        .onChange(of: observationWindow) { _, window in viewModel.setMealObservationWindow(window) }
        .refreshable { await viewModel.loadInsights() }
    }

    private var weekly: some View {
        GutCheckWellnessCard {
            Text("Last seven days").font(.headline).accessibilityAddTraits(.isHeader)
            if !viewModel.isLoading && viewModel.error == nil {
                Text("\(viewModel.weeklyMealCount) meals · \(viewModel.weeklySymptomCount) bowel entries")
                    .font(.headline).foregroundStyle(ColorTheme.primary)
            }
            Text("Reports \(observationWindow.title) after eating · Completed windows only").font(.subheadline)
            if viewModel.wellnessEvidenceUnavailable {
                Text("Some symptom records could not be loaded.").font(.footnote)
            }
            if viewModel.isLoading { ProgressView() }
            else if viewModel.error != nil { Text("Couldn’t load your journal. Pull down to retry.") }
            else if viewModel.weeklyFoodEvidence.isEmpty {
                Text("No foods with a completed observation window this week.")
                Button("Log a meal") { router.startMealLogging() }.frame(minHeight: 44)
            } else {
                ForEach(viewModel.weeklyFoodEvidence, id: \.foodName) { row in
                    Divider()
                    Text(row.foodName).font(.headline)
                    Text("\(row.mealsWithReportedSymptoms) of \(row.observedMealCount) meals followed by a report")
                    ProgressView(value: Double(row.mealsWithReportedSymptoms), total: Double(max(1, row.observedMealCount)))
                        .tint(GutCheckBrand.plum).accessibilityHidden(true)
                    Text("\(row.overlappingMealCount) overlapping windows").font(.caption)
                }
            }
            Text("Overlapping meals can share a report. Timing alone can’t identify a cause or establish tolerance.").font(.footnote)
            ObservationLink(topic: .food)
        }
    }

    private var history: some View {
        GutCheckWellnessCard {
            Text("Meals from the last 30 days").font(.headline)
            Text("Past meals are shown for reference. Check ingredients and restrictions before reusing an idea.").font(.subheadline)
            if viewModel.isLoading { ProgressView() }
            else if viewModel.error != nil { Text("Couldn’t load meals. Pull down to retry.") }
            else if viewModel.recentMeals.isEmpty { Text("Your recorded meals will appear here.") }
            else {
                ForEach(mealGroups, id: \.latest.id) { group in
                    if group.meals.count == 1 {
                        historyLink(group.latest)
                    } else {
                        DisclosureGroup {
                            ForEach(group.meals) { meal in historyLink(meal) }
                        } label: {
                            VStack(alignment: .leading) {
                                Text(group.latest.name).font(.headline)
                                Text("\(group.meals.count) entries · Last \(group.latest.date.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.subheadline)
                            }
                            .frame(minHeight: 44)
                        }
                    }
                }
            }
        }
    }

    private var mealGroups: [(latest: Meal, meals: [Meal])] {
        Dictionary(grouping: viewModel.recentMeals) { meal in
            [meal.name, meal.name.isEmpty ? meal.id : ""] + meal.foodItems.flatMap { [$0.name, $0.quantity] }
        }.values.compactMap { meals in
            guard let latest = meals.first else { return nil }
            return (latest, meals)
        }.sorted { $0.latest.date > $1.latest.date }
    }

    private func historyLink(_ meal: Meal) -> some View {
        Button { router.viewMealDetails(id: meal.id) } label: {
            VStack(alignment: .leading) {
                Text(meal.name.isEmpty ? meal.type.rawValue.capitalized : meal.name).font(.headline)
                Text(meal.date.formatted(date: .abbreviated, time: .shortened)).font(.subheadline)
            }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }

    private var windowPicker: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("After a meal").font(.headline).accessibilityHidden(true)
                Spacer()
                Picker("After a meal", selection: $observationWindow) {
                    ForEach(MealObservationWindow.allCases) { window in
                        Text(window.title).tag(window)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(minHeight: 44)
            }
            DisclosureGroup("How comparisons work") {
                Text("The selected time after eating applies to all meal comparisons. Only completed windows count. Foods joined by + were logged in exactly the same meals in this period.")
                    .font(.subheadline)
            }
            if viewModel.wellnessEvidenceUnavailable {
                Text("Independent symptom records could not be read. Observations currently include bowel-associated pain and urgency only.")
                    .font(.subheadline)
            }
        }
    }

    private var food: some View {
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
                ForEach(viewModel.foodExposureEvidence, id: \.foodName) { evidence in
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
    }

    private var compounds: some View {
        GutCheckWellnessCard {
            Text("Molecular and protein associations").font(.headline)
            Text("Matches are estimates. Timing alone cannot establish a cause.").font(.footnote)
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
                            CompoundIdentity(definition: definition)
                            Text("\(evidence.mealsWithReportedSymptoms) of \(evidence.observedMealCount) meals with possible exposure followed by a timed symptom report.")
                                .font(.subheadline)
                            DisclosureGroup("Ingredients and comparisons") {
                                VStack(alignment: .leading, spacing: 8) {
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
                            }
                            .font(.subheadline)
                            .accessibilityLabel("Ingredients and comparisons for \(definition.name)")
                        }
                        Divider()
                    }
                }
            }
            Text("Icons are compact structural schematics, not atomic-coordinate models. Inferred ingredients are not laboratory measurements. Shared ingredients and incomplete reporting can obscure the cause. Do not use these observations to diagnose an allergy, start a restrictive diet, or challenge a known allergen.")
                .font(.footnote)
        }
    }

    private var portions: some View {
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
                ForEach(viewModel.portionEvidence) { evidence in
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
    }

    private var preparation: some View {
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
                ForEach(viewModel.preparationEvidence) { evidence in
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
