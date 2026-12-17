import Foundation

let suite = "GutCheck.ConsentSmoke." + UUID().uuidString
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }

precondition(ExternalLookupProvider.allCases.allSatisfy { !$0.isAllowed(in: defaults) })
ExternalLookupProvider.usda.setAllowed(true, in: defaults)
precondition(ExternalLookupProvider.usda.isAllowed(in: defaults))
precondition(!ExternalLookupProvider.openFoodFacts.isAllowed(in: defaults))
precondition(!ExternalLookupProvider.dailyMed.isAllowed(in: defaults))
ExternalLookupProvider.dailyMed.setAllowed(true, in: defaults)
ExternalLookupProvider.usda.setAllowed(false, in: defaults)
precondition(!ExternalLookupProvider.usda.isAllowed(in: defaults))
precondition(ExternalLookupProvider.dailyMed.isAllowed(in: defaults))
ExternalLookupProvider.revokeAll(in: defaults)
precondition(ExternalLookupProvider.allCases.allSatisfy { !$0.isAllowed(in: defaults) })
print("PASS: default denial, independent choices, individual revocation, revoke-all")

for provider in ExternalLookupProvider.allCases {
    precondition(!ExternalLookupProvider.isApprovedForDistribution(provider, approved: []))
    precondition(ExternalLookupProvider.isApprovedForDistribution(provider, approved: [provider.rawValue]))
    precondition(!ExternalLookupProvider.isApprovedForDistribution(provider, approved: ["unknown"]))
    #if DEBUG
    precondition(provider.isAvailableInBuild)
    #else
    precondition(!provider.isAvailableInBuild) // standalone executable has no approval Info.plist
    #endif
}
print("PASS: explicit per-provider release approval; no default release approval")
