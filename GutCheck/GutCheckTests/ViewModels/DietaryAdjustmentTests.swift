import Foundation
import Testing
@testable import GutCheck

@MainActor
struct DietaryAdjustmentTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let utc = TimeZone(secondsFromGMT: 0)!

    @Test func missingRatingsAreNotZeros() {
        var plan = DietaryAdjustmentPlan(description: "Test", start: start, observationDays: 14, timeZone: utc)
        plan.record(severity: 8, on: start)
        plan.record(severity: 4, on: start.addingTimeInterval(86400))
        plan.beginObservation(on: start.addingTimeInterval(7 * 86400))
        plan.record(severity: 0, on: start.addingTimeInterval(8 * 86400))
        let through = start.addingTimeInterval(10 * 86400)
        let baseline = plan.summary(for: .baseline, through: through)
        let after = plan.summary(for: .observation, through: through)
        #expect(baseline.recordedDays == 2)
        #expect(baseline.expectedDays == 7)
        #expect(baseline.meanSeverity == 6)
        #expect(after.recordedDays == 1)
        #expect(after.expectedDays == 4)
        #expect(after.meanSeverity == 0)
    }

    @Test func sameDayRatingReplacesPreviousValue() {
        var plan = DietaryAdjustmentPlan(description: "Test", start: start, observationDays: 7, timeZone: utc)
        plan.record(severity: 8, on: start)
        plan.record(severity: 3, on: start)
        #expect(plan.checkIns.count == 1)
        #expect(plan.severity(for: start) == 3)
    }

    @Test func periodBoundariesAndStop() {
        var plan = DietaryAdjustmentPlan(description: "Test", start: start, observationDays: 7, timeZone: utc)
        #expect(plan.phase(for: start.addingTimeInterval(6 * 86400)) == .baseline)
        #expect(plan.phase(for: start.addingTimeInterval(7 * 86400)) == nil)
        #expect(plan.isActive(on: start.addingTimeInterval(7 * 86400)))
        plan.beginObservation(on: start.addingTimeInterval(7 * 86400))
        #expect(plan.phase(for: start.addingTimeInterval(7 * 86400)) == .observation)
        #expect(plan.phase(for: start.addingTimeInterval(14 * 86400)) == nil)
        plan.record(severity: 11, on: start)
        plan.stop(on: start.addingTimeInterval(2 * 86400))
        plan.record(severity: 2, on: start)
        #expect(plan.checkIns.isEmpty)
        #expect(plan.summary(for: .baseline, through: start.addingTimeInterval(10 * 86400)).expectedDays == 3)
        #expect(plan.summary(for: .observation, through: start.addingTimeInterval(10 * 86400)).expectedDays == 0)
    }
}
