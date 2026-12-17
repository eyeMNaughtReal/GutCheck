import Foundation

/// Explicit, independently revocable choices for the three lookup providers.
/// New installs and upgrades start disabled. A material change to the data
/// disclosure requires a new version, rather than carrying old consent forward.
enum ExternalLookupProvider: String, CaseIterable {
    case usda, openFoodFacts, dailyMed

    var preferenceKey: String { "gutcheck.lookupConsent.v1." + rawValue }
    var title: String {
        switch self {
        case .usda: return "USDA FoodData Central"
        case .openFoodFacts: return "Open Food Facts"
        case .dailyMed: return "DailyMed"
        }
    }

    func isAllowed(in defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: preferenceKey)
    }

    func setAllowed(_ allowed: Bool, in defaults: UserDefaults = .standard) {
        if allowed { defaults.set(true, forKey: preferenceKey) }
        else { defaults.removeObject(forKey: preferenceKey) }
    }

    static func revokeAll(in defaults: UserDefaults = .standard) {
        for provider in allCases { provider.setAllowed(false, in: defaults) }
    }
}

enum ExternalLookupConsentError: LocalizedError {
    case disabled
    var errorDescription: String? {
        "Online lookup is disabled. Enable the provider in Privacy & Security, or continue with manual logging."
    }
}
