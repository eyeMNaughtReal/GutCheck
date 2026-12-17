import Foundation

enum MealObservationWindow: String, CaseIterable, Identifiable {
    case early = "early"
    case delayed = "delayed"
    case extended = "extended"

    var id: String { rawValue }
    var hours: ClosedRange<TimeInterval> {
        switch self {
        case .early: return 0...2
        case .delayed: return 2...8
        case .extended: return 8...24
        }
    }
    var seconds: ClosedRange<TimeInterval> {
        (hours.lowerBound * 3600)...(hours.upperBound * 3600)
    }
    var title: String {
        switch self {
        case .early: return "0–2 hours"
        case .delayed: return "2–8 hours"
        case .extended: return "8–24 hours"
        }
    }
}

/// Timestamped symptom reports only. Daily discomfort ratings describe a whole
/// day and must never be converted to a fictitious symptom occurrence time.
enum SymptomObservation {
    static func dates(bowel: [Symptom], general: [GeneralSymptomEntry]) -> [Date] {
        let bowelDates = bowel.deduplicatedKeepingNewest().compactMap { entry -> Date? in
            guard entry.painLevel != .none || entry.urgencyLevel != .none else { return nil }
            return entry.date
        }
        let generalDates = general.filter(\.isValid).map(\.date)
        return Array(Set(bowelDates + generalDates)).sorted()
    }

    static func hasReport(in dates: [Date], from start: Date, through end: Date) -> Bool {
        // Input is sorted by dates(bowel:general:); binary search for first
        // report at or after the start of the inclusive observation interval.
        guard start <= end else { return false }
        var low = 0, high = dates.count
        while low < high {
            let mid = low + (high - low) / 2
            if dates[mid] < start { low = mid + 1 } else { high = mid }
        }
        return low < dates.count && dates[low] <= end
    }
}
