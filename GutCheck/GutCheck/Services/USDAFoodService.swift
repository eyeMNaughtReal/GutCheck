//  USDAFoodService.swift
//  GutCheck
//
//  Food search using the USDA FoodData Central API.
//  API key is stored in Secrets.swift (excluded from version control).

import Foundation

class USDAFoodService {
    static let shared = USDAFoodService()
    private let baseURL = "https://api.nal.usda.gov/fdc/v1"
    private let rateLimiter = RateLimitingService.shared

    private var apiKey: String { Secrets.usdaAPIKey }

    private init() {}

    // MARK: - Search

    func searchFoods(query: String, pageSize: Int = 25) async throws -> [USDAFood] {
        try rateLimiter.checkLimit(for: .foodSearchUSDA)

        var components = URLComponents(string: baseURL + "/foods/search")
        components?.queryItems = [URLQueryItem(name: "query", value: query), URLQueryItem(name: "pageSize", value: String(pageSize))]
        if let query = components?.percentEncodedQuery { components?.percentEncodedQuery = query.replacingOccurrences(of: "+", with: "%2B") }
        guard let url = components?.url else {
            throw USDAFoodError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")

        #if DEBUG
        #endif

        do {
            let (data, response) = try await FoodLookupTransport.data(for: request)

            if let httpResponse = response as? HTTPURLResponse {
                #if DEBUG
                #endif
                switch httpResponse.statusCode {
                case 200: break
                case 403: throw USDAFoodError.invalidAPIKey
                default: throw USDAFoodError.httpError(httpResponse.statusCode)
                }
            }

            let searchResponse = try JSONDecoder().decode(USDASearchResponse.self, from: data)
            #if DEBUG
            #endif
            return searchResponse.foods

        } catch let decodingError as DecodingError {
            #if DEBUG
            #endif
            throw USDAFoodError.decodingError(decodingError)
        } catch let usdaError as USDAFoodError {
            throw usdaError
        } catch {
            #if DEBUG
            #endif
            throw USDAFoodError.networkError(error)
        }
    }

    // MARK: - Conversion

    func convertToFoodSearchResult(_ food: USDAFood) -> FoodSearchResult {
        // Build nutrient lookup by ID for O(1) access
        var nutrients: [Int: Double] = [:]
        for nutrient in food.foodNutrients {
            nutrients[nutrient.nutrientId] = nutrient.value
        }

        // USDA nutrient values are per 100g. Scale to the food's serving size.
        let servingQty: Double
        let servingUnit: String

        if let size = food.servingSize, let unit = food.servingSizeUnit,
           size.isFinite, size > 0, unit.lowercased() == "g" {
            servingQty = size
            servingUnit = unit.lowercased()
        } else {
            servingQty = 100.0
            servingUnit = "g"
        }

        let multiplier = servingQty / 100.0

        // Helpers that apply unit conversions to match OpenFoodFacts convention (grams per serving)
        func grams(_ id: Int) -> Double? {
            nutrients[id].map { $0 * multiplier }           // already g/100g
        }
        func fromMg(_ id: Int) -> Double? {
            nutrients[id].map { ($0 / 1_000.0) * multiplier }     // mg/100g → g/serving
        }
        func fromMcg(_ id: Int) -> Double? {
            nutrients[id].map { ($0 / 1_000_000.0) * multiplier } // mcg/100g → g/serving
        }

        let name = food.description
            .capitalized
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let servings = servingOptions(for: food, name: name, servingQty: servingQty, servingUnit: servingUnit)

        return FoodSearchResult(
            id: String(food.fdcId),
            name: name,
            brand: food.brandOwner ?? food.brandName,
            dataProvider: .usda,
            // Macronutrients (g/100g)
            calories: grams(1008),
            protein: grams(1003),
            carbs: grams(1005),
            fat: grams(1004),
            fiber: grams(1079),
            sugar: grams(2000),
            // Sodium (mg → g to match OpenFoodFacts)
            sodium: fromMg(1093),
            servingUnit: servingUnit,
            servingQty: servingQty,
            servingWeight: servingQty,
            servingOptions: servings.options,
            defaultServing: servings.defaultOption,
            ingredients: food.ingredients,
            // Additional fats (g/100g)
            saturatedFat: grams(1258),
            transFat: grams(1257),
            polyunsaturatedFat: grams(1292),
            monounsaturatedFat: grams(1293),
            // Cholesterol (mg → g)
            cholesterol: fromMg(1253),
            // Minerals (mg → g)
            potassium: fromMg(1092),
            calcium: fromMg(1087),
            iron: fromMg(1089),
            magnesium: fromMg(1090),
            phosphorus: fromMg(1091),
            zinc: fromMg(1095),
            copper: fromMg(1098),
            manganese: fromMg(1101),
            // Selenium (mcg → g)
            selenium: fromMcg(1103),
            // Vitamins
            vitaminA: fromMcg(1106),    // mcg RAE → g
            vitaminC: fromMg(1162),     // mg → g
            vitaminD: fromMcg(1114),    // mcg → g
            vitaminE: fromMg(1109),     // mg → g
            vitaminK: fromMcg(1185),    // mcg → g
            thiamin: fromMg(1165),
            riboflavin: fromMg(1166),
            niacin: fromMg(1167),
            vitaminB6: fromMg(1175),
            folate: fromMcg(1177),      // mcg → g
            vitaminB12: fromMcg(1178),  // mcg → g
            biotin: fromMcg(1176),      // mcg → g
            pantothenicAcid: fromMg(1170),
            // Essential amino acids (g/100g)
            histidine: grams(1221),
            isoleucine: grams(1212),
            leucine: grams(1213),
            lysine: grams(1214),
            methionine: grams(1215),
            phenylalanine: grams(1217),
            threonine: grams(1211),
            tryptophan: grams(1210),
            valine: grams(1219),
            // Non-essential amino acids (g/100g)
            alanine: grams(1222),
            arginine: grams(1220),
            asparticAcid: grams(1223),
            cysteine: grams(1216),
            glutamicAcid: grams(1224),
            glycine: grams(1225),
            proline: grams(1226),
            serine: grams(1227),
            tyrosine: grams(1218),
            // Other
            water: grams(1051),
            ash: grams(1007),
            caffeine: fromMg(1057),
            theobromine: fromMg(1058)
        )
    }

    // MARK: - Serving sizes

    /// The text FNDDS uses for the measure that carries its default portion
    /// weight without naming a portion. Useless as a label, but its weight is
    /// the best hint available for which named measure to start on.
    private static let unnamedMeasureText = "quantity not specified"

    /// Reads the portions a USDA record offers.
    ///
    /// `foodMeasures` is where the useful portions live and it is the same
    /// search response the app already fetches — no extra request. Survey
    /// (FNDDS) foods, which is what a restaurant item resolves to, carry
    /// entries like "1 McDonald's Big Mac" at 205 g while reporting nutrition
    /// per 100 g. Branded foods instead declare `servingSize` plus a household
    /// description, so both are folded in.
    private func servingOptions(
        for food: USDAFood,
        name: String,
        servingQty: Double,
        servingUnit: String
    ) -> (options: [ServingOption], defaultOption: ServingOption?) {

        let measures = food.foodMeasures ?? []

        // The weight the source itself treats as one portion, when it says so.
        let unnamedGrams = measures.first {
            $0.disseminationText?.lowercased().trimmingCharacters(in: .whitespaces) == Self.unnamedMeasureText
        }?.gramWeight

        var options: [ServingOption] = measures.compactMap { measure in
            guard let text = measure.disseminationText,
                  text.lowercased().trimmingCharacters(in: .whitespaces) != Self.unnamedMeasureText,
                  let grams = measure.gramWeight
            else { return nil }
            return ServingOption(label: text, gramWeight: grams)
        }

        // A branded record's own serving: "1 ONZ" or "3 pieces" at a declared
        // weight. Only trustworthy when the unit is grams — `servingSize` can
        // be millilitres, and the nutrition scaling already assumes water
        // density there without this making a second claim about it.
        if servingUnit == "g", servingQty > 0, servingQty != 100,
           let household = food.householdServingFullText,
           let option = ServingOption(label: household, gramWeight: servingQty) {
            options.append(option)
        }

        // Grams is always available as an escape hatch, and doubles as the
        // baseline that used to be the only choice.
        let baseline = ServingOption.grams(servingQty > 0 ? servingQty : 100)
        if let baseline { options.append(baseline) }

        let normalized = ServingSizeResolver.normalize(options)

        // Falling back to the baseline rather than to nothing keeps the picker
        // and the logged figures in agreement: an unselected picker next to a
        // portion the app chose anyway is the confusing state.
        let defaultOption = ServingSizeResolver.defaultOption(
            forFoodNamed: name,
            from: normalized,
            preferredGrams: unnamedGrams
        ) ?? baseline

        return (normalized, defaultOption)
    }
}

// MARK: - Errors

enum USDAFoodError: LocalizedError {
    case invalidURL
    case invalidAPIKey
    case httpError(Int)
    case decodingError(DecodingError)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL for USDA FoodData Central API"
        case .invalidAPIKey:
            return "USDA API key is invalid or unauthorized"
        case .httpError(let code):
            return "HTTP error \(code) from USDA FoodData Central API"
        case .decodingError(let error):
            return "Failed to decode USDA response: \(error.localizedDescription)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}

// MARK: - Response Models

private struct USDASearchResponse: Codable {
    let totalHits: Int
    let currentPage: Int
    let totalPages: Int
    let foods: [USDAFood]
}

struct USDAFood: Codable {
    let fdcId: Int
    let description: String
    let dataType: String?
    let brandOwner: String?
    let brandName: String?
    let ingredients: String?
    let servingSize: Double?
    let servingSizeUnit: String?
    let householdServingFullText: String?

    /// Household portions with their gram weights — "1 McDonald's Big Mac",
    /// 205 g. Present on Survey (FNDDS) records and empty on most others.
    let foodMeasures: [USDAFoodMeasure]?

    let foodNutrients: [USDAFoodNutrient]
}

struct USDAFoodMeasure: Codable {
    /// How the portion reads, e.g. "1 medium fast food order".
    let disseminationText: String?
    let gramWeight: Double?
}

struct USDAFoodNutrient: Codable {
    let nutrientId: Int
    let nutrientName: String?
    let unitName: String?
    let value: Double
}
