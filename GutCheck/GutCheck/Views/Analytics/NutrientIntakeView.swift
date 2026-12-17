import SwiftUI

struct NutrientIntakeView: View {
    @State private var days = 30
    @State private var meals: [Meal] = []
    @State private var loading = true
    @State private var unavailable = false
    @State private var showAll = false
    @State private var completedDays = 0
    @State private var topics: [RestrictionNutrientTopic] = []
    @State private var restrictionsUnavailable = false

    private var totals: [RecordedNutrientTotal] {
        NutrientIntakeCalculator.totals(meals: meals)
    }

    private var visibleTotals: [RecordedNutrientTotal] {
        if showAll { return totals }
        let focus: Set<RecordedNutrient> = [.protein, .fiber, .calcium, .iron, .vitaminD, .vitaminB12, .folate, .sodium]
        return totals.filter { focus.contains($0.nutrient) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GutCheckWellnessCard {
                    Text("Recorded nutrient intake").font(.title2.weight(.semibold))
                    Text("Review what your food journal contains. Dietary restrictions can make some nutrients worth discussing with your care team.")
                        .font(.subheadline)
                    Picker("Review period", selection: $days) {
                        Text("7 days").tag(7)
                        Text("30 days").tag(30)
                    }
                    .pickerStyle(.segmented)
                    Text("Previous completed calendar days, excluding today.")
                        .font(.caption)
                }
                if restrictionsUnavailable {
                    GutCheckWellnessCard { Text("Dietary profile unavailable. Nutrient observations do not include restriction-specific guidance.") }
                }
                ForEach(topics) { topic in
                    GutCheckWellnessCard {
                        Text(topic.restrictionName).font(.headline)
                        Text(topic.note).font(.subheadline)
                        if !loading && !unavailable {
                            ForEach(totals.filter { topic.nutrients.contains($0.nutrient) }) { row in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(row.nutrient.rawValue).font(.subheadline.weight(.medium))
                                    if let average = row.averageOnDaysWithValues {
                                        Text("Recorded average: \(average.formatted(.number.precision(.significantDigits(1...4)))) \(row.nutrient.unit) on days with values")
                                    } else {
                                        Text("No usable nutrient amount recorded")
                                    }
                                    Text("\(row.itemsWithValues)/\(row.itemCount) food items with values").font(.caption)
                                }
                                .font(.subheadline)
                            }
                        }
                        if let url = URL(string: topic.sourceURL) {
                            Link("Read nutrient guidance", destination: url).frame(minHeight: 44)
                        }
                    }
                }
                if loading {
                    ProgressView("Loading recorded nutrition")
                } else if unavailable {
                    GutCheckWellnessCard {
                        Text("Could not load your food records.")
                        Button("Retry") { Task { await load() } }
                    }
                } else if meals.flatMap(\.foodItems).isEmpty {
                    GutCheckWellnessCard {
                        Text("No food items recorded in this period.")
                    }
                } else {
                    GutCheckWellnessCard {
                        Text("Journal coverage").font(.headline)
                        Text("\(totals.first?.loggedDays ?? 0) of \(completedDays) days have recorded food items.")
                        Text("Logged days may still be incomplete. No food record does not mean no food was consumed.")
                            .font(.footnote)
                    }
                    GutCheckWellnessCard {
                        Toggle("Show all recorded nutrients", isOn: $showAll)
                        ForEach(visibleTotals) { row in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(row.nutrient.rawValue).font(.headline)
                                if let average = row.averageOnDaysWithValues {
                                    Text("\(average.formatted(.number.precision(.significantDigits(1...4)))) \(row.nutrient.unit) per day with values")
                                        .font(.subheadline)
                                    Text("Recorded total: \((row.total ?? 0).formatted(.number.precision(.significantDigits(1...4)))) \(row.nutrient.unit)")
                                        .font(.caption)
                                } else {
                                    Text("Amount unavailable").font(.subheadline)
                                }
                                Text("\(row.itemsWithValues) of \(row.itemCount) logged food items have a usable value · \(row.daysWithValues) of \(row.loggedDays) logged days")
                                    .font(.caption)
                                if row.itemCount > 0 {
                                    ProgressView(value: Double(row.itemsWithValues), total: Double(row.itemCount))
                                        .tint(GutCheckBrand.plum)
                                }
                                if !row.hasCompleteItemCoverage {
                                    Text("Incomplete nutrient information").font(.caption.weight(.medium))
                                }
                            }
                            .accessibilityElement(children: .combine)
                            Divider()
                        }
                    }
                    GutCheckWellnessCard {
                        Text("What these observations mean").font(.headline)
                        Text("The averages describe only recorded values, not your full dietary intake or absorption. A low recorded amount or missing value does not establish a nutrient deficiency. Discuss concerns with your clinician or dietitian, especially when following medical restrictions.")
                            .font(.subheadline)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Nutrient intake")
        .task(id: days) { await load() }
        .refreshable { await load() }
    }

    @MainActor
    private func load() async {
        let period = days
        loading = true
        unavailable = false
        meals = []
        topics = []
        restrictionsUnavailable = false
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: Date.now)
        guard let start = calendar.date(byAdding: .day, value: -period, to: end) else {
            loading = false
            unavailable = true
            return
        }
        let profile = LocalUserService.currentProfileId
        do {
            let restrictions = try LocalStorageService.shared.readPrivateData(type: "dietaryProfile", id: profile, as: [DietaryRestriction].self) ?? []
            topics = RestrictionNutrientReview.topics(for: restrictions)
        } catch {
            restrictionsUnavailable = true
        }
        do {
            let result = try await MealRepository.shared.fetchMealsForDateRange(
                startDate: start, endDate: end, userId: profile)
            guard !Task.isCancelled, days == period, profile == LocalUserService.currentProfileId else { return }
            meals = result.filter { $0.date >= start && $0.date < end }
            completedDays = period
        } catch {
            guard !Task.isCancelled, days == period, profile == LocalUserService.currentProfileId else { return }
            unavailable = true
        }
        loading = false
    }
}
