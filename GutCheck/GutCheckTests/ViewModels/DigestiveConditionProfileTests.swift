import Foundation
import Testing
@testable import GutCheck

struct DigestiveConditionProfileTests {
    @Test func statusUpdatesWithoutDuplicateConditions() {
        var profile = DigestiveConditionProfile()
        profile.set(.gastroparesis, status: .personalConcern)
        profile.set(.reflux, status: .clinicianDiagnosed)
        profile.set(.gastroparesis, status: .underEvaluation)
        #expect(profile.entries.count == 2)
        #expect(profile.entries.first { $0.condition == .gastroparesis }?.status == .underEvaluation)
        profile.remove(.reflux)
        #expect(profile.entries.count == 1)
    }

    @Test func conditionsRemainOptionalAndDistinctFromSymptomRecords() throws {
        var profile = DigestiveConditionProfile()
        #expect(profile.entries.isEmpty)
        profile.set(.celiac, status: .personalConcern)
        let journal = WellnessJournal()
        #expect(journal.symptoms.isEmpty)
        let data = try JSONEncoder().encode(profile)
        #expect(try JSONDecoder().decode(DigestiveConditionProfile.self, from: data) == profile)
    }

    @Test func knownConditionsHaveReferenceLinksAndTrackingPrompts() {
        for condition in DigestiveCondition.allCases {
            #expect(!condition.trackingPrompt.isEmpty)
            if condition != .other {
                #expect(condition.referenceURL?.scheme == "https")
            }
        }
    }
}
