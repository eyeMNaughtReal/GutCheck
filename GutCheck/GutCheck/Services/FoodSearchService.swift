//  FoodSearchService.swift
//  GutCheck
//
//  Food search combining USDA FoodData Central and OpenFoodFacts.
//  Both sources are queried concurrently; results are merged and deduplicated.

import Foundation

@MainActor
@Observable class FoodSearchService: HasLoadingState {
    var results: [FoodSearchResult] = []
    private var searchGeneration = UUID()

    let loadingState = LoadingStateManager()

    private let usdaFoodService = USDAFoodService.shared
    private let openFoodFactsService = OpenFoodFactsService.shared

    func searchFoods(query: String) async {
        searchGeneration = UUID()
        let generation = searchGeneration
        results = []
        loadingState.startLoading()

        do {
            let found = try await performSearch(query: query)
            guard generation == searchGeneration else { return }
            try Task.checkCancellation()
            results = found
            loadingState.clearError()
        } catch {
            #if DEBUG
            #endif
            guard generation == searchGeneration else { return }
            if !Task.isCancelled { loadingState.setError(error.localizedDescription) }
        }

        loadingState.stopLoading()
    }

    private func performSearch(query: String) async throws -> [FoodSearchResult] {
        #if DEBUG
        #endif

        guard ExternalLookupProvider.usda.isAllowed() || ExternalLookupProvider.openFoodFacts.isAllowed() else {
            throw ExternalLookupConsentError.disabled
        }
        // Launch enabled searches concurrently
        async let usdaResults = fetchUSDAResults(query: query)
        async let offResults = fetchOpenFoodFactsResults(query: query)

        let (usda, off) = await (usdaResults, offResults)

        #if DEBUG
        #endif

        // Keep provider records distinct. Equal product names do not prove
        // identical formulation or justify mixing ingredient/nutrient fields.
        try Task.checkCancellation()
        let combined = (ExternalLookupProvider.usda.isAllowed() ? usda : []) + (ExternalLookupProvider.openFoodFacts.isAllowed() ? off : [])

        guard !combined.isEmpty else {
            throw FoodSearchError.noResults
        }

        // Deduplicate exact source records, not product names.
        var seen = Set<String>()
        let deduplicated = combined.filter { food in
            let key = (food.dataProvider?.rawValue ?? "Unknown") + ":" + food.id
            return seen.insert(key).inserted
        }

        // Sort by nutrition data completeness
        return deduplicated.sorted {
            calculateNutritionCompletenessScore($0) > calculateNutritionCompletenessScore($1)
        }

        #if DEBUG
        #endif
    }

    // MARK: - Per-source fetch helpers (soft-fail)

    private func fetchUSDAResults(query: String) async -> [FoodSearchResult] {
        guard ExternalLookupProvider.usda.isAllowed() else { return [] }
        do {
            let foods = try await usdaFoodService.searchFoods(query: query)
            return foods.map { usdaFoodService.convertToFoodSearchResult($0) }
        } catch {
            #if DEBUG
            #endif
            return []
        }
    }

    private func fetchOpenFoodFactsResults(query: String) async -> [FoodSearchResult] {
        guard ExternalLookupProvider.openFoodFacts.isAllowed() else { return [] }
        do {
            let products = try await openFoodFactsService.searchFoods(query: query, pageSize: 30)
            return products.map { openFoodFactsService.convertToFoodSearchResult($0) }
        } catch {
            #if DEBUG
            #endif
            return []
        }
    }

    // MARK: - Helper Methods

    private func calculateNutritionCompletenessScore(_ food: FoodSearchResult) -> Int {
        var score = 0
        if food.calories != nil { score += 3 }
        if food.protein != nil { score += 2 }
        if food.carbs != nil { score += 2 }
        if food.fat != nil { score += 2 }
        if food.fiber != nil { score += 1 }
        if food.sugar != nil { score += 1 }
        if food.sodium != nil { score += 1 }
        if food.brand != nil { score += 1 }
        if food.ingredients != nil { score += 1 }
        return score
    }

    // MARK: - Ingredient Enhancement

    /// A food name is not a product identifier. Do not attach the first
    /// search result's ingredients to an existing journal item. Select a
    /// matching database record explicitly or enter verified ingredients.
    func enhanceFoodItemWithIngredients(_ foodItem: FoodItem) async -> FoodItem {
        foodItem
    }

}

// MARK: - Errors

enum FoodSearchError: LocalizedError {
    case noResults

    var errorDescription: String? {
        switch self {
        case .noResults:
            return "No foods found. Try a different search term."
        }
    }
}
