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

    /// Release builds fail closed until the owner has reviewed each provider's
    /// privacy, licensing and data-use obligations and explicitly configured it.
    /// This allowlist is separate from the user's revocable consent.
    var isAvailableInBuild: Bool {
        #if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
        return false
        #elseif DEBUG
        return true
        #else
        let approved = Bundle.main.object(forInfoDictionaryKey: "GutCheckApprovedLookupProviders") as? [String] ?? []
        return Self.isApprovedForDistribution(self, approved: approved)
        #endif
    }

    static func isApprovedForDistribution(_ provider: Self, approved: [String]) -> Bool {
        approved.contains(provider.rawValue)
    }

    var canLookup: Bool { isAvailableInBuild && isAllowed() }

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
