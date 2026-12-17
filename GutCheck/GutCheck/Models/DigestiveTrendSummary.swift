import Foundation

struct DigestiveTrendSummary: Equatable {
    struct SymptomCount: Identifiable, Equatable {
        let kind: DigestiveSymptomKind
        let count: Int
        var id: String { kind.rawValue }
    }

    let checkInCount: Int
    let zeroDays: Int
    let meanDiscomfort: Double?
    let symptoms: [SymptomCount]

    static func calculate(journal: WellnessJournal, through end: Date,
                          days: Int, calendar: Calendar = .current) -> Self {
        let numberOfDays = min(365, max(1, days))
        let today = calendar.startOfDay(for: end)
        let start = calendar.date(byAdding: .day, value: 1 - numberOfDays, to: today) ?? today
        let ratings = journal.checkIns.filter { $0.isValid && $0.date >= start && $0.date <= end }
        let latest = Dictionary(grouping: ratings, by: { calendar.startOfDay(for: $0.date) })
            .values.compactMap { $0.max { $0.date < $1.date } }
        let events = journal.symptoms.filter { $0.isValid && $0.date >= start && $0.date <= end }
        var seen = Set<UUID>()
        let unique = events.filter { seen.insert($0.id).inserted }
        let grouped: [DigestiveSymptomKind: [GeneralSymptomEntry]] = Dictionary(grouping: unique, by: \.kind)
        let unsorted: [SymptomCount] = grouped.map { pair in
            SymptomCount(kind: pair.key, count: pair.value.count)
        }
        let counts = unsorted.sorted { lhs, rhs in
            if lhs.count == rhs.count { return lhs.kind.rawValue < rhs.kind.rawValue }
            return lhs.count > rhs.count
        }
        return Self(checkInCount: latest.count,
                    zeroDays: latest.filter { $0.discomfort == 0 }.count,
                    meanDiscomfort: latest.isEmpty ? nil : Double(latest.map(\.discomfort).reduce(0, +)) / Double(latest.count),
                    symptoms: counts)
    }
}
