//
//  Enhanced FoodSearchViewModel.swift
//  GutCheck
//
//  Updated to properly populate comprehensive nutrition data

import Foundation

@MainActor
@Observable class FoodSearchViewModel {
    // Search state
    var searchQuery: String = ""
    var isSearching: Bool = false
    var hasSearched: Bool = false
    var searchError: String?
    private var searchTask: Task<Void, Never>?
    private var searchGeneration = UUID()
    var searchResults: [FoodItem] = []
    var selectedFoodItem: FoodItem?
    var recentSearches: [String] = []
    var recentItems: [FoodItem] = []
    
    let foodCategories = [
        "Fruits", "Vegetables", "Meat", "Dairy",
        "Grains", "Beverages", "Snacks", "Fast Food"
    ]
    
    private let foodSearchService = FoodSearchService()

    init() {
        // Start with an empty history; do not present fixture foods as user records.
        loadRecentItems()
        
        // Removed automatic debounced search - now only searches on button press
    }

    func search() {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        cancelSearch()
        guard !query.isEmpty else { return }
        guard ExternalLookupProvider.usda.isAllowed() || ExternalLookupProvider.openFoodFacts.isAllowed() else {
            searchError = ExternalLookupConsentError.disabled.localizedDescription
            return
        }
        isSearching = true
        hasSearched = true
        let generation = searchGeneration
        searchTask = Task {
            await foodSearchService.searchFoods(query: query)
            guard !Task.isCancelled, generation == searchGeneration else { return }
            searchError = foodSearchService.loadingState.errorMessage
            
            let foods = foodSearchService.results.map { nfood in
                return createEnhancedFoodItem(from: nfood)
            }
            
            self.searchResults = foods
            self.isSearching = false
            
            // Add to recent searches
            if searchError == nil && !self.recentSearches.contains(query) {
                self.recentSearches.insert(query, at: 0)
                if self.recentSearches.count > 5 {
                    self.recentSearches.removeLast()
                }
            }
        }
    }
    
    private func createEnhancedFoodItem(from nfood: FoodSearchResult) -> FoodItem {
        // The portion to log, and how far the source's figures have to move to
        // describe it. `defaultServing` is the source's own idea of one
        // portion; when it has none the figures stay as reported.
        let serving = nfood.defaultServing
        let servingFactor = nfood.scaleFactor(for: serving)

        // Extract serving information
        let servingQty = nfood.servingQty ?? 1.0
        let servingUnit = nfood.servingUnit ?? "serving"
        let servingWeightGrams = serving?.gramWeight ?? nfood.servingWeight

        // Create quantity string
        let quantityString = serving?.quantityDescription(count: 1)
            ?? "\(servingQty.formatted(.number)) \(servingUnit)"

        // Parse ingredients from Nutritionix ingredients string
        let ingredientList: [String] = parseIngredients(from: nfood.ingredients)
        
        // Nutrition details come from FoodSearchResult.nutritionDetailStrings(),
        // the single place that knows the label names, units and conversions.
        //
        // This used to hand-build a parallel dictionary with its own keys, and
        // they had drifted apart: it wrote "calcium_dv"/"iron_dv"/
        // "vitamin_a_dv"/"vitamin_c_dv", while NutritionDetailsView looks up
        // "Calcium"/"calcium". Nothing matched, so Vitamins & Minerals was
        // always empty for searched foods — and magnesium, zinc, selenium and
        // the B vitamins were never written at all.
        var nutritionDict = nfood.nutritionDetailStrings(scaledBy: servingFactor)

        if let brand = nfood.brand {
            nutritionDict["brand"] = brand
        }

        // Allergens the source declared outright, plus anything keyword matching
        // spots. The declared set is what catches a French ingredient list —
        // "Lait" never matches the English keyword table, but the record's
        // `en:milk` tag does.
        let detected = detectAllergens(from: nfood.name, brand: nfood.brand, ingredients: ingredientList)
        let allergens = Array(Set(nfood.declaredAllergens + detected)).sorted()
        
        // Main nutrition info, scaled the same way the detail dictionary above
        // was. Built by the result itself so the two cannot disagree about
        // units — sodium in particular crosses grams to milligrams here.
        let nutrition = nfood.nutritionInfo(scaledBy: servingFactor)

        let foodItem = FoodItem(
            id: UUID().uuidString,
            name: nfood.name,
            quantity: quantityString,
            estimatedWeightInGrams: servingWeightGrams,
            ingredients: ingredientList,
            allergens: allergens,
            nutrition: nutrition,
            source: .manual,
            isUserEdited: false,
            nutritionDetails: nutritionDict,
            servingOptions: nfood.servingOptions.isEmpty ? nil : nfood.servingOptions,
            selectedServing: serving,
            servingCount: serving.map { _ in 1 },
            dataProvider: nfood.dataProvider,
            providerRecordID: nfood.dataProvider == nil ? nil : nfood.id
        )
        
        // Enrich with ingredient breakdown analysis
        return IngredientBreakdownService.shared.enrichFoodItem(foodItem)
    }
    
    private func detectAllergens(from foodName: String, brand: String?, ingredients: [String]) -> [String] {
        var allergens: [String] = []
        
        let allergenKeywords: [(String, [String])] = [
            ("Dairy", ["milk", "cheese", "cream", "butter", "whey", "casein", "lactose", "yogurt"]),
            ("Gluten", ["wheat", "barley", "rye", "malt", "bread", "flour", "gluten", "oats"]),
            ("Soy", ["soy", "soya", "soybean", "tofu", "tempeh", "lecithin"]),
            ("Eggs", ["egg", "albumin", "mayonnaise", "meringue"]),
            ("Tree Nuts", ["almond", "cashew", "walnut", "pecan", "hazelnut", "pistachio", "macadamia", "brazil nut"]),
            ("Peanuts", ["peanut", "groundnut", "arachis"]),
            ("Fish", ["fish", "salmon", "tuna", "cod", "anchovy", "sardine", "herring"]),
            ("Shellfish", ["shrimp", "crab", "lobster", "shellfish", "prawn", "crawfish", "mollusc"]),
            ("Sesame", ["sesame", "tahini", "benne"])
        ]
        
        // Combine all text sources for searching
        let searchTexts = [foodName, brand ?? "", ingredients.joined(separator: " ")].joined(separator: " ").lowercased()
        
        for (allergen, keywords) in allergenKeywords {
            if keywords.contains(where: { searchTexts.contains($0) }) {
                allergens.append(allergen)
            }
        }
        
        return allergens
    }

    func cancelSearch() {
        searchTask?.cancel()
        searchTask = nil
        searchGeneration = UUID()
        searchResults = []
        hasSearched = false
        isSearching = false
        searchError = nil
    }

    func clearSearch() {
        cancelSearch()
        searchQuery = ""
    }

    func selectFoodItem(_ item: FoodItem) {
        selectedFoodItem = item
    }
    
    func enhanceFoodItemWithIngredients(_ foodItem: FoodItem) async -> FoodItem {
        return await foodSearchService.enhanceFoodItemWithIngredients(foodItem)
    }


    func createCustomFoodItem() {
        var customItem = FoodItem(
            name: searchQuery.isEmpty ? "New Food Item" : searchQuery,
            quantity: "1 serving",
            nutrition: NutritionInfo()
        )
        customItem = IngredientBreakdownService.shared.enrichFoodItem(customItem)
        selectedFoodItem = customItem
    }

    func addToMeal(_ foodItem: FoodItem) {
        // Add to recent items
        if !recentItems.contains(where: { $0.id == foodItem.id }) {
            recentItems.insert(foodItem, at: 0)
            if recentItems.count > 10 {
                recentItems.removeLast()
            }
            saveRecentItems()
        }
        
        // Add to unified meal builder service
        MealBuilderService.shared.addFoodItem(foodItem)
    }

    // MARK: - Ingredient Parsing
    
    private func parseIngredients(from ingredientsString: String?) -> [String] {
        guard let ingredientsString, !ingredientsString.isEmpty else { return [] }

        // Normalise the word separators, then let the parser handle commas so
        // brackets are respected rather than split through.
        let normalized = ingredientsString
            .replacingOccurrences(of: " and ", with: ", ")
            .replacingOccurrences(of: " & ", with: ", ")

        return IngredientTextParser.split(normalized).map { $0.lowercased() }
    }
    
    // MARK: - Recent Items Management
    
    func loadRecentItems() {
        // History is session-local until a verified journal-backed query is implemented.
        recentItems = []
    }
    
    private func loadSampleRecentItems() {
        recentItems = [
            FoodItem(
                name: "Steel Cut Oatmeal",
                quantity: "1 cup cooked",
                estimatedWeightInGrams: 240.0,
                ingredients: ["steel cut oats", "water"],
                allergens: ["Gluten"],
                nutrition: NutritionInfo(
                    calories: 158,
                    protein: 6.0,
                    carbs: 27.0,
                    fat: 3.0,
                    fiber: 4.0,
                    sugar: 1.0,
                    sodium: 9.0
                ),
                nutritionDetails: [
                    "calories": "158",
                    "protein": "6.0",
                    "total_carbohydrate": "27.0",
                    "total_fat": "3.0",
                    "dietary_fiber": "4.0",
                    "sugars": "1.0",
                    "sodium": "9.0",
                    "iron_dv": "10",
                    "magnesium_mg": "63"
                ]
            ),
            FoodItem(
                name: "Organic Free-Range Chicken Breast",
                quantity: "6 oz",
                estimatedWeightInGrams: 170.0,
                ingredients: ["chicken breast"],
                allergens: [],
                nutrition: NutritionInfo(
                    calories: 280,
                    protein: 54.0,
                    carbs: 0.0,
                    fat: 6.0,
                    fiber: 0.0,
                    sugar: 0.0,
                    sodium: 126.0
                ),
                nutritionDetails: [
                    "calories": "280",
                    "protein": "54.0",
                    "total_carbohydrate": "0.0",
                    "total_fat": "6.0",
                    "sodium": "126.0",
                    "vitamin_b6_mg": "1.6",
                    "niacin_mg": "22.6",
                    "phosphorus_mg": "259"
                ]
            ),
            FoodItem(
                name: "Plain Greek Yogurt",
                quantity: "1 cup",
                estimatedWeightInGrams: 245.0,
                ingredients: ["cultured pasteurized nonfat milk", "live active cultures"],
                allergens: ["Dairy"],
                nutrition: NutritionInfo(
                    calories: 150,
                    protein: 20.0,
                    carbs: 9.0,
                    fat: 4.0,
                    fiber: 0.0,
                    sugar: 9.0,
                    sodium: 65.0
                ),
                nutritionDetails: [
                    "calories": "150",
                    "protein": "20.0",
                    "total_carbohydrate": "9.0",
                    "total_fat": "4.0",
                    "sugars": "9.0",
                    "sodium": "65.0",
                    "calcium_dv": "25",
                    "vitamin_b12_mcg": "1.4"
                ]
            )
        ]
    }

    private func saveRecentItems() {
        // In a real app, save to UserDefaults or Core Data
    }
}
