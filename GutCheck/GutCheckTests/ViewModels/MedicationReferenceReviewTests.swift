import Foundation
import Testing
@testable import GutCheck

struct MedicationReferenceReviewTests {
    @Test func fractionalDoseRoundTripsInDeviceLocale() {
        let us = Locale(identifier: "en_US")
        let de = Locale(identifier: "de_DE")
        #expect(MedicationAmount.format(0.025, locale: us) == "0.025")
        #expect(MedicationAmount.format(0.025, locale: de) == "0,025")
        #expect(MedicationAmount.parse("0,025", locale: de) == 0.025)
        #expect(MedicationAmount.parse("0.025", locale: us) == 0.025)
        #expect(MedicationAmount.parse(MedicationAmount.format(1.234567890123, locale: de), locale: de) == 1.234567890123)
    }

    @Test func invalidAmountsAreNotAccepted() {
        let us = Locale(identifier: "en_US")
        let de = Locale(identifier: "de_DE")
        for value in ["", "-1", "nan", "inf", "0", "1,000"] {
            #expect(MedicationAmount.parse(value, locale: us) == nil)
        }
        #expect(MedicationAmount.parse("1.000", locale: de) == nil)
        #expect(MedicationAmount.format(.infinity, locale: us) == "Unknown")
    }

    @Test func matchesLiteralPhrasesIncludingNegationWithoutInference() {
        let found = MedicationLabelReview.matches(terms: ["nausea", "NAUSEA", "abdominal pain", "pain", "egg"],
            in: "No nausea. Abdominal pain was evaluated. Eggplant.")
        #expect(found == ["nausea", "abdominal pain", "pain"])
    }

    @Test func emptyTermsAndWordBoundaries() {
        #expect(MedicationLabelReview.matches(terms: ["", "a long phrase"], in: "a").isEmpty)
        #expect(MedicationLabelReview.matches(terms: ["grapefruit juice"], in: "Grapefruit-juice") == ["grapefruit juice"])
    }
}
