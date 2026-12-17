import Foundation
import Testing
@testable import GutCheck

struct ExternalLookupConsentTests {
    @Test func defaultsDenyAndChoicesAreIndependent() throws {
        let name = "GutCheck.ConsentTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(ExternalLookupProvider.allCases.allSatisfy { !$0.isAllowed(in: defaults) })
        ExternalLookupProvider.usda.setAllowed(true, in: defaults)
        #expect(ExternalLookupProvider.usda.isAllowed(in: defaults))
        #expect(!ExternalLookupProvider.openFoodFacts.isAllowed(in: defaults))
        #expect(!ExternalLookupProvider.dailyMed.isAllowed(in: defaults))
        ExternalLookupProvider.dailyMed.setAllowed(true, in: defaults)
        ExternalLookupProvider.usda.setAllowed(false, in: defaults)
        #expect(!ExternalLookupProvider.usda.isAllowed(in: defaults))
        #expect(ExternalLookupProvider.dailyMed.isAllowed(in: defaults))
        ExternalLookupProvider.revokeAll(in: defaults)
        #expect(ExternalLookupProvider.allCases.allSatisfy { !$0.isAllowed(in: defaults) })
    }
}
